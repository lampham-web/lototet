import 'package:cloud_firestore/cloud_firestore.dart';

import 'app_user.dart';

class Room {
  final String id;
  final String code;
  final String hostId;
  final String status; // waiting | playing | finished
  final int bet;
  final int pot;
  final bool isPublic;
  final bool isQuickMatch;
  final int maxPlayers;
  final int callInterval;
  final List<int> calledNumbers;
  final List<String> playerIds;
  final List<String> readyIds;
  final List<String> participantIds;
  final List<String> waitingIds; // người chơi đã bấm Báo chờ (4 số)
  final String? lastWaitingName;
  final String? winnerId;
  final String? winnerName;
  final List<int> winningNumbers;
  final int round;
  final DateTime? createdAt;
  final DateTime? startedAt;

  const Room({
    required this.id,
    required this.code,
    required this.hostId,
    required this.status,
    required this.bet,
    required this.pot,
    required this.isPublic,
    this.isQuickMatch = false,
    required this.maxPlayers,
    required this.callInterval,
    required this.calledNumbers,
    required this.playerIds,
    required this.readyIds,
    required this.participantIds,
    this.waitingIds = const [],
    this.lastWaitingName,
    this.winnerId,
    this.winnerName,
    this.winningNumbers = const [],
    this.round = 1,
    this.createdAt,
    this.startedAt,
  });

  bool get isWaiting => status == 'waiting';
  bool get isPlaying => status == 'playing';
  bool get isFinished => status == 'finished';
  int? get currentNumber => calledNumbers.isEmpty ? null : calledNumbers.last;

  factory Room.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    List<String> strList(dynamic v) => (v as List? ?? []).map((e) => e.toString()).toList();
    List<int> intList(dynamic v) => (v as List? ?? []).map((e) => (e as num).toInt()).toList();
    return Room(
      id: d.id,
      code: (m['code'] ?? '') as String,
      hostId: (m['hostId'] ?? '') as String,
      status: (m['status'] ?? 'waiting') as String,
      bet: (m['bet'] ?? 0) as int,
      pot: (m['pot'] ?? 0) as int,
      isPublic: (m['isPublic'] ?? false) as bool,
      isQuickMatch: (m['isQuickMatch'] ?? false) as bool,
      maxPlayers: (m['maxPlayers'] ?? 10) as int,
      callInterval: (m['callInterval'] ?? 10) as int,
      calledNumbers: intList(m['calledNumbers']),
      playerIds: strList(m['playerIds']),
      readyIds: strList(m['readyIds']),
      participantIds: strList(m['participantIds']),
      waitingIds: strList(m['waitingIds']),
      lastWaitingName: m['lastWaitingName'] as String?,
      winnerId: m['winnerId'] as String?,
      winnerName: m['winnerName'] as String?,
      winningNumbers: intList(m['winningNumbers']),
      round: (m['round'] ?? 1) as int,
      createdAt: tsToDate(m['createdAt']),
      startedAt: tsToDate(m['startedAt']),
    );
  }
}

class RoomPlayer {
  final String uid;
  final String name;
  final String avatar;
  final List<int> ticket;
  final String templateId;

  const RoomPlayer({
    required this.uid,
    required this.name,
    required this.avatar,
    required this.ticket,
    required this.templateId,
  });

  factory RoomPlayer.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return RoomPlayer(
      uid: d.id,
      name: (m['name'] ?? '') as String,
      avatar: (m['avatar'] ?? '') as String,
      ticket: (m['ticket'] as List? ?? []).map((e) => (e as num).toInt()).toList(),
      templateId: (m['templateId'] ?? 'classic_red') as String,
    );
  }
}

class RoomMessage {
  final String id;
  final String senderId;
  final String senderName;
  final String text;
  final DateTime? createdAt;

  RoomMessage(this.id, this.senderId, this.senderName, this.text, this.createdAt);

  factory RoomMessage.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return RoomMessage(d.id, (m['senderId'] ?? '') as String,
        (m['senderName'] ?? '') as String, (m['text'] ?? '') as String, tsToDate(m['createdAt']));
  }
}

class GameInvite {
  final String id;
  final String fromId;
  final String fromName;
  final String fromAvatar;
  final String toId;
  final String roomCode;
  final int bet;
  final DateTime? createdAt;

  GameInvite({
    required this.id,
    required this.fromId,
    required this.fromName,
    required this.fromAvatar,
    required this.toId,
    required this.roomCode,
    required this.bet,
    this.createdAt,
  });

  factory GameInvite.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return GameInvite(
      id: d.id,
      fromId: (m['fromId'] ?? '') as String,
      fromName: (m['fromName'] ?? '') as String,
      fromAvatar: (m['fromAvatar'] ?? '') as String,
      toId: (m['toId'] ?? '') as String,
      roomCode: (m['roomCode'] ?? '') as String,
      bet: (m['bet'] ?? 0) as int,
      createdAt: tsToDate(m['createdAt']),
    );
  }
}
