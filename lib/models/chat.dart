import 'package:cloud_firestore/cloud_firestore.dart';

import 'app_user.dart';

class Chat {
  final String id;
  final bool isGroup;
  final String groupName;
  final List<String> members;
  final Map<String, String> names;
  final Map<String, String> avatars;
  final String lastMessage;
  final String lastSenderId;
  final DateTime? updatedAt;
  final Map<String, int> unread;

  Chat({
    required this.id,
    this.isGroup = false,
    this.groupName = '',
    required this.members,
    required this.names,
    required this.avatars,
    required this.lastMessage,
    required this.lastSenderId,
    required this.updatedAt,
    required this.unread,
  });

  String otherId(String me) => members.firstWhere((m) => m != me, orElse: () => me);

  factory Chat.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return Chat(
      id: d.id,
      isGroup: (m['isGroup'] ?? false) as bool,
      groupName: (m['groupName'] ?? '') as String,
      members: (m['members'] as List? ?? []).map((e) => e.toString()).toList(),
      names: Map<String, String>.from(m['names'] ?? {}),
      avatars: Map<String, String>.from(m['avatars'] ?? {}),
      lastMessage: (m['lastMessage'] ?? '') as String,
      lastSenderId: (m['lastSenderId'] ?? '') as String,
      updatedAt: tsToDate(m['updatedAt']),
      unread: (m['unread'] as Map? ?? {})
          .map((k, v) => MapEntry(k.toString(), (v as num).toInt())),
    );
  }
}

class ChatMessage {
  final String id;
  final String senderId;
  final String senderName;
  final String type; // text | image | invite
  final String text;
  final String image;
  final String roomCode;
  final DateTime? createdAt;

  ChatMessage({
    required this.id,
    required this.senderId,
    this.senderName = '',
    required this.type,
    required this.text,
    required this.image,
    required this.roomCode,
    required this.createdAt,
  });

  factory ChatMessage.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return ChatMessage(
      id: d.id,
      senderId: (m['senderId'] ?? '') as String,
      senderName: (m['senderName'] ?? '') as String,
      type: (m['type'] ?? 'text') as String,
      text: (m['text'] ?? '') as String,
      image: (m['image'] ?? '') as String,
      roomCode: (m['roomCode'] ?? '') as String,
      createdAt: tsToDate(m['createdAt']) ?? DateTime.now(),
    );
  }
}
