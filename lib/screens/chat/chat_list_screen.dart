import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../models/app_user.dart';
import '../../models/chat.dart';
import '../../services/auth_service.dart';
import '../../services/chat_service.dart';
import '../../services/friend_service.dart';
import '../../services/presence_service.dart';
import '../../services/session.dart';
import '../../services/user_service.dart';
import '../../widgets/avatar.dart';
import '../../widgets/common.dart';
import '../../widgets/user_tile.dart';
import 'chat_screen.dart';

class ChatListScreen extends StatelessWidget {
  const ChatListScreen({super.key});

  Future<void> _openWithUser(BuildContext context, AppUser other) async {
    final me = context.read<Session>().user!;
    final chatId = await ChatService.instance.ensureChat(me, other);
    if (context.mounted) {
      Navigator.push(
          context, MaterialPageRoute(builder: (_) => ChatScreen(chatId: chatId, other: other)));
    }
  }

  Future<void> _openCreateGroup(BuildContext context) async {
    final me = context.read<Session>().user!;
    final chat = await showModalBottomSheet<Chat>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _CreateGroupSheet(me: me),
    );
    if (chat != null && context.mounted) {
      Navigator.push(
          context, MaterialPageRoute(builder: (_) => ChatScreen(chatId: chat.id, groupChat: chat)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = context.watch<Session>().user!;
    return SafeArea(
      bottom: false,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 8),
          child: Row(children: [
            const Text('Tin nhắn', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
            const Spacer(),
            FilledButton.tonalIcon(
              onPressed: () => _openCreateGroup(context),
              icon: const Icon(Icons.group_add_rounded, size: 18),
              label: const Text('Tạo nhóm', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ]),
        ),
        // Thanh bạn bè đang hoạt động (kiểu Messenger)
        StreamBuilder<List<String>>(
          stream: FriendService.instance.watchFriendIds(),
          builder: (_, fs) {
            final friends = fs.data ?? [];
            if (friends.isEmpty) return const SizedBox.shrink();
            return StreamBuilder<Set<String>>(
              stream: PresenceService.instance.watchOnlineUsers(),
              builder: (_, os) {
                final online = os.data ?? {};
                final sorted = [...friends]..sort((a, b) =>
                    (online.contains(b) ? 1 : 0).compareTo(online.contains(a) ? 1 : 0));
                return SizedBox(
                  height: 92,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    scrollDirection: Axis.horizontal,
                    itemCount: sorted.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 14),
                    itemBuilder: (_, i) => UserLoader(
                      uid: sorted[i],
                      placeholder: const SizedBox(width: 60),
                      builder: (c, u) => GestureDetector(
                        onTap: () => _openWithUser(c, u),
                        child: SizedBox(
                          width: 64,
                          child: Column(children: [
                            UserAvatar(
                                avatar: u.avatar,
                                name: u.displayName,
                                size: 56,
                                presenceUid: u.uid),
                            const SizedBox(height: 6),
                            Text(u.displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12)),
                          ]),
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
        Expanded(
          child: StreamBuilder<List<Chat>>(
            stream: ChatService.instance.watchMyChats(),
            builder: (_, s) {
              if (s.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final chats = s.data ?? [];
              if (chats.isEmpty) {
                return EmptyState(
                  icon: Icons.chat_bubble_outline_rounded,
                  title: 'Chưa có cuộc trò chuyện nào',
                  subtitle: 'Nhắn tin với bạn bè hoặc bấm "Tạo nhóm" để trò chuyện cùng nhiều người!',
                  action: GradientButton(
                    text: 'Tạo nhóm chat',
                    icon: Icons.group_add_rounded,
                    onPressed: () => _openCreateGroup(context),
                  ),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.only(bottom: 110),
                itemCount: chats.length,
                itemBuilder: (c, i) {
                  final chat = chats[i];
                  final unread = chat.unread[me.uid] ?? 0;

                  if (chat.isGroup) {
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      onTap: () => Navigator.push(
                          c,
                          MaterialPageRoute(
                              builder: (_) => ChatScreen(chatId: chat.id, groupChat: chat))),
                      leading: Container(
                        width: 54,
                        height: 54,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: AppColors.mainGradient,
                        ),
                        child: const Icon(Icons.groups_rounded, color: Colors.white, size: 28),
                      ),
                      title: Row(children: [
                        Expanded(
                          child: Text(
                            chat.groupName.isEmpty ? 'Nhóm chat' : chat.groupName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontWeight: unread > 0 ? FontWeight.w900 : FontWeight.w700),
                          ),
                        ),
                        Text(shortTime(chat.updatedAt),
                            style: const TextStyle(fontSize: 12, color: AppColors.textDim)),
                      ]),
                      subtitle: Row(children: [
                        Expanded(
                          child: Text(
                            '${chat.members.length} thành viên • ${chat.lastMessage}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: unread > 0 ? AppColors.textDark : AppColors.textDim,
                                fontWeight: unread > 0 ? FontWeight.w800 : FontWeight.normal),
                          ),
                        ),
                        if (unread > 0) _unreadBadge(unread),
                      ]),
                    );
                  }

                  final otherId = chat.otherId(me.uid);
                  final fallbackName = chat.names[otherId] ?? 'Người chơi';
                  final fallbackAvatar = chat.avatars[otherId] ?? '';
                  return StreamBuilder<AppUser?>(
                    stream: UserService.instance.watch(otherId),
                    builder: (_, us) {
                      final other = us.data ??
                          AppUser(
                              uid: otherId,
                              displayName: fallbackName,
                              email: '',
                              avatar: fallbackAvatar);
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                        onTap: () => Navigator.push(
                            c,
                            MaterialPageRoute(
                                builder: (_) => ChatScreen(chatId: chat.id, other: other))),
                        leading: UserAvatar(
                          avatar: other.avatar,
                          name: other.displayName,
                          size: 54,
                          presenceUid: other.uid,
                        ),
                        title: Row(children: [
                          Expanded(
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              Flexible(
                                child: Text(other.displayName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        fontWeight:
                                            unread > 0 ? FontWeight.w900 : FontWeight.w700)),
                              ),
                              if (other.isAdmin) const AdminVerifiedBadge(size: 16),
                            ]),
                          ),
                          Text(shortTime(chat.updatedAt),
                              style: const TextStyle(fontSize: 12, color: AppColors.textDim)),
                        ]),
                        subtitle: Row(children: [
                          Expanded(
                            child: Text(
                              chat.lastMessage.isEmpty
                                  ? 'Bắt đầu cuộc trò chuyện'
                                  : (chat.lastSenderId == me.uid ? 'Bạn: ' : '') + chat.lastMessage,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  color: unread > 0 ? AppColors.textDark : AppColors.textDim,
                                  fontWeight: unread > 0 ? FontWeight.w800 : FontWeight.normal),
                            ),
                          ),
                          if (unread > 0) _unreadBadge(unread),
                        ]),
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
      ]),
    );
  }

  Widget _unreadBadge(int unread) => Container(
        margin: const EdgeInsets.only(left: 8),
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(
            gradient: AppColors.mainGradient, borderRadius: BorderRadius.circular(12)),
        child: Text('$unread',
            style: const TextStyle(
                color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900)),
      );
}

class _CreateGroupSheet extends StatefulWidget {
  final AppUser me;
  const _CreateGroupSheet({required this.me});

  @override
  State<_CreateGroupSheet> createState() => _CreateGroupSheetState();
}

class _CreateGroupSheetState extends State<_CreateGroupSheet> {
  final _nameCtrl = TextEditingController();
  final Map<String, AppUser> _selected = {};
  bool _creating = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (_nameCtrl.text.trim().isEmpty) {
      showSnack(context, 'Vui lòng nhập tên nhóm', error: true);
      return;
    }
    if (_selected.isEmpty) {
      showSnack(context, 'Hãy chọn ít nhất 1 người bạn vào nhóm', error: true);
      return;
    }
    setState(() => _creating = true);
    try {
      final chat = await ChatService.instance.createGroup(
        me: widget.me,
        groupName: _nameCtrl.text,
        friends: _selected.values.toList(),
      );
      if (mounted) Navigator.pop(context, chat);
    } catch (e) {
      if (mounted) showSnack(context, AuthService.errorText(e), error: true);
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.72,
        child: Column(children: [
          const SizedBox(height: 10),
          Container(
              width: 40,
              height: 4,
              decoration:
                  BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(4))),
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Tạo nhóm trò chuyện',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                hintText: 'Tên nhóm (VD: Hội Lô Tô Xóm Mình)',
                prefixIcon: Icon(Icons.groups_rounded),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Chọn bạn bè (${_selected.length} đã chọn):',
                  style: const TextStyle(
                      color: AppColors.textDim, fontWeight: FontWeight.w700, fontSize: 13)),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<String>>(
              stream: FriendService.instance.watchFriendIds(),
              builder: (_, s) {
                final ids = s.data ?? [];
                if (ids.isEmpty) {
                  return const EmptyState(
                    icon: Icons.people_outline,
                    title: 'Chưa có bạn bè',
                    subtitle: 'Hãy kết bạn trước để thêm vào nhóm chat!',
                  );
                }
                return ListView.builder(
                  itemCount: ids.length,
                  itemBuilder: (_, i) => UserLoader(
                    uid: ids[i],
                    builder: (_, u) {
                      final checked = _selected.containsKey(u.uid);
                      return CheckboxListTile(
                        value: checked,
                        activeColor: AppColors.primary,
                        onChanged: (v) => setState(() {
                          if (v == true) {
                            _selected[u.uid] = u;
                          } else {
                            _selected.remove(u.uid);
                          }
                        }),
                        secondary: UserAvatar(
                            avatar: u.avatar, name: u.displayName, size: 42, presenceUid: u.uid),
                        title: Row(mainAxisSize: MainAxisSize.min, children: [
                          Flexible(
                              child: Text(u.displayName,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.w700))),
                          if (u.isAdmin) const AdminVerifiedBadge(size: 16),
                        ]),
                      );
                    },
                  ),
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: GradientButton(
                text: 'TẠO NHÓM (${_selected.length + 1} thành viên)',
                icon: Icons.check_rounded,
                loading: _creating,
                onPressed: _create,
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
