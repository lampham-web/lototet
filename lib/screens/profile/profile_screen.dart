import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../models/app_user.dart';
import '../../services/auth_service.dart';
import '../../services/image_service.dart';
import '../../services/session.dart';
import '../../services/user_service.dart';
import '../../widgets/avatar.dart';
import '../../widgets/common.dart';
import '../admin/admin_screen.dart';
import '../game/game_widgets.dart';
import '../game/template_picker_screen.dart';
import '../legal/policy_screen.dart';
import 'shop_screen.dart';
import 'verification_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _uploading = false;

  Future<void> _changeAvatar() async {
    setState(() => _uploading = true);
    try {
      final data = await ImageService.instance
          .pick(source: ImageSource.gallery, maxSize: 400, quality: 70);
      if (data != null) {
        await UserService.instance.updateProfile(avatar: data);
        if (mounted) showSnack(context, 'Đã cập nhật ảnh đại diện');
      }
    } catch (e) {
      if (mounted) showSnack(context, AuthService.errorText(e), error: true);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _editProfile(AppUser me) async {
    final name = TextEditingController(text: me.displayName);
    final bio = TextEditingController(text: me.bio);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Chỉnh sửa hồ sơ'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, decoration: const InputDecoration(labelText: 'Tên hiển thị')),
          const SizedBox(height: 12),
          TextField(
              controller: bio,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Tiểu sử')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Hủy')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Lưu')),
        ],
      ),
    );
    if (ok == true && name.text.trim().length >= 2) {
      await UserService.instance.updateProfile(name: name.text, bio: bio.text);
      if (mounted) showSnack(context, 'Đã lưu hồ sơ');
    }
  }

  Future<void> _changePassword() async {
    final cur = TextEditingController();
    final nw = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Đổi mật khẩu'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
              controller: cur,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Mật khẩu hiện tại')),
          const SizedBox(height: 12),
          TextField(
              controller: nw,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Mật khẩu mới (>= 6 ký tự)')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Hủy')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Đổi')),
        ],
      ),
    );
    if (ok == true) {
      if (nw.text.length < 6) {
        if (mounted) showSnack(context, 'Mật khẩu mới tối thiểu 6 ký tự', error: true);
        return;
      }
      try {
        await AuthService.instance.changePassword(cur.text, nw.text);
        if (mounted) showSnack(context, 'Đổi mật khẩu thành công!');
      } catch (e) {
        if (mounted) showSnack(context, AuthService.errorText(e), error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = context.watch<Session>().user!;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
        children: [
          GlassCard(
            padding: const EdgeInsets.all(20),
            child: Column(children: [
              GestureDetector(
                onTap: _uploading ? null : _changeAvatar,
                child: Stack(children: [
                  UserAvatar(avatar: me.avatar, name: me.displayName, size: 90, ring: true),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(
                          shape: BoxShape.circle, gradient: AppColors.mainGradient),
                      child: _uploading
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.camera_alt, size: 16, color: Colors.white),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 12),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(me.displayName,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                if (me.isAdmin) ...[
                  const AdminVerifiedBadge(size: 22),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                        gradient: AppColors.goldGradient,
                        borderRadius: BorderRadius.circular(10)),
                    child: const Text('ADMIN',
                        style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF6A3B00))),
                  ),
                ],
              ]),
              Text(me.email, style: const TextStyle(color: AppColors.textDim, fontSize: 13)),
              if (me.bio.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(me.bio, textAlign: TextAlign.center),
              ],
              const SizedBox(height: 14),
              CoinBadge(
                coins: me.coins,
                onTap: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => const ShopScreen())),
              ),
              const SizedBox(height: 16),
              Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                _stat('Đã chơi', '${me.gamesPlayed}'),
                _stat('Thắng', '${me.gamesWon}'),
                _stat('Tổng thưởng', formatCoins(me.totalWinnings)),
              ]),
            ]),
          ),
          const SizedBox(height: 14),
          if (me.isAdmin) ...[
            GradientButton(
              text: 'TRANG QUẢN TRỊ ADMIN',
              icon: Icons.admin_panel_settings_rounded,
              gradient: AppColors.goldGradient,
              onPressed: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => const AdminScreen())),
            ),
            const SizedBox(height: 14),
          ],
          GlassCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(children: [
              _tile(Icons.shopping_bag_rounded, 'Cửa hàng nạp xu', 'Mua thêm xu khi hết',
                  () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ShopScreen()))),
              _tile(
                  Icons.verified_user_rounded,
                  'Xác minh Gmail & SĐT',
                  '${me.emailVerified ? '✅ Gmail' : '⚠️ Gmail'}  •  ${me.phoneVerified ? '✅ SĐT' : '⚠️ SĐT'}',
                  () => Navigator.push(
                      context, MaterialPageRoute(builder: (_) => const VerificationScreen()))),
              _tile(Icons.palette_rounded, 'Mẫu giấy lô tô', 'Chọn & mở khóa mẫu giấy đẹp',
                  () => Navigator.push(
                      context, MaterialPageRoute(builder: (_) => const TemplatePickerScreen()))),
              _tile(Icons.record_voice_over_rounded, 'Cài đặt giọng đọc & nhạc',
                  'Giọng Nam/Nữ, tốc độ, nhạc xổ số', () => showGameSettings(context)),
              _tile(Icons.gavel_rounded, 'Chính sách game (18+) & Điều khoản',
                  'Giới hạn độ tuổi, điều khoản sử dụng, bảo mật',
                  () => Navigator.push(
                      context, MaterialPageRoute(builder: (_) => const PolicyScreen()))),
              _tile(Icons.edit_rounded, 'Chỉnh sửa hồ sơ', 'Đổi tên hiển thị và tiểu sử',
                  () => _editProfile(me)),
              _tile(Icons.lock_reset_rounded, 'Đổi mật khẩu', 'Bảo mật tài khoản của bạn',
                  _changePassword),
              _tile(Icons.logout_rounded, 'Đăng xuất', 'Thoát khỏi tài khoản hiện tại', () async {
                final ok = await confirmDialog(
                    context, 'Đăng xuất?', 'Bạn muốn đăng xuất khỏi tài khoản này?',
                    ok: 'Đăng xuất', danger: true);
                if (ok) await AuthService.instance.logout();
              }, color: Colors.redAccent),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, String value) => Column(children: [
        Text(value,
            style: const TextStyle(
                fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.gold)),
        Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textDim)),
      ]);

  Widget _tile(IconData icon, String title, String sub, VoidCallback onTap, {Color? color}) =>
      ListTile(
        leading: Icon(icon, color: color ?? AppColors.secondary),
        title: Text(title,
            style: TextStyle(fontWeight: FontWeight.w700, color: color ?? AppColors.textDark)),
        subtitle: Text(sub, style: const TextStyle(fontSize: 12, color: AppColors.textDim)),
        trailing: const Icon(Icons.chevron_right, color: AppColors.textDim),
        onTap: onTap,
      );
}
