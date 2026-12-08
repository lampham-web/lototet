import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../services/auth_service.dart';
import '../services/session.dart';
import '../widgets/common.dart';
import 'auth/login_screen.dart';
import 'home/main_shell.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Session>();
    if (!s.loggedIn && !s.loading) return const LoginScreen();
    if (s.loading || s.user == null) return const SplashScreen();
    if (s.user!.banned) return const BannedScreen();
    return const MainShell();
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GradientBackground(
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const LotoLogo(size: 112),
            const SizedBox(height: 24),
            AnimatedBuilder(
              animation: _anim,
              builder: (_, _) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _bounceBall('18', const [Color(0xFF0F766E), Color(0xFF10B981)], 0.0),
                  const SizedBox(width: 10),
                  _bounceBall('68', const [Color(0xFFF59E0B), Color(0xFFEA580C)], 0.25),
                  const SizedBox(width: 10),
                  _bounceBall('88', const [Color(0xFF0284C7), Color(0xFF4F46E5)], 0.5),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text('Đang tải dữ liệu...', style: TextStyle(color: AppColors.textDim)),
            const SizedBox(height: 12),
            TextButton(
                onPressed: () => AuthService.instance.logout(),
                child: const Text('Đăng xuất', style: TextStyle(color: AppColors.textDim))),
          ]),
        ),
      ),
    );
  }

  Widget _bounceBall(String num, List<Color> colors, double offset) {
    final v = sin((_anim.value + offset) * 2 * pi);
    return Transform.translate(
      offset: Offset(0, v > 0 ? -10 * v : 0),
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(colors: colors),
          boxShadow: [BoxShadow(color: colors.first.withValues(alpha: 0.35), blurRadius: 8)],
        ),
        alignment: Alignment.center,
        child: Text(num,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12)),
      ),
    );
  }
}

class BannedScreen extends StatelessWidget {
  const BannedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GradientBackground(
        child: EmptyState(
          icon: Icons.block,
          title: 'Tài khoản của bạn đã bị khóa',
          subtitle: 'Vui lòng liên hệ quản trị viên để được hỗ trợ.',
          action: GradientButton(
              text: 'Đăng xuất', onPressed: () => AuthService.instance.logout()),
        ),
      ),
    );
  }
}

/// Logo app mới: quả bóng lô tô 3D Xanh Ngọc – Vàng Kim kèm 2 bi phụ.
class LotoLogo extends StatelessWidget {
  final double size;
  const LotoLogo({super.key, this.size = 100});

  @override
  Widget build(BuildContext context) {
    return Column(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(
        width: size * 1.65,
        height: size * 1.08,
        child: Stack(alignment: Alignment.center, children: [
          Positioned(
            left: size * 0.08,
            bottom: size * 0.06,
            child: _miniBall(size * 0.42, '68', const [Color(0xFFFBBF24), Color(0xFFEA580C)]),
          ),
          Positioned(
            right: size * 0.08,
            bottom: size * 0.06,
            child: _miniBall(size * 0.42, '79', const [Color(0xFF38BDF8), Color(0xFF2563EB)]),
          ),
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const RadialGradient(
                colors: [Color(0xFF34D399), Color(0xFF0F766E), Color(0xFF0284C7)],
                center: Alignment(-0.35, -0.4),
              ),
              border: Border.all(color: const Color(0xFFFBBF24), width: size * 0.045),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0F766E).withValues(alpha: 0.38),
                  blurRadius: 28,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: Container(
              width: size * 0.58,
              height: size * 0.58,
              decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
              alignment: Alignment.center,
              child: Text('88',
                  style: TextStyle(
                      fontSize: size * 0.28,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFF0F766E))),
            ),
          ),
        ]),
      ),
      SizedBox(height: size * 0.14),
      ShaderMask(
        shaderCallback: (r) => const LinearGradient(
          colors: [Color(0xFF0F766E), Color(0xFF0284C7), Color(0xFFF59E0B)],
        ).createShader(r),
        child: Text('LÔ TÔ ONLINE',
            style: TextStyle(
                fontSize: size * 0.28,
                fontWeight: FontWeight.w900,
                color: Colors.white,
                letterSpacing: 2.2)),
      ),
    ]);
  }

  Widget _miniBall(double d, String text, List<Color> colors) => Container(
        width: d,
        height: d,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: [BoxShadow(color: colors.last.withValues(alpha: 0.3), blurRadius: 10)],
        ),
        alignment: Alignment.center,
        child: Text(text,
            style: TextStyle(
                color: Colors.white, fontWeight: FontWeight.w900, fontSize: d * 0.36)),
      );
}
