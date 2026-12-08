import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import '../core/utils.dart';
import '../models/app_user.dart';
import '../models/room.dart';
import '../models/ticket.dart';
import 'chat_service.dart';

/// Toàn bộ logic phòng chơi lô tô online (Firestore realtime).
class GameService {
  GameService._();
  static final instance = GameService._();

  final _db = FirebaseFirestore.instance;
  final _rnd = Random();

  CollectionReference<Map<String, dynamic>> get rooms => _db.collection('rooms');
  CollectionReference<Map<String, dynamic>> _players(String roomId) =>
      rooms.doc(roomId).collection('players');
  DocumentReference<Map<String, dynamic>> _user(String uid) => _db.collection('users').doc(uid);

  // ------------------------- STREAMS -------------------------
  Stream<Room?> watchRoom(String id) =>
      rooms.doc(id).snapshots().map((d) => d.exists ? Room.fromDoc(d) : null);

  Stream<List<RoomPlayer>> watchPlayers(String id) =>
      _players(id).snapshots().map((s) => s.docs.map(RoomPlayer.fromDoc).toList());

  Stream<List<Room>> watchPublicRooms() => rooms
      .where('isPublic', isEqualTo: true)
      .where('status', isEqualTo: 'waiting')
      .limit(30)
      .snapshots()
      .map((s) => s.docs.map(Room.fromDoc).where((r) => r.playerIds.isNotEmpty).toList());

  Stream<List<RoomMessage>> watchRoomMessages(String id) => rooms
      .doc(id)
      .collection('messages')
      .orderBy('createdAt', descending: true)
      .limit(40)
      .snapshots()
      .map((s) => s.docs.map(RoomMessage.fromDoc).toList());

  // ------------------------- PHÒNG -------------------------
  Future<String> _uniqueCode() async {
    for (var i = 0; i < 10; i++) {
      final code = randomCode(6);
      final q = await rooms.where('code', isEqualTo: code).limit(1).get();
      if (q.docs.isEmpty) return code;
    }
    return randomCode(8);
  }

  Map<String, dynamic> _playerData(AppUser me, String templateId, [List<int>? cells]) => {
        'name': me.displayName,
        'avatar': me.avatar,
        'ticket': cells ?? LotoTicket.generate().cells,
        'templateId': templateId,
        'joinedAt': FieldValue.serverTimestamp(),
      };

  Future<List<List<int>>> _existingTickets(String roomId, {String? excludeUid}) async {
    final snap = await _players(roomId).get();
    return snap.docs
        .where((d) => d.id != excludeUid)
        .map((d) => (d.data()['ticket'] as List? ?? []).map((e) => (e as num).toInt()).toList())
        .toList();
  }

  Future<String> createRoom({
    required AppUser me,
    required int bet,
    required bool isPublic,
    bool isQuickMatch = false,
    int maxPlayers = 10,
    int callInterval = 10,
    required String templateId,
  }) async {
    if (me.coins < bet) throw Exception('Bạn không đủ xu để tạo phòng cược ${formatCoins(bet)}');
    final code = await _uniqueCode();
    final ref = rooms.doc();
    final batch = _db.batch();
    batch.set(ref, {
      'code': code,
      'hostId': me.uid,
      'hostName': me.displayName,
      'status': 'waiting',
      'bet': bet,
      'pot': 0,
      'isPublic': isPublic,
      'isQuickMatch': isQuickMatch,
      'maxPlayers': maxPlayers,
      'callInterval': callInterval,
      'calledNumbers': <int>[],
      'playerIds': [me.uid],
      'readyIds': <String>[],
      'participantIds': <String>[],
      'winnerId': null,
      'winnerName': null,
      'winningNumbers': <int>[],
      'round': 1,
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.set(_players(ref.id).doc(me.uid), _playerData(me, templateId));
    await batch.commit();
    return ref.id;
  }

  Future<String> joinByCode(String code, AppUser me, String templateId) async {
    final clean = code.replaceAll('#', '').trim();
    final q = await rooms.where('code', isEqualTo: clean).limit(1).get();
    if (q.docs.isEmpty) throw Exception('Không tìm thấy phòng với mã $clean');
    return joinRoom(q.docs.first.id, me, templateId);
  }

  Future<String> joinRoom(String roomId, AppUser me, String templateId) async {
    final existing = await _existingTickets(roomId, excludeUid: me.uid);
    final uniqueCells = LotoTicket.generateUnique(existing).cells;
    final roomRef = rooms.doc(roomId);
    final playerRef = _players(roomId).doc(me.uid);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(roomRef);
      if (!snap.exists) throw Exception('Phòng không còn tồn tại');
      final room = Room.fromDoc(snap);
      if (room.playerIds.contains(me.uid)) return;
      if (room.playerIds.length >= room.maxPlayers) throw Exception('Phòng đã đầy');
      if (me.coins < room.bet) {
        throw Exception('Bạn cần ít nhất ${formatCoins(room.bet)} xu để vào phòng này');
      }
      tx.update(roomRef, {'playerIds': FieldValue.arrayUnion([me.uid])});
      tx.set(playerRef, _playerData(me, templateId, uniqueCells));
    });
    return roomId;
  }

