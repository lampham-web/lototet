import 'dart:async';

import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../core/utils.dart';
import '../services/presence_service.dart';
import '../services/image_service.dart';

/// Avatar người dùng, có chấm xanh nếu đang hoạt động.
class UserAvatar extends StatelessWidget {
  final String avatar;
  final String name;
  final double size;
  final String? presenceUid;
  final bool ring;

  const UserAvatar({
    super.key,
    required this.avatar,
    required this.name,
    this.size = 44,
    this.presenceUid,
    this.ring = false,
  });

  @override
  Widget build(BuildContext context) {
    final initials = name.trim().isEmpty
        ? '?'
        : name.trim().split(RegExp(r'\s+')).map((e) => e[0]).take(2).join().toUpperCase();
    ImageProvider? provider;
    if (avatar.startsWith('data:')) {
      final b = ImageService.decode(avatar);
      if (b != null) provider = MemoryImage(b);
    } else if (avatar.isNotEmpty) {
      provider = NetworkImage(avatar);
    }
    final colors = [
      AppColors.mainGradient,
      AppColors.purpleGradient,
      AppColors.blueGradient,
      AppColors.greenGradient,
      AppColors.goldGradient,
    ];
    Widget circle = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: provider == null ? colors[name.hashCode.abs() % colors.length] : null,
        image: provider != null ? DecorationImage(image: provider, fit: BoxFit.cover) : null,
      ),
      alignment: Alignment.center,
      child: provider == null
          ? Text(initials,
              style: TextStyle(
                  color: Colors.white, fontWeight: FontWeight.w800, fontSize: size * 0.36))
          : null,
    );
    if (ring) {
      circle = Container(
        padding: const EdgeInsets.all(2.5),
        decoration: const BoxDecoration(shape: BoxShape.circle, gradient: AppColors.goldGradient),
        child: Container(
          padding: const EdgeInsets.all(2),
          decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.bg),
          child: circle,
        ),
      );
    }
    if (presenceUid == null) return circle;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        circle,
        Positioned(
          right: ring ? 2 : 0,
          bottom: ring ? 2 : 0,
          child: StreamBuilder<Presence>(
            stream: PresenceService.instance.watch(presenceUid!),
            builder: (_, s) {
              final online = s.data?.online ?? false;
              if (!online) return const SizedBox.shrink();
              final d = (size * 0.28).clamp(10.0, 18.0);
              return Container(
                width: d,
                height: d,
                decoration: BoxDecoration(
                  color: AppColors.online,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.bg, width: 2.5),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// "Đang hoạt động" hoặc "Hoạt động 5 phút trước".
class PresenceText extends StatefulWidget {
  final String uid;
  final TextStyle? style;
  const PresenceText(this.uid, {super.key, this.style});

  @override
  State<PresenceText> createState() => _PresenceTextState();
}

class _PresenceTextState extends State<PresenceText> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Presence>(
      stream: PresenceService.instance.watch(widget.uid),
      builder: (_, s) {
        final p = s.data ?? Presence.unknown;
        final base = widget.style ?? const TextStyle(fontSize: 12.5);
        if (p.online) {
          return Text('● Đang hoạt động',
              style: base.copyWith(color: AppColors.online, fontWeight: FontWeight.w600));
        }
        if (p.lastSeen == null) {
          return Text('Ngoại tuyến', style: base.copyWith(color: AppColors.textDim));
        }
        return Text(timeAgo(p.lastSeen, prefix: 'Hoạt động').replaceFirst('Hoạt động vừa xong', 'Vừa mới hoạt động'),
            style: base.copyWith(color: AppColors.textDim));
      },
    );
  }
}
