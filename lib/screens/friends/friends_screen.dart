import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/app_user.dart';
import '../../models/post.dart';
import '../../services/auth_service.dart';
import '../../services/chat_service.dart';
import '../../services/friend_service.dart';
import '../../services/presence_service.dart';
import '../../services/session.dart';
import '../../services/user_service.dart';
import '../../widgets/avatar.dart';
import '../../widgets/common.dart';
import '../../widgets/user_tile.dart';
import '../chat/chat_screen.dart';
import 'user_profile_screen.dart';

class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key});

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 3, vsync: this);
  final _searchCtrl = TextEditingController();
  List<AppUser> _results = [];
  bool _searching = false;

  @override
  void dispose() {
    _tabs.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _doSearch(String q) async {
    if (q.trim().isEmpty) {
      setState(() => _results = []);
      return;
    }
    setState(() => _searching = true);
    try {
      final list = await UserService.instance.search(q);
      if (mounted) setState(() => _results = list);
    } catch (e) {
      if (mounted) showSnack(context, AuthService.errorText(e), error: true);
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<void> _openChat(AppUser other) async {
    final me = context.read<Session>().user!;
    final chatId = await ChatService.instance.ensureChat(me, other);
    if (mounted) {
      Navigator.push(
          context, MaterialPageRoute(builder: (_) => ChatScreen(chatId: chatId, other: other)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: Row(children: [
            const Text('Bạn bè', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
            const Spacer(),
            IconButton(
              onPressed: () => _tabs.animateTo(2),
              icon: const Icon(Icons.person_search_rounded),
              tooltip: 'Tìm bạn bè',
            ),
          ]),
        ),
        TabBar(
          controller: _tabs,
          tabs: [
            const Tab(text: 'Bạn bè'),
            StreamBuilder<List<FriendRequest>>(
              stream: FriendService.instance.watchIncoming(),
              builder: (_, s) {
                final n = s.data?.length ?? 0;
                return Tab(text: n > 0 ? 'Lời mời ($n)' : 'Lời mời');
              },
            ),
            const Tab(text: 'Tìm kiếm'),
          ],
        ),
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: [
              _friendsTab(),
              _requestsTab(),
              _searchTab(),
            ],
          ),
        ),
      ]),
    );
  }

  Widget _friendsTab() {
    return StreamBuilder<List<String>>(
      stream: FriendService.instance.watchFriendIds(),
      builder: (_, fs) {
        final ids = fs.data ?? [];
        if (ids.isEmpty) {
          return EmptyState(
            icon: Icons.people_outline_rounded,
            title: 'Chưa có bạn bè nào',
            subtitle: 'Tìm kiếm theo tên hoặc email để kết bạn và rủ nhau chơi lô tô!',
            action: GradientButton(
              text: 'Tìm bạn ngay',
              icon: Icons.search,
              onPressed: () => _tabs.animateTo(2),
            ),
          );
        }
        return StreamBuilder<Set<String>>(
          stream: PresenceService.instance.watchOnlineUsers(),
          builder: (_, os) {
            final online = os.data ?? {};
            final sorted = [...ids]..sort(
                (a, b) => (online.contains(b) ? 1 : 0).compareTo(online.contains(a) ? 1 : 0));
            final onlineCount = sorted.where(online.contains).length;
            return ListView(
              padding: const EdgeInsets.only(bottom: 110),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Text(
                    '${sorted.length} bạn bè • $onlineCount đang hoạt động',
                    style: const TextStyle(color: AppColors.textDim, fontSize: 13),
                  ),
                ),
                for (final uid in sorted)
                  UserLoader(
                    uid: uid,
                    builder: (c, u) => UserListTile(
                      user: u,
                      onTap: () => Navigator.push(
                          c, MaterialPageRoute(builder: (_) => UserProfileScreen(uid: u.uid))),
                      trailing: IconButton(
                        tooltip: 'Nhắn tin',
                        icon: const Icon(Icons.chat_bubble_rounded, color: AppColors.secondary),
                        onPressed: () => _openChat(u),
                      ),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _requestsTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
      children: [
        const SectionTitle('Lời mời kết bạn nhận được'),
        StreamBuilder<List<FriendRequest>>(
          stream: FriendService.instance.watchIncoming(),
          builder: (_, s) {
            final list = s.data ?? [];
            if (list.isEmpty) {
              return const GlassCard(
                child: Text('Không có lời mời kết bạn nào',
                    style: TextStyle(color: AppColors.textDim)),
              );
            }
            return Column(
              children: list
                  .map((r) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: GlassCard(
                          padding: const EdgeInsets.all(12),
                          onTap: () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => UserProfileScreen(uid: r.fromId))),
                          child: Row(children: [
                            UserAvatar(
                                avatar: r.fromAvatar,
                                name: r.fromName,
                                size: 50,
                                presenceUid: r.fromId),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(r.fromName,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800, fontSize: 15)),
                                const SizedBox(height: 6),
                                Row(children: [
                                  Expanded(
                                    child: FilledButton(
                                      style: FilledButton.styleFrom(
                                          backgroundColor: AppColors.primary,
                                          padding: const EdgeInsets.symmetric(vertical: 8)),
                                      onPressed: () => FriendService.instance.accept(r),
                                      child: const Text('Chấp nhận'),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: OutlinedButton(
                                      style: OutlinedButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(vertical: 8)),
                                      onPressed: () => FriendService.instance.decline(r),
                                      child: const Text('Xóa'),
                                    ),
                                  ),
                                ]),
                              ]),
                            ),
                          ]),
                        ),
                      ))
                  .toList(),
            );
          },
        ),
        const SectionTitle('Lời mời đã gửi'),
        StreamBuilder<List<FriendRequest>>(
          stream: FriendService.instance.watchOutgoing(),
          builder: (_, s) {
            final list = s.data ?? [];
            if (list.isEmpty) {
              return const GlassCard(
                child: Text('Chưa gửi lời mời nào', style: TextStyle(color: AppColors.textDim)),
              );
            }
            return Column(
              children: list
                  .map((r) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: GlassCard(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          child: Row(children: [
                            UserAvatar(avatar: r.toAvatar, name: r.toName, size: 42),
                            const SizedBox(width: 12),
                            Expanded(
                                child: Text(r.toName,
                                    style: const TextStyle(fontWeight: FontWeight.w700))),
                            TextButton(
                              onPressed: () => FriendService.instance.cancelRequest(r.toId),
                              child: const Text('Hủy lời mời',
                                  style: TextStyle(color: Colors.redAccent)),
                            ),
                          ]),
                        ),
                      ))
                  .toList(),
            );
          },
        ),
      ],
    );
  }

  Widget _searchTab() {
    final me = context.watch<Session>().user!;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(16),
        child: TextField(
          controller: _searchCtrl,
          onChanged: _doSearch,
          decoration: InputDecoration(
            hintText: 'Nhập tên hoặc email người chơi...',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _searchCtrl.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _searchCtrl.clear();
                      _doSearch('');
                    },
                  )
                : null,
          ),
        ),
      ),
      if (_searching) const LinearProgressIndicator(color: AppColors.primary),
      Expanded(
        child: _results.isEmpty
            ? EmptyState(
                icon: Icons.person_search_rounded,
                title: _searchCtrl.text.isEmpty ? 'Tìm kiếm bạn bè' : 'Không tìm thấy ai',
                subtitle: 'Nhập tên hiển thị hoặc địa chỉ email để tìm và kết bạn.',
              )
            : ListView.builder(
                padding: const EdgeInsets.only(bottom: 110),
                itemCount: _results.length,
                itemBuilder: (_, i) {
                  final u = _results[i];
                  return UserListTile(
                    user: u,
                    onTap: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => UserProfileScreen(uid: u.uid))),
                    trailing: StreamBuilder<FriendStatus>(
                      stream: FriendService.instance.watchStatus(u.uid),
                      builder: (_, ss) {
                        final st = ss.data ?? FriendStatus.none;
                        return switch (st) {
                          FriendStatus.friends => const Chip(
                              label: Text('Bạn bè', style: TextStyle(fontSize: 12)),
                              backgroundColor: Colors.white10),
                          FriendStatus.requestSent => OutlinedButton(
                              onPressed: () => FriendService.instance.cancelRequest(u.uid),
                              child: const Text('Đã gửi'),
                            ),
                          FriendStatus.requestReceived => FilledButton(
                              onPressed: () => FriendService.instance.sendRequest(me, u),
                              child: const Text('Chấp nhận'),
                            ),
                          FriendStatus.none => FilledButton.icon(
                              onPressed: () => FriendService.instance.sendRequest(me, u),
                              icon: const Icon(Icons.person_add, size: 16),
                              label: const Text('Kết bạn'),
                            ),
                        };
                      },
                    ),
                  );
                },
              ),
      ),
    ]);
  }
}
