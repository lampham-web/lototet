import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../services/auth_service.dart';
import '../../services/session.dart';
import '../../widgets/common.dart';

/// Màn hình Xác minh Gmail & Số điện thoại (OTP).
class VerificationScreen extends StatefulWidget {
  const VerificationScreen({super.key});

  @override
  State<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen> {
  final _phoneCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  bool _sendingEmail = false;
  bool _checkingEmail = false;
  bool _sendingOtp = false;
  bool _verifyingOtp = false;

  // Cho Web (ConfirmationResult) và Mobile (verificationId)
  ConfirmationResult? _webConfirm;
  String? _mobileVerId;
  bool _otpSent = false;

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _otpCtrl.dispose();
    super.dispose();
  }

  String _formatVnPhone(String raw) {
    var s = raw.replaceAll(RegExp(r'[\s\-\.]'), '');
    if (s.startsWith('0')) s = '+84${s.substring(1)}';
    if (!s.startsWith('+')) s = '+84$s';
    return s;
  }

  Future<void> _sendEmail() async {
    setState(() => _sendingEmail = true);
    try {
      await AuthService.instance.sendEmailVerification();
      if (mounted) {
        showSnack(context, 'Đã gửi liên kết xác minh tới Gmail của bạn! Hãy kiểm tra hộp thư.');
      }
    } catch (e) {
      if (mounted) showSnack(context, AuthService.errorText(e), error: true);
    } finally {
      if (mounted) setState(() => _sendingEmail = false);
    }
  }

  Future<void> _checkEmail() async {
    setState(() => _checkingEmail = true);
    try {
      final ok = await AuthService.instance.checkEmailVerified();
      if (mounted) {
        if (ok) {
          showSnack(context, '✅ Xác minh Gmail thành công!');
        } else {
          showSnack(context, 'Gmail chưa được xác minh. Hãy bấm vào link trong email rồi thử lại!',
              error: true);
        }
      }
    } catch (e) {
      if (mounted) showSnack(context, AuthService.errorText(e), error: true);
    } finally {
      if (mounted) setState(() => _checkingEmail = false);
    }
  }

  Future<void> _sendOtp() async {
    final phone = _formatVnPhone(_phoneCtrl.text.trim());
    if (phone.length < 11) {
      showSnack(context, 'Vui lòng nhập số điện thoại Việt Nam hợp lệ (VD: 0912345678)',
          error: true);
      return;
    }
    setState(() => _sendingOtp = true);
    try {
      final user = FirebaseAuth.instance.currentUser!;
      if (kIsWeb) {
        _webConfirm = await user.linkWithPhoneNumber(phone);
        if (mounted) {
          setState(() => _otpSent = true);
          showSnack(context, 'Đã gửi mã OTP tới $phone');
        }
      } else {
        await FirebaseAuth.instance.verifyPhoneNumber(
          phoneNumber: phone,
          verificationCompleted: (cred) async {
            await user.linkWithCredential(cred);
            await AuthService.instance.saveVerifiedPhone(phone);
            if (mounted) showSnack(context, '✅ Xác minh số điện thoại thành công!');
          },
          verificationFailed: (e) {
            if (mounted) showSnack(context, AuthService.errorText(e), error: true);
          },
          codeSent: (verId, _) {
            if (mounted) {
              setState(() {
                _mobileVerId = verId;
                _otpSent = true;
              });
              showSnack(context, 'Đã gửi mã OTP tới $phone');
            }
          },
          codeAutoRetrievalTimeout: (_) {},
        );
      }
    } catch (e) {
      if (mounted) showSnack(context, AuthService.errorText(e), error: true);
    } finally {
      if (mounted) setState(() => _sendingOtp = false);
    }
  }

