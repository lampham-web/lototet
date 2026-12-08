import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import 'voice_web_stub.dart' if (dart.library.js_interop) 'voice_web.dart';

class VoiceParticipant {
  final String uid;
  final String name;
  final bool micOn;
  const VoiceParticipant({required this.uid, required this.name, required this.micOn});
}

/// Dịch vụ Mic thoại trực tiếp (WebRTC Mesh qua Firestore signaling) cho phòng chơi Lô Tô.
class VoiceService extends ChangeNotifier {
  VoiceService._();
  static final VoiceService instance = VoiceService._();

  final _db = FirebaseFirestore.instance;
  String _collection = 'rooms';
  String? _roomId;
  String? _myUid;
  String _myName = '';
  bool _joined = false;
  bool _micOn = false;
  bool _busy = false;
  List<VoiceParticipant> _participants = const [];
  final Set<String> _connectedPeers = {};

  StreamSubscription? _peersSub;
  StreamSubscription? _signalsSub;

  bool get isSupported => voicePlatformSupported;
  bool get joined => _joined;
  bool get micOn => _micOn;
  bool get busy => _busy;
  List<VoiceParticipant> get participants => _participants;
  List<VoiceParticipant> get activeSpeakers => _participants.where((p) => p.micOn).toList();

  DocumentReference<Map<String, dynamic>> _roomRef(String roomId, [String? col]) =>
      _db.collection(col ?? _collection).doc(roomId);

  /// Theo dõi danh sách người đang bật mic trong bất kỳ phòng game / rạp chiếu nào.
  void watchRoom(String roomId, String myUid, String myName, {String collection = 'rooms'}) {
    if (_roomId == roomId && _myUid == myUid && _collection == collection) return;
    leaveRoom();
    _collection = collection;
    _roomId = roomId;
    _myUid = myUid;
    _myName = myName;

    _peersSub = _roomRef(roomId, collection).collection('voice').snapshots().listen((snap) {
      final list = snap.docs.map((d) {
        final m = d.data();
        return VoiceParticipant(
          uid: d.id,
          name: (m['name'] ?? 'Người chơi') as String,
          micOn: (m['micOn'] ?? false) as bool,
        );
      }).toList();
      _participants = list;
      notifyListeners();

      if (_joined && _myUid != null) {
        final activeUids = list.map((e) => e.uid).where((u) => u != _myUid).toSet();
        // Ngắt kết nối với người đã rời voice
        for (final old in _connectedPeers.difference(activeUids).toList()) {
          _connectedPeers.remove(old);
          webVoiceDisconnectPeer(old);
        }
        // Kết nối WebRTC với người mới vào voice
        for (final peerUid in activeUids.difference(_connectedPeers)) {
          _connectedPeers.add(peerUid);
          final isInitiator = _myUid!.compareTo(peerUid) < 0;
          webVoiceConnectPeer(peerUid, isInitiator);
        }
      }
    });
  }

  Future<bool> _ensureJoinedVoice({required bool withMic}) async {
    if (_roomId == null || _myUid == null) return false;
    if (!voicePlatformSupported) return false;

    if (withMic) {
      final ok = await webVoiceStartMic();
      if (!ok) return false;
      webVoiceSetMuted(false);
    }

    if (!_joined) {
      _joined = true;
      final roomId = _roomId!;
      final myUid = _myUid!;

      webVoiceSetSignalHandler((toUid, type, payload) {
        _roomRef(roomId).collection('voice_signals').add({
          'from': myUid,
          'to': toUid,
          'type': type,
          'payload': payload,
          'ts': FieldValue.serverTimestamp(),
        }).then((_) {}, onError: (_) {});
      });

      _signalsSub = _roomRef(roomId)
          .collection('voice_signals')
          .where('to', isEqualTo: myUid)
          .snapshots()
          .listen((snap) {
        for (final change in snap.docChanges) {
          if (change.type != DocumentChangeType.added) continue;
          final d = change.doc;
          final m = d.data();
          if (m == null) continue;
          final from = (m['from'] ?? '') as String;
          final type = (m['type'] ?? '') as String;
          final payload = (m['payload'] ?? '') as String;
          if (from.isNotEmpty && type.isNotEmpty && payload.isNotEmpty) {
            webVoiceHandleSignal(from, type, payload);
          }
          d.reference.delete().catchError((_) {});
        }
      });

      // Kết nối với các bạn đã ở trong kênh voice sẵn
      for (final p in _participants) {
        if (p.uid == myUid) continue;
        if (_connectedPeers.add(p.uid)) {
          webVoiceConnectPeer(p.uid, myUid.compareTo(p.uid) < 0);
        }
      }
    }

    await _roomRef(_roomId!).collection('voice').doc(_myUid!).set({
      'name': _myName,
      'micOn': withMic,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    _micOn = withMic;
    notifyListeners();
    return true;
  }

  /// Bật / tắt Mic trực tiếp trong phòng Lô Tô.
  Future<String?> toggleMic() async {
    if (_busy) return null;
    if (!voicePlatformSupported) {
      return 'Tính năng Mic thoại trực tiếp hiện hoạt động trên trình duyệt Web (PC & điện thoại)!';
    }
    _busy = true;
    notifyListeners();
    try {
      if (_micOn) {
        _micOn = false;
        webVoiceSetMuted(true);
        if (_roomId != null && _myUid != null) {
          await _roomRef(_roomId!).collection('voice').doc(_myUid!).set({
            'name': _myName,
            'micOn': false,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
        notifyListeners();
        return null;
      } else {
        final ok = await _ensureJoinedVoice(withMic: true);
        if (!ok) {
          return 'Không thể mở Micro! Hãy cấp quyền Microphone trên trình duyệt rồi thử lại.';
        }
        return null;
      }
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  /// Tham gia nghe tiếng mọi người nói mà không cần bật mic của mình.
  Future<void> joinListenOnly() async {
    if (_joined || _busy || !voicePlatformSupported) return;
    _busy = true;
    notifyListeners();
    try {
      await _ensureJoinedVoice(withMic: false);
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  /// Rời kênh thoại & tắt mic hoàn toàn khi thoát phòng.
  void leaveRoom() {
    final oldCol = _collection;
    final oldRoom = _roomId;
    final oldUid = _myUid;
    _peersSub?.cancel();
    _peersSub = null;
    _signalsSub?.cancel();
    _signalsSub = null;
    _connectedPeers.clear();
    webVoiceLeaveAll();
    if (_joined && oldRoom != null && oldUid != null) {
      _roomRef(oldRoom, oldCol).collection('voice').doc(oldUid).delete().catchError((_) {});
    }
    _roomId = null;
    _myUid = null;
    _joined = false;
    _micOn = false;
    _participants = const [];
    notifyListeners();
  }
}
