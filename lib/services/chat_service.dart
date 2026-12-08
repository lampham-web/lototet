import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/utils.dart';
import '../models/app_user.dart';
import '../models/chat.dart';
import 'user_service.dart';

class ChatService {
  ChatService._();
  static final instance = ChatService._();

  final _db = FirebaseFirestore.instance;
  String get _me => UserService.instance.myId;
  CollectionReference<Map<String, dynamic>> get _chats => _db.collection('chats');

  Stream<List<Chat>> watchMyChats() => _chats
      .where('members', arrayContains: _me)
      .snapshots()
      .map((s) {
        final list = s.docs.map(Chat.fromDoc).toList();
        list.sort((a, b) => (b.updatedAt ?? DateTime(2100)).compareTo(a.updatedAt ?? DateTime(2100)));
        return list;
      });

  Stream<int> watchTotalUnread() => watchMyChats()
      .map((chats) => chats.fold<int>(0, (s, c) => s + (c.unread[_me] ?? 0)));

  Stream<List<ChatMessage>> watchMessages(String chatId, {int limit = 100}) => _chats
      .doc(chatId)
      .collection('messages')
      .orderBy('createdAt', descending: true)
      .limit(limit)
      .snapshots()
      .map((s) => s.docs.map(ChatMessage.fromDoc).toList());

  Future<String> ensureChat(AppUser me, AppUser other) async {
    final id = chatIdOf(me.uid, other.uid);
    final ref = _chats.doc(id);
    await ref.set({
      'isGroup': false,
      'members': [me.uid, other.uid],
      'names': {me.uid: me.displayName, other.uid: other.displayName},
      'avatars': {me.uid: me.avatar, other.uid: other.avatar},
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    return id;
  }

  /// Tạo nhóm chat nhiều thành viên.
  Future<Chat> createGroup({
    required AppUser me,
    required String groupName,
    required List<AppUser> friends,
  }) async {
    final all = [me, ...friends.where((f) => f.uid != me.uid)];
    final ref = _chats.doc();
    final names = {for (final u in all) u.uid: u.displayName};
    final avatars = {for (final u in all) u.uid: u.avatar};
    final unread = {for (final u in all) u.uid: 0};
    final memberIds = all.map((u) => u.uid).toList();
    await ref.set({
      'isGroup': true,
      'groupName': groupName.trim(),
      'createdBy': me.uid,
      'members': memberIds,
      'names': names,
      'avatars': avatars,
      'lastMessage': '${me.displayName} đã tạo nhóm',
      'lastSenderId': me.uid,
      'unread': unread,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return Chat(
      id: ref.id,
      isGroup: true,
      groupName: groupName.trim(),
      members: memberIds,
      names: names,
      avatars: avatars,
      lastMessage: '${me.displayName} đã tạo nhóm',
      lastSenderId: me.uid,
      updatedAt: DateTime.now(),
      unread: unread,
    );
  }

  Future<void> send({
    required String chatId,
    String? otherId,
    List<String>? groupMembers,
    String senderName = '',
    String type = 'text',
    String text = '',
    String image = '',
    String roomCode = '',
  }) async {
    final chatRef = _chats.doc(chatId);
    final msgRef = chatRef.collection('messages').doc();
    final preview = switch (type) {
      'image' => '📷 Hình ảnh',
      'invite' => '🎲 Lời mời chơi lô tô - Phòng $roomCode',
      'sticker' => '✨ Sticker: $text',
      _ => text,
    };
    final unreadInc = <String, dynamic>{};
    if (groupMembers != null) {
      for (final uid in groupMembers) {
        if (uid != _me) unreadInc[uid] = FieldValue.increment(1);
      }
    } else if (otherId != null) {
      unreadInc[otherId] = FieldValue.increment(1);
    }

    final batch = _db.batch();
    batch.set(msgRef, {
      'senderId': _me,
      'senderName': senderName,
      'type': type,
      'text': text,
      'image': image,
      'roomCode': roomCode,
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.set(
      chatRef,
      {
        if (groupMembers == null && otherId != null) 'members': [_me, otherId],
        'lastMessage': preview,
        'lastSenderId': _me,
        'updatedAt': FieldValue.serverTimestamp(),
        if (unreadInc.isNotEmpty) 'unread': unreadInc,
      },
      SetOptions(merge: true),
    );
    await batch.commit();
  }

  Future<void> markRead(String chatId) async {
    try {
      await _chats.doc(chatId).update({'unread.$_me': 0});
    } catch (_) {}
  }

  Future<void> deleteMessage(String chatId, String messageId) =>
      _chats.doc(chatId).collection('messages').doc(messageId).delete();
}