  /// Tìm trận nhanh: tự động tìm người lạ khác cũng đang bấm ghép nhanh cùng mức cược
  /// và ghép vào chung 1 phòng. Nếu chưa có ai thì tạo phòng ghép nhanh chờ người khác vào.
  Future<String> quickMatch(AppUser me, int bet, String templateId) async {
    if (me.coins < bet) throw Exception('Không đủ xu cho mức cược này');
    final q = await rooms
        .where('isQuickMatch', isEqualTo: true)
        .where('status', isEqualTo: 'waiting')
        .where('bet', isEqualTo: bet)
        .limit(20)
        .get();
    final candidates = q.docs
        .map(Room.fromDoc)
        .where((r) =>
            r.playerIds.isNotEmpty &&
            !r.playerIds.contains(me.uid) &&
            r.playerIds.length < r.maxPlayers)
        .toList()
      ..sort((a, b) => b.playerIds.length.compareTo(a.playerIds.length));
    for (final r in candidates) {
      try {
        final id = await joinRoom(r.id, me, templateId);
        await setReady(id, me.uid, true);
        return id;
      } catch (_) {}
    }
    final id = await createRoom(
      me: me,
      bet: bet,
      isPublic: true,
      isQuickMatch: true,
      maxPlayers: 10,
      callInterval: 10,
      templateId: templateId,
    );
    await setReady(id, me.uid, true);
    return id;
  }

  /// Sẵn sàng = đặt cược (trừ xu). Hủy sẵn sàng = hoàn xu.
  Future<void> setReady(String roomId, String uid, bool ready) async {
    final roomRef = rooms.doc(roomId);
    final userRef = _user(uid);
    await _db.runTransaction((tx) async {
      final rs = await tx.get(roomRef);
      final us = await tx.get(userRef);
      if (!rs.exists) throw Exception('Phòng không còn tồn tại');
      final room = Room.fromDoc(rs);
      if (!room.isWaiting) throw Exception('Ván đã bắt đầu');
      final coins = (us.data()?['coins'] ?? 0) as int;
      final isReady = room.readyIds.contains(uid);
      if (ready && !isReady) {
        if (coins < room.bet) throw Exception('Không đủ xu! Vào Cửa hàng để nạp thêm.');
        tx.update(userRef, {'coins': coins - room.bet});
        tx.update(roomRef, {'readyIds': FieldValue.arrayUnion([uid])});
      } else if (!ready && isReady) {
        tx.update(userRef, {'coins': coins + room.bet});
        tx.update(roomRef, {'readyIds': FieldValue.arrayRemove([uid])});
      }
    });
  }

  Future<void> leave(String roomId, String uid) async {
    final roomRef = rooms.doc(roomId);
    final userRef = _user(uid);
    bool deleteRoom = false;
    await _db.runTransaction((tx) async {
      final rs = await tx.get(roomRef);
      if (!rs.exists) return;
      final us = await tx.get(userRef);
      final room = Room.fromDoc(rs);
      final remaining = room.playerIds.where((e) => e != uid).toList();
      if (room.isWaiting && room.readyIds.contains(uid)) {
        final coins = (us.data()?['coins'] ?? 0) as int;
        tx.update(userRef, {'coins': coins + room.bet}); // hoàn cược
      }
      if (remaining.isEmpty) {
        deleteRoom = true;
        tx.delete(roomRef);
        return;
      }
      tx.update(roomRef, {
        'playerIds': remaining,
        'readyIds': FieldValue.arrayRemove([uid]),
        if (room.hostId == uid) 'hostId': remaining.first,
      });
    });
    try {
      await _players(roomId).doc(uid).delete();
      if (deleteRoom) {
        final msgs = await rooms.doc(roomId).collection('messages').get();
        final ps = await _players(roomId).get();
        final batch = _db.batch();
        for (final d in [...msgs.docs, ...ps.docs]) {
          batch.delete(d.reference);
        }
        await batch.commit();
      }
    } catch (_) {}
  }

