import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../services/notification_service.dart';
import '../../widgets/common.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Thông báo'),
        actions: [
          TextButton.icon(
            onPressed: () async {
              await NotificationService.instance.markAllRead();
              if (context.mounted) showSnack(context, 'Đã đánh dấu đọc tất cả thông báo');
            },
            icon: const Icon(Icons.done_all_rounded, size: 18),
            label: const Text('Đọc tất cả'),
          ),
        ],
      ),
      body: GradientBackground(
        child: StreamBuilder<List<AppNotification>>(
          stream: NotificationService.instance.watchMine(),
          builder: (_, s) {
            if (s.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final list = s.data ?? [];
            if (list.isEmpty) {
              return const EmptyState(
                icon: Icons.notifications_none_rounded,
                title: 'Chưa có thông báo nào',
                subtitle: 'Khi có lời mời kết bạn, mời chơi, duyệt nạp xu hoặc phản hồi Admin, thông báo sẽ hiện ở đây.',
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: list.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final n = list[i];
                final (icon, color) = switch (n.type) {
                  'coin' => (Icons.monetization_on_rounded, const Color(0xFFD97706)),
                  'friend' => (Icons.person_add_rounded, const Color(0xFF2563EB)),
                  'invite' => (Icons.casino_rounded, AppColors.primary),
                  _ => (Icons.notifications_active_rounded, const Color(0xFF7C3AED)),
                };
                return Dismissible(
                  key: ValueKey(n.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    decoration: BoxDecoration(
                        color: Colors.redAccent, borderRadius: BorderRadius.circular(20)),
                    child: const Icon(Icons.delete_outline, color: Colors.white),
                  ),
                  onDismissed: (_) => NotificationService.instance.delete(n.id),
                  child: GlassCard(
                    onTap: () {
                      if (!n.read) NotificationService.instance.markRead(n.id);
                    },
                    padding: const EdgeInsets.all(14),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(icon, color: color, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Expanded(
                              child: Text(n.title,
                                  style: TextStyle(
                                      fontWeight: n.read ? FontWeight.w700 : FontWeight.w900,
                                      fontSize: 14.5)),
                            ),
                            if (!n.read)
                              Container(
                                width: 9,
                                height: 9,
                                decoration: const BoxDecoration(
                                    color: AppColors.primary, shape: BoxShape.circle),
                              ),
                          ]),
                          const SizedBox(height: 3),
                          Text(n.body,
                              style: const TextStyle(color: AppColors.textDim, fontSize: 13)),
                          const SizedBox(height: 5),
                          Text(timeAgo(n.createdAt),
                              style: const TextStyle(color: AppColors.textDim, fontSize: 11.5)),
                        ]),
                      ),
                    ]),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
