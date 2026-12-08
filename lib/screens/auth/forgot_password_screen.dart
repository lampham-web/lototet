import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../services/auth_service.dart';
import '../../widgets/common.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _email = TextEditingController();
  bool _loading = false;
  bool _sent = false;

  Future<void> _send() async {
    if (!_email.text.contains('@')) {
      showSnack(context, 'Vui lòng nhập email hợp lệ', error: true);
      return;
    }
    setState(() => _loading = true);
    try {
      await AuthService.instance.sendPasswordReset(_email.text);
      setState(() => _sent = true);
    } catch (e) {
      if (mounted) showSnack(context, AuthService.errorText(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(),
      body: GradientBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: _sent ? _sentView() : _formView(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _formView() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            width: 90,
            height: 90,
            alignment: Alignment.center,
            decoration: const BoxDecoration(shape: BoxShape.circle, gradient: AppColors.purpleGradient),
            child: const Icon(Icons.key_rounded, size: 44, color: Colors.white),
          ),
          const SizedBox(height: 24),
          const Text('Quên mật khẩu?',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          const Text('Nhập email đã đăng ký, chúng tôi sẽ gửi liên kết đặt lại mật khẩu cho bạn.',
              textAlign: TextAlign.center, style: TextStyle(color: AppColors.textDim)),
          const SizedBox(height: 28),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration:
                const InputDecoration(hintText: 'Email', prefixIcon: Icon(Icons.alternate_email)),
          ),
          const SizedBox(height: 20),
          GradientButton(
              text: 'GỬI LIÊN KẾT',
              icon: Icons.send_rounded,
              loading: _loading,
              gradient: AppColors.purpleGradient,
              onPressed: _send),
        ],
      );

  Widget _sentView() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.mark_email_read_rounded, size: 90, color: AppColors.online),
          const SizedBox(height: 18),
          const Text('Đã gửi email!',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          Text(
              'Vui lòng kiểm tra hộp thư ${_email.text.trim()} (cả mục Spam) và làm theo hướng dẫn để đặt lại mật khẩu.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textDim)),
          const SizedBox(height: 28),
          GradientButton(text: 'QUAY LẠI ĐĂNG NHẬP', onPressed: () => Navigator.pop(context)),
        ],
      );
}