  Future<void> kick(String roomId, String uid) async {
    final roomRef = rooms.doc(roomId);
    await _db.runTransaction((tx) async {
      final rs = await tx.get(roomRef);
      final room = Room.fromDoc(rs);
      if (room.readyIds.contains(uid)) {
        throw Exception('Không thể mời ra người đã đặt cược');
      }
      tx.update(roomRef, {'playerIds': FieldValue.arrayRemove([uid])});
    });
    await _players(roomId).doc(uid).delete();
  }

  Future<void> changeTicket(String roomId, String uid,
      {String? templateId, bool regenerate = true}) async {
    List<int>? newCells;
    if (regenerate) {
      final existing = await _existingTickets(roomId, excludeUid: uid);
      newCells = LotoTicket.generateUnique(existing).cells;
    }
    await _players(roomId).doc(uid).update({
      'ticket': ?newCells,
      'templateId': ?templateId,
    });
  }

  Future<void> start(String roomId) async {
    final roomRef = rooms.doc(roomId);
    await _db.runTransaction((tx) async {
      final rs = await tx.get(roomRef);
      final room = Room.fromDoc(rs);
      if (!room.isWaiting) return;
      final ready = room.readyIds.where(room.playerIds.contains).toList();
      if (ready.length < AppConstants.minPlayersToStart) {
        throw Exception('Cần ít nhất ${AppConstants.minPlayersToStart} người sẵn sàng');
      }
      tx.update(roomRef, {
        'status': 'playing',
        'participantIds': ready,
        'waitingIds': <String>[],
        'lastWaitingName': null,
        'pot': room.bet * ready.length,
        'calledNumbers': <int>[],
        'winnerId': null,
        'winnerName': null,
        'winningNumbers': <int>[],
        'startedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  /// Gọi số tiếp theo. expectedCount đảm bảo không bị gọi trùng khi nhiều máy cùng gọi.
  Future<bool> callNext(String roomId, int expectedCount) async {
    final roomRef = rooms.doc(roomId);
    return _db.runTransaction<bool>((tx) async {
      final rs = await tx.get(roomRef);
      if (!rs.exists) return false;
      final room = Room.fromDoc(rs);
      if (!room.isPlaying || room.winnerId != null) return false;
      if (room.calledNumbers.length != expectedCount) return false;
      if (room.calledNumbers.length >= 90) {
        tx.update(roomRef, {'status': 'finished'});
        return false;
      }
      final remaining = [
        for (var n = 1; n <= 90; n++)
          if (!room.calledNumbers.contains(n)) n
      ];
      final next = remaining[_rnd.nextInt(remaining.length)];
      tx.update(roomRef, {
        'calledNumbers': [...room.calledNumbers, next],
        'lastCallAt': FieldValue.serverTimestamp(),
      });
      return true;
    });
  }

  /// Báo KINH. Máy chủ (transaction) kiểm tra lại hàng trên vé với các số đã gọi.
  Future<void> claimWin(String roomId, AppUser me, int rowIndex) async {
    final roomRef = rooms.doc(roomId);
    final playerRef = _players(roomId).doc(me.uid);
    final userRef = _user(me.uid);
    await _db.runTransaction((tx) async {
      final rs = await tx.get(roomRef);
      final ps = await tx.get(playerRef);
      final us = await tx.get(userRef);
      final room = Room.fromDoc(rs);
      if (!room.isPlaying) throw Exception('Ván đã kết thúc');
      if (room.winnerId != null) throw Exception('${room.winnerName} đã kinh trước rồi!');
      if (!room.participantIds.contains(me.uid)) throw Exception('Bạn không tham gia ván này');
      final ticket = LotoTicket(RoomPlayer.fromDoc(ps).ticket);
      final row = ticket.rowNumbers(rowIndex);
      final called = room.calledNumbers.toSet();
      if (!row.every(called.contains)) throw Exception('Hàng này chưa đủ số, kinh sai rồi!');
      final u = us.data() ?? {};
      tx.update(roomRef, {
        'status': 'finished',
        'winnerId': me.uid,
        'winnerName': me.displayName,
        'winningNumbers': row,
        'finishedAt': FieldValue.serverTimestamp(),
      });
      tx.update(userRef, {
        'coins': ((u['coins'] ?? 0) as int) + room.pot,
        'gamesWon': ((u['gamesWon'] ?? 0) as int) + 1,
        'totalWinnings': ((u['totalWinnings'] ?? 0) as int) + room.pot,
      });
    });
  }

  Future<void> incrementGamesPlayed(String uid) =>
      _user(uid).update({'gamesPlayed': FieldValue.increment(1)});

  /// Báo CHỜ (đủ 4 số trên 1 hàng) cho cả phòng cùng biết.
  Future<void> reportWaiting(String roomId, AppUser me) async {
    final roomRef = rooms.doc(roomId);
    final playerRef = _players(roomId).doc(me.uid);
    await _db.runTransaction((tx) async {
      final rs = await tx.get(roomRef);
      final ps = await tx.get(playerRef);
      final room = Room.fromDoc(rs);
      if (!room.isPlaying) throw Exception('Ván chưa bắt đầu hoặc đã kết thúc');
      if (!room.participantIds.contains(me.uid)) throw Exception('Bạn không tham gia ván này');
      if (room.waitingIds.contains(me.uid)) return;
      final ticket = LotoTicket(RoomPlayer.fromDoc(ps).ticket);
      final rem = ticket.minRemaining(room.calledNumbers.toSet());
      if (rem > 1) throw Exception('Bạn chưa đủ 4 số trên cùng 1 hàng để báo chờ!');
      tx.update(roomRef, {
        'waitingIds': FieldValue.arrayUnion([me.uid]),
        'lastWaitingName': me.displayName,
      });
    });
    await sendRoomMessage(roomId, me, '🔔 Đã BÁO CHỜ (4 số)! Chỉ còn 1 số nữa là KINH!');
  }

  Future<void> newRound(String roomId) => rooms.doc(roomId).update({
        'status': 'waiting',
        'readyIds': <String>[],
        'participantIds': <String>[],
        'waitingIds': <String>[],
        'lastWaitingName': null,
        'calledNumbers': <int>[],
        'winnerId': null,
        'winnerName': null,
        'winningNumbers': <int>[],
        'pot': 0,
        'round': FieldValue.increment(1),
      });

  Future<void> sendRoomMessage(String roomId, AppUser me, String text) =>
      rooms.doc(roomId).collection('messages').add({
        'senderId': me.uid,
        'senderName': me.displayName,
        'text': text,
        'createdAt': FieldValue.serverTimestamp(),
      });

  // ------------------------- MỜI BẠN BÈ -------------------------
  CollectionReference<Map<String, dynamic>> get invites => _db.collection('invites');

  Future<void> invite(AppUser me, AppUser friend, Room room) async {
    await invites.add({
      'fromId': me.uid,
      'fromName': me.displayName,
      'fromAvatar': me.avatar,
      'toId': friend.uid,
      'roomCode': room.code,
      'roomId': room.id,
      'bet': room.bet,
      'createdAt': FieldValue.serverTimestamp(),
    });
    try {
      final chatId = await ChatService.instance.ensureChat(me, friend);
      await ChatService.instance.send(
          chatId: chatId,
          otherId: friend.uid,
          type: 'invite',
          roomCode: room.code,
          text: 'Vào chơi lô tô với mình nhé! Mức cược ${formatCoins(room.bet)} xu');
    } catch (_) {
      // Vẫn giữ lời mời popup ngay cả khi gửi tin nhắn phụ thất bại
    }
  }

  Stream<List<GameInvite>> watchMyInvites(String uid) => invites
      .where('toId', isEqualTo: uid)
      .snapshots()
      .map((s) => s.docs.map(GameInvite.fromDoc).toList());

  Future<void> deleteInvite(String id) => invites.doc(id).delete();
}
