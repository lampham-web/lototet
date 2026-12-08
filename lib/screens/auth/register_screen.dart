import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme.dart';
import '../../services/auth_service.dart';
import '../../services/moderation_service.dart';
import '../../widgets/common.dart';
import '../legal/policy_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _confirm = TextEditingController();
  DateTime? _birthDate;
  bool _obscure = true;
  bool _agree = false;
  bool _loading = false;

  int _ageOf(DateTime dob) {
    final now = DateTime.now();
    var age = now.year - dob.year;
    if (now.month < dob.month || (now.month == dob.month && now.day < dob.day)) age--;
    return age;
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(now.year - 20, now.month, now.day),
      firstDate: DateTime(1930),
      lastDate: now,
      helpText: 'Chọn ngày tháng năm sinh',
    );
    if (picked != null) setState(() => _birthDate = picked);
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (_birthDate == null) {
      showSnack(context, 'Vui lòng chọn ngày tháng năm sinh', error: true);
      return;
    }
    if (!ModerationService.isValidVietnamPhone(_phone.text)) {
      showSnack(context, 'Vui lòng nhập số điện thoại di động Việt Nam hợp lệ (10 số)',
          error: true);
      return;
    }
    if (!_agree) {
      showSnack(context, 'Bạn cần đồng ý Điều khoản sử dụng & Chính sách trò chơi', error: true);
      return;
    }
    final age = _ageOf(_birthDate!);
    final under18 = age < 18;
    setState(() => _loading = true);
    try {
      await AuthService.instance.register(
        name: _name.text,
        email: _email.text,
        password: _pass.text,
        birthDate: DateFormat('dd/MM/yyyy').format(_birthDate!),
        phoneNumber: ModerationService.normalizeVietnamPhone(_phone.text),
        isUnder18: under18,
      );
      if (mounted) {
        showSnack(
          context,
          under18
              ? 'Đăng ký thành công! Tài khoản dưới 18 tuổi giới hạn 60 phút/ngày. Hãy xác thực SĐT & Gmail.'
              : 'Đăng ký thành công! Đã gửi email xác minh, hãy xác thực SĐT Việt Nam trong mục Tôi.',
        );
        Navigator.of(context).popUntil((r) => r.isFirst);
      }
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
                constraints: const BoxConstraints(maxWidth: 460),
                child: GlassCard(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _form,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text('Tạo tài khoản mới',
                            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
                        const SizedBox(height: 6),
                        const Text('Tham gia cộng đồng Lô Tô Online cùng bạn bè',
                            style: TextStyle(color: AppColors.textDim)),
                        const SizedBox(height: 24),
                      TextFormField(
                        controller: _name,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                            hintText: 'Họ và tên đầy đủ (bắt buộc)',
                            prefixIcon: Icon(Icons.person_outline)),
                        validator: (v) => v == null || v.trim().length < 2
                            ? 'Vui lòng nhập họ và tên đầy đủ'
                            : v.trim().length > 40
                                ? 'Họ tên tối đa 40 ký tự'
                                : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _phone,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                            hintText: 'Số điện thoại Việt Nam (VD: 0912345678)',
                            prefixIcon: Icon(Icons.phone_android_rounded)),
                        validator: (v) => v == null || !ModerationService.isValidVietnamPhone(v)
                            ? 'Nhập số điện thoại di động Việt Nam hợp lệ (10 số)'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                            hintText: 'Email', prefixIcon: Icon(Icons.alternate_email)),
                        validator: (v) => v == null || !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim())
                            ? 'Email không hợp lệ'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _pass,
                        obscureText: _obscure,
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
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _confirm,
                        obscureText: _obscure,
                        decoration: const InputDecoration(
                            hintText: 'Nhập lại mật khẩu', prefixIcon: Icon(Icons.lock_reset)),
                        validator: (v) => v != _pass.text ? 'Mật khẩu không khớp' : null,
                      ),
                      const SizedBox(height: 14),
                      InkWell(
                        onTap: _pickBirthDate,
                        borderRadius: BorderRadius.circular(16),
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.cake_outlined),
                            labelText: 'Ngày tháng năm sinh (bắt buộc)',
                          ),
                          child: Text(
                            _birthDate == null
                                ? 'Chạm để chọn ngày tháng năm sinh...'
                                : '${DateFormat('dd/MM/yyyy').format(_birthDate!)} (${_ageOf(_birthDate!)} tuổi${_ageOf(_birthDate!) < 18 ? ' • Giới hạn 60p/ngày' : ''})',
                            style: TextStyle(
                                color: _birthDate == null ? AppColors.textDim : AppColors.textDark,
                                fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      CheckboxListTile(
                        value: _agree,
                        onChanged: (v) => setState(() => _agree = v ?? false),
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        activeColor: AppColors.primary,
                        title: Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
                          const Text('Tôi cam kết khai báo trung thực và đồng ý ',
                              style: TextStyle(fontSize: 13, color: AppColors.textDim)),
                          GestureDetector(
                            onTap: () => Navigator.push(context,
                                MaterialPageRoute(builder: (_) => const PolicyScreen())),
                            child: const Text('Điều khoản, Chính sách độ tuổi & Nội dung',
                                style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w800,
                                    decoration: TextDecoration.underline)),
                          ),
                        ]),
                      ),
                      const SizedBox(height: 12),
                      GradientButton(text: 'ĐĂNG KÝ', loading: _loading, onPressed: _submit),
                      const SizedBox(height: 18),
                      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        const Text('Đã có tài khoản?', style: TextStyle(color: AppColors.textDim)),
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Đăng nhập',
                              style: TextStyle(
                                  color: AppColors.primary, fontWeight: FontWeight.w800)),
                        ),
                      ]),
                    ],
                  ),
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
