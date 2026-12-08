import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../models/app_user.dart';
import '../../models/post.dart';
import '../../services/chat_service.dart';
import '../../services/friend_service.dart';
import '../../services/post_service.dart';
import '../../services/session.dart';
import '../../services/user_service.dart';
import '../../widgets/app_image.dart';
import '../../widgets/avatar.dart';
import '../../widgets/common.dart';
import '../chat/chat_screen.dart';

class UserProfileScreen extends StatelessWidget {
  final String uid;
  const UserProfileScreen({super.key, required this.uid});

  @override
  Widget build(BuildContext context) {
    final me = context.watch<Session>().user!;
    final isMe = uid == me.uid;
    return Scaffold(
      appBar: AppBar(title: const Text('Trang cá nhân')),
      body: GradientBackground(
        child: StreamBuilder<AppUser?>(
          stream: UserService.instance.watch(uid),
          builder: (_, s) {
            if (!s.hasData) return const Center(child: CircularProgressIndicator());
            final user = s.data;
            if (user == null) {
              return const EmptyState(
                  icon: Icons.person_off_outlined, title: 'Không tìm thấy người dùng');
            }
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
              children: [
                GlassCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(children: [
                    UserAvatar(
                      avatar: user.avatar,
                      name: user.displayName,
                      size: 92,
                      ring: true,
                      presenceUid: user.uid,
                    ),
                    const SizedBox(height: 12),
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text(user.displayName,
                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                      if (user.isAdmin) const AdminVerifiedBadge(size: 22),
                    ]),
                    const SizedBox(height: 4),
                    PresenceText(user.uid, style: const TextStyle(fontSize: 13.5)),
                    if (user.bio.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(user.bio,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppColors.textDim)),
                    ],
                    const SizedBox(height: 16),
                    Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                      _stat('Số ván', '${user.gamesPlayed}'),
                      _stat('Chiến thắng', '${user.gamesWon}'),
                      _stat('Tổng thưởng', formatCoins(user.totalWinnings)),
                    ]),
                    if (!isMe) ...[
                      const SizedBox(height: 18),
                      _actions(context, me, user),
                    ],
                  ]),
                ),
                const SectionTitle('Khoảnh khắc đã đăng'),
                StreamBuilder<List<Post>>(
                  stream: PostService.instance.watchByUser(user.uid),
                  builder: (_, ps) {
                    final posts = ps.data ?? [];
                    if (posts.isEmpty) {
                      return const GlassCard(
                        child: Text('Chưa đăng khoảnh khắc nào',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.textDim)),
                      );
                    }
                    return GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3, mainAxisSpacing: 8, crossAxisSpacing: 8),
                      itemCount: posts.length,
                      itemBuilder: (_, i) {
                        final p = posts[i];
                        return ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: p.isTextOnly
                              ? Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: const BoxDecoration(gradient: AppColors.purpleGradient),
                                  alignment: Alignment.center,
                                  child: Text(p.caption,
                                      maxLines: 4,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                          fontSize: 11, fontWeight: FontWeight.w700)),
                                )
                              : AppImage(p.image, fit: BoxFit.cover),
                        );
                      },
                    );
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _stat(String label, String value) => Column(children: [
        Text(value,
            style: const TextStyle(
                fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.gold)),
        Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textDim)),
      ]);

  Widget _actions(BuildContext context, AppUser me, AppUser user) {
    return StreamBuilder<FriendStatus>(
      stream: FriendService.instance.watchStatus(user.uid),
      builder: (_, ss) {
        final st = ss.data ?? FriendStatus.none;
        return Row(children: [
          Expanded(
            child: switch (st) {
              FriendStatus.friends => OutlinedButton.icon(
                  onPressed: () async {
                    final ok = await confirmDialog(context, 'Hủy kết bạn?',
                        'Hủy kết bạn với ${user.displayName}?',
                        ok: 'Hủy kết bạn', danger: true);
                    if (ok) await FriendService.instance.unfriend(user.uid);
                  },
                  icon: const Icon(Icons.person_remove_outlined),
                  label: const Text('Bạn bè'),
                ),
              FriendStatus.requestSent => OutlinedButton.icon(
                  onPressed: () => FriendService.instance.cancelRequest(user.uid),
                  icon: const Icon(Icons.close),
                  label: const Text('Hủy lời mời'),
                ),
              FriendStatus.requestReceived => GradientButton(
                  text: 'Chấp nhận',
                  height: 46,
                  onPressed: () => FriendService.instance.sendRequest(me, user),
                ),
              FriendStatus.none => GradientButton(
                  text: 'Kết bạn',
                  icon: Icons.person_add,
                  height: 46,
                  onPressed: () => FriendService.instance.sendRequest(me, user),
                ),
            },
          ),
          const SizedBox(width: 10),
          Expanded(
            child: GradientButton(
              text: 'Nhắn tin',
              icon: Icons.chat_bubble_rounded,
              gradient: AppColors.blueGradient,
              height: 46,
              onPressed: () async {
                final chatId = await ChatService.instance.ensureChat(me, user);
                if (context.mounted) {
                  Navigator.push(context,
                      MaterialPageRoute(builder: (_) => ChatScreen(chatId: chatId, other: user)));
                }
              },
            ),
          ),
        ]);
      },
    );
  }
}
