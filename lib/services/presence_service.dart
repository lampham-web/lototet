import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

class Presence {
  final bool online;
  final DateTime? lastSeen;
  const Presence(this.online, this.lastSeen);
  static const unknown = Presence(false, null);
}

/// Trạng thái hoạt động dùng Firebase Realtime Database (onDisconnect).
class PresenceService {
  PresenceService._();
  static final instance = PresenceService._();

  final _db = FirebaseDatabase.instance;
  StreamSubscription? _connSub;
  String? _uid;
  final Map<String, Stream<Presence>> _cache = {};

  DatabaseReference _ref(String uid) => _db.ref('status/$uid');

  void start() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    if (_uid == uid && _connSub != null) return;
    _connSub?.cancel();
    _uid = uid;
    _connSub = _db.ref('.info/connected').onValue.listen((event) async {
      if (event.snapshot.value != true) return;
      final ref = _ref(uid);
      await ref.onDisconnect().set({'online': false, 'lastSeen': ServerValue.timestamp});
      await ref.set({'online': true, 'lastSeen': ServerValue.timestamp});
    });
  }

  Future<void> setOnline(bool online) async {
    final uid = _uid ?? FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      await _ref(uid).set({'online': online, 'lastSeen': ServerValue.timestamp});
    } catch (_) {}
  }

  Future<void> goOffline() async {
    await setOnline(false);
    await _connSub?.cancel();
    _connSub = null;
    _uid = null;
  }

  Stream<Presence> watch(String uid) {
    return _cache.putIfAbsent(
      uid,
      () => _ref(uid).onValue.map((e) {
        final v = e.snapshot.value;
        if (v is Map) {
          final ls = v['lastSeen'];
          return Presence(
            v['online'] == true,
            ls is num ? DateTime.fromMillisecondsSinceEpoch(ls.toInt()) : null,
          );
        }
        return Presence.unknown;
      }).asBroadcastStream(),
    );
  }

  /// Danh sách uid đang online (để hiển thị bạn bè online).
  Stream<Set<String>> watchOnlineUsers() {
    return _db.ref('status').orderByChild('online').equalTo(true).onValue.map((e) {
      final v = e.snapshot.value;
      if (v is Map) return v.keys.map((k) => k.toString()).toSet();
      return <String>{};
    });
  }
}
