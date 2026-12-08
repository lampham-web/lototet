import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../models/app_user.dart';
import '../../services/auth_service.dart';
import '../../services/user_service.dart';
import '../../widgets/avatar.dart';
import '../../widgets/common.dart';
import '../friends/user_profile_screen.dart';

/// Bảng xếp hạng Đại gia xu & Cao thủ thắng nhiều nhất.
class LeaderboardScreen extends StatelessWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Bảng xếp hạng 🏆'),
          bottom: const TabBar(tabs: [
            Tab(text: 'Top Đại Gia Xu'),
            Tab(text: 'Top Cao Thủ Kinh'),
          ]),
        ),
        body: GradientBackground(
          child: TabBarView(children: [
            _list(UserService.instance.watchTopByCoins(), byCoins: true),
            _list(UserService.instance.watchTopByWins(), byCoins: false),
          ]),
        ),
      ),
    );
  }

  Widget _list(Stream<List<AppUser>> stream, {required bool byCoins}) {
    return StreamBuilder<List<AppUser>>(
      stream: stream,
      builder: (context, s) {
        if (!s.hasData) return const Center(child: CircularProgressIndicator());
        final users = s.data!;
        if (users.isEmpty) {
          return const EmptyState(icon: Icons.leaderboard_outlined, title: 'Chưa có dữ liệu');
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: users.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (c, i) {
            final u = users[i];
            final medal = switch (i) { 0 => '🥇', 1 => '🥈', 2 => '🥉', _ => '#${i + 1}' };
            return GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              onTap: () => Navigator.push(
                  c, MaterialPageRoute(builder: (_) => UserProfileScreen(uid: u.uid))),
              child: Row(children: [
                SizedBox(
                  width: 34,
                  child: Text(medal,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: i < 3 ? 22 : 15,
                          fontWeight: FontWeight.w900,
                          color: AppColors.primary)),
                ),
                const SizedBox(width: 8),
                UserAvatar(
                    avatar: u.avatar,
                    name: u.displayName,
                    size: 46,
                    ring: i == 0,
                    presenceUid: u.uid),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(mainAxisSize: MainAxisSize.min, children: [
                      Flexible(
                        child: Text(u.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                      ),
                      if (u.isAdmin) const AdminVerifiedBadge(size: 16),
                    ]),
                    Text('${u.gamesWon} thắng / ${u.gamesPlayed} ván',
                        style: const TextStyle(color: AppColors.textDim, fontSize: 12)),
                  ]),
                ),
                if (byCoins) ...[
                  const CoinIcon(size: 18),
                  const SizedBox(width: 4),
                  Text(formatCoins(u.coins),
                      style: const TextStyle(
                          color: Color(0xFFB45309), fontWeight: FontWeight.w900)),
                ] else
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                        gradient: AppColors.mainGradient,
                        borderRadius: BorderRadius.circular(12)),
                    child: Text('${u.gamesWon} KINH',
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
                  ),
              ]),
            );
          },
        );
      },
    );
  }
}

/// Vòng quay may mắn nhận xu miễn phí mỗi ngày.
class LuckyWheelScreen extends StatefulWidget {
  const LuckyWheelScreen({super.key});

  @override
  State<LuckyWheelScreen> createState() => _LuckyWheelScreenState();
}

class _LuckyWheelScreenState extends State<LuckyWheelScreen> with SingleTickerProviderStateMixin {
  static const _prizes = [2000, 5000, 10000, 15000, 20000, 30000, 50000, 3000];
  final _rnd = Random();
  double _turns = 0;
  bool _spinning = false;
  int? _won;

  Future<void> _spin() async {
    if (_spinning) return;
    final idx = _rnd.nextInt(_prizes.length);
    final reward = _prizes[idx];
    setState(() {
      _spinning = true;
      _won = null;
      _turns += 5 + (1 - (idx + 0.5) / _prizes.length);
    });
    await Future.delayed(const Duration(milliseconds: 3200));
    if (!mounted) return;
    try {
      await UserService.instance.claimLuckySpin(reward);
      if (mounted) {
        setState(() {
          _won = reward;
          _spinning = false;
        });
        showSnack(context, '🎉 Chúc mừng bạn trúng +${formatCoins(reward)} xu!');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _spinning = false);
        showSnack(context, AuthService.errorText(e), error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Vòng quay may mắn 🎡')),
      body: GradientBackground(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('Quay miễn phí 1 lần mỗi ngày!',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              const Text('Cơ hội trúng ngay từ 2.000 đến 50.000 xu',
                  style: TextStyle(color: AppColors.textDim)),
              const SizedBox(height: 22),
              const Icon(Icons.arrow_drop_down_rounded, size: 46, color: AppColors.primary),
              AnimatedRotation(
                turns: _turns,
                duration: const Duration(milliseconds: 3000),
                curve: Curves.easeOutCubic,
                child: SizedBox(
                  width: 270,
                  height: 270,
                  child: CustomPaint(painter: _WheelPainter(_prizes)),
                ),
              ),
              const SizedBox(height: 24),
              if (_won != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: GlassCard(
                    gradient: AppColors.goldGradient,
                    child: Text('🎉 BẠN TRÚNG +${formatCoins(_won!)} XU! 🎉',
                        style: const TextStyle(
                            color: Color(0xFF78350F),
                            fontSize: 18,
                            fontWeight: FontWeight.w900)),
                  ),
                ),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 280),
                child: GradientButton(
                  text: _spinning ? 'ĐANG QUAY...' : 'QUAY NGAY',
                  icon: Icons.casino_rounded,
                  loading: _spinning,
                  onPressed: _spin,
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _WheelPainter extends CustomPainter {
  final List<int> prizes;
  _WheelPainter(this.prizes);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;
    final sweep = 2 * pi / prizes.length;
    const colors = [
      Color(0xFFFF3D6E),
      Color(0xFFFF8A3D),
      Color(0xFFF59E0B),
      Color(0xFF10B981),
      Color(0xFF0EA5E9),
      Color(0xFF6366F1),
      Color(0xFFEC4899),
      Color(0xFF14B8A6),
    ];
    for (var i = 0; i < prizes.length; i++) {
      final start = -pi / 2 + i * sweep;
      final paint = Paint()..color = colors[i % colors.length];
      canvas.drawArc(Rect.fromCircle(center: c, radius: r), start, sweep, true, paint);
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(start + sweep / 2);
      final tp = TextPainter(
        text: TextSpan(
          text: '${prizes[i] ~/ 1000}K',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(r * 0.52 - tp.width / 2, -tp.height / 2));
      canvas.restore();
    }
    canvas.drawCircle(
        c, r, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 5);
    canvas.drawCircle(c, 22, Paint()..color = Colors.white);
    canvas.drawCircle(c, 14, Paint()..color = AppColors.primary);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