  Future<void> _verifyOtp() async {
    final code = _otpCtrl.text.trim();
    if (code.length < 6) {
      showSnack(context, 'Vui lòng nhập đủ 6 chữ số OTP', error: true);
      return;
    }
    setState(() => _verifyingOtp = true);
    try {
      final phone = _formatVnPhone(_phoneCtrl.text.trim());
      if (kIsWeb && _webConfirm != null) {
        await _webConfirm!.confirm(code);
      } else if (_mobileVerId != null) {
        final cred = PhoneAuthProvider.credential(verificationId: _mobileVerId!, smsCode: code);
        await FirebaseAuth.instance.currentUser!.linkWithCredential(cred);
      }
      await AuthService.instance.saveVerifiedPhone(phone);
      if (mounted) {
        setState(() => _otpSent = false);
        showSnack(context, '✅ Xác minh số điện thoại $phone thành công!');
      }
    } catch (e) {
      if (mounted) showSnack(context, AuthService.errorText(e), error: true);
    } finally {
      if (mounted) setState(() => _verifyingOtp = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = context.watch<Session>().user!;
    final emailOk = me.emailVerified || (FirebaseAuth.instance.currentUser?.emailVerified ?? false);

    return Scaffold(
      appBar: AppBar(title: const Text('Xác minh tài khoản')),
      body: GradientBackground(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // 1. XÁC MINH GMAIL
            GlassCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Icon(Icons.mark_email_read_rounded, color: AppColors.primary, size: 28),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text('Xác minh Gmail',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                  ),
                  _badge(emailOk),
                ]),
                const SizedBox(height: 8),
                Text('Email hiện tại: ${me.email}',
                    style: const TextStyle(color: AppColors.textDim)),
                const SizedBox(height: 12),
                if (emailOk)
                  const Text('Tài khoản Gmail của bạn đã được xác minh hợp lệ.',
                      style: TextStyle(color: AppColors.online, fontWeight: FontWeight.w700))
                else
                  Row(children: [
                    Expanded(
                      child: GradientButton(
                        text: 'Gửi link xác minh',
                        height: 46,
                        loading: _sendingEmail,
                        onPressed: _sendEmail,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 13)),
                        onPressed: _checkingEmail ? null : _checkEmail,
                        child: _checkingEmail
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2))
                            : const Text('Kiểm tra lại'),
                      ),
                    ),
                  ]),
              ]),
            ),
            const SizedBox(height: 16),

            // 2. XÁC MINH SỐ ĐIỆN THOẠI
            GlassCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Icon(Icons.phone_android_rounded, color: AppColors.secondary, size: 28),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text('Xác minh Số điện thoại',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                  ),
                  _badge(me.phoneVerified),
                ]),
                const SizedBox(height: 8),
                if (me.phoneVerified)
                  Text('Số điện thoại đã xác minh: ${me.phoneNumber}',
                      style: const TextStyle(color: AppColors.online, fontWeight: FontWeight.w700))
                else ...[
                  const Text('Nhập số điện thoại Việt Nam để nhận mã OTP xác minh tài khoản.',
                      style: TextStyle(color: AppColors.textDim, fontSize: 13)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      hintText: 'VD: 0912345678',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (!_otpSent)
                    GradientButton(
                      text: 'GỬI MÃ OTP',
                      icon: Icons.sms_outlined,
                      gradient: AppColors.blueGradient,
                      height: 48,
                      loading: _sendingOtp,
                      onPressed: _sendOtp,
                    )
                  else ...[
                    TextField(
                      controller: _otpCtrl,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      decoration: const InputDecoration(
                        hintText: 'Nhập 6 số OTP',
                        prefixIcon: Icon(Icons.pin_outlined),
                        counterText: '',
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(children: [
                      Expanded(
                        child: GradientButton(
                          text: 'XÁC NHẬN OTP',
                          height: 48,
                          loading: _verifyingOtp,
                          onPressed: _verifyOtp,
                        ),
                      ),
                      const SizedBox(width: 8),
                      TextButton(onPressed: _sendOtp, child: const Text('Gửi lại')),
                    ]),
                  ],
                  const SizedBox(height: 8),
                  const Text(
                    'Lưu ý: Nhớ bật phương thức Phone trong Firebase Console → Authentication → Sign-in method (có thể thêm số test miễn phí).',
                    style: TextStyle(color: AppColors.textDim, fontSize: 11.5),
                  ),
                ],
              ]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _badge(bool ok) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: (ok ? AppColors.online : AppColors.gold).withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: ok ? AppColors.online : AppColors.gold),
        ),
        child: Text(ok ? 'Đã xác minh' : 'Chưa xác minh',
            style: TextStyle(
                color: ok ? AppColors.online : AppColors.gold,
                fontSize: 11.5,
                fontWeight: FontWeight.w800)),
      );
}
