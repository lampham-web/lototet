import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../services/user_service.dart';
import 'avatar.dart';
import 'common.dart';

/// Tải hồ sơ người dùng theo uid (realtime).
class UserLoader extends StatelessWidget {
  final String uid;
  final Widget Function(BuildContext context, AppUser user) builder;
  final Widget? placeholder;
  const UserLoader({super.key, required this.uid, required this.builder, this.placeholder});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AppUser?>(
      stream: UserService.instance.watch(uid),
      builder: (c, s) {
        if (!s.hasData || s.data == null) {
          return placeholder ??
              const ListTile(
                leading: CircleAvatar(radius: 22, backgroundColor: Colors.white10),
                title: SizedBox(height: 12, child: ColoredBox(color: Colors.white10)),
              );
        }
        return builder(c, s.data!);
      },
    );
  }
}

class UserListTile extends StatelessWidget {
  final AppUser user;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool showPresence;
  final String? subtitle;

  const UserListTile({
    super.key,
    required this.user,
    this.trailing,
    this.onTap,
    this.showPresence = true,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: UserAvatar(
        avatar: user.avatar,
        name: user.displayName,
        size: 48,
        presenceUid: showPresence ? user.uid : null,
      ),
      title: Row(mainAxisSize: MainAxisSize.min, children: [
        Flexible(
          child: Text(user.displayName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
        if (user.isAdmin) const AdminVerifiedBadge(size: 17),
      ]),
      subtitle: subtitle != null
          ? Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis)
          : showPresence
              ? PresenceText(user.uid)
              : null,
      trailing: trailing,
    );
  }
}
