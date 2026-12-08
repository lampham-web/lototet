import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../services/auth_service.dart';
import '../../widgets/common.dart';
import '../auth_gate.dart';
import '../legal/policy_screen.dart';
import 'forgot_password_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _obscure = true;
  bool _loading = false;

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await AuthService.instance.login(_email.text, _pass.text);
    } catch (e) {
      if (mounted) showSnack(context, AuthService.errorText(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _socialLogin(Future<void> Function() fn) async {
    setState(() => _loading = true);
    try {
      await fn();
    } catch (e) {
      if (mounted) showSnack(context, AuthService.errorText(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GradientBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Form(
                  key: _form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const LotoLogo(size: 96),
                      const SizedBox(height: 10),
                      const Text('Dò số - Kinh liền - Rinh xu về!',
                          textAlign: TextAlign.center, style: TextStyle(color: AppColors.textDim)),
                      const SizedBox(height: 36),
                      const Text('Đăng nhập',
                          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 18),
                      TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                            hintText: 'Email', prefixIcon: Icon(Icons.alternate_email)),
                        validator: (v) =>
                            v == null || !v.contains('@') ? 'Vui lòng nhập email hợp lệ' : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _pass,
                        obscureText: _obscure,
                        onFieldSubmitted: (_) => _submit(),
                        decoration: InputDecoration(
                          hintText: 'Mật khẩu',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility),
                            onPressed: () => setState(() => _obscure = !_obscure),
                          ),
                        ),
                        validator: (v) =>
                            v == null || v.length < 6 ? 'Mật khẩu tối thiểu 6 ký tự' : null,
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => const ForgotPasswordScreen())),
                          child: const Text('Quên mật khẩu?',
                              style: TextStyle(color: AppColors.secondary)),
                        ),
                      ),
                      const SizedBox(height: 8),
                      GradientButton(text: 'ĐĂNG NHẬP', loading: _loading, onPressed: _submit),
                      const SizedBox(height: 18),
                      const Row(children: [
                        Expanded(child: Divider()),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12),
                          child: Text('Hoặc đăng nhập nhanh',
                              style: TextStyle(color: AppColors.textDim, fontSize: 12.5)),
                        ),
                        Expanded(child: Divider()),
                      ]),
                      const SizedBox(height: 14),
                      Row(children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: AppColors.textDark,
                              side: const BorderSide(color: AppColors.border),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16)),
                            ),
                            onPressed: _loading
                                ? null
                                : () => _socialLogin(AuthService.instance.loginWithGoogle),
                            icon: const Text('G',
                                style: TextStyle(
                                    color: Color(0xFFEA4335),
                                    fontWeight: FontWeight.w900,
                                    fontSize: 18)),
                            label: const Text('Google',
                                style: TextStyle(fontWeight: FontWeight.w800)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF1877F2),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16)),
                            ),
                            onPressed: _loading
                                ? null
                                : () => _socialLogin(AuthService.instance.loginWithFacebook),
                            icon: const Icon(Icons.facebook_rounded, size: 20),
                            label: const Text('Facebook',
                                style: TextStyle(fontWeight: FontWeight.w800)),
                          ),
                        ),
                      ]),
                      const SizedBox(height: 20),
                      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        const Text('Chưa có tài khoản?', style: TextStyle(color: AppColors.textDim)),
                        TextButton(
                          onPressed: () => Navigator.push(
                              context, MaterialPageRoute(builder: (_) => const RegisterScreen())),
                          child: const Text('Đăng ký ngay',
                              style: TextStyle(
                                  color: AppColors.primary, fontWeight: FontWeight.w800)),
                        ),
                      ]),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          color: AppColors.gold.withValues(alpha: 0.1),
                          border: Border.all(color: AppColors.gold.withValues(alpha: 0.3)),
                        ),
                        child: const Row(children: [
                          CoinIcon(size: 28),
                          SizedBox(width: 12),
                          Expanded(
                              child: Text('Đăng ký mới nhận ngay 50.000 xu miễn phí!',
                                  style: TextStyle(
                                      color: AppColors.gold, fontWeight: FontWeight.w700))),
                        ]),
                      ),
                      const SizedBox(height: 12),
                      GestureDetector(
                        onTap: () => Navigator.push(
                            context, MaterialPageRoute(builder: (_) => const PolicyScreen())),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            color: const Color(0xFFFEF2F2),
                            border: Border.all(color: const Color(0xFFFECACA)),
                          ),
                          child: const Row(children: [
                            CircleAvatar(
                              radius: 16,
                              backgroundColor: Color(0xFFDC2626),
                              child: Text('12+',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 11)),
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Chơi quá 180 phút một ngày sẽ ảnh hưởng xấu đến sức khỏe. Dưới 18 tuổi giới hạn 60 phút/trò chơi. (Xem chính sách)',
                                style: TextStyle(
                                    fontSize: 11.5,
                                    color: Color(0xFF991B1B),
                                    fontWeight: FontWeight.w600),
                              ),
                            ),
                          ]),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
