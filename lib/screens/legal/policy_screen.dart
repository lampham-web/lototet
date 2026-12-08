import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../widgets/common.dart';

/// Màn hình Điều khoản sử dụng, Chính sách giới hạn độ tuổi 18+ và Chính sách bảo mật.
class PolicyScreen extends StatelessWidget {
  final int initialTab;
  const PolicyScreen({super.key, this.initialTab = 0});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      initialIndex: initialTab,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Chính sách & Điều khoản'),
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Chính sách 12+'),
              Tab(text: 'Điều khoản sử dụng'),
              Tab(text: 'Bảo mật thông tin'),
            ],
          ),
        ),
        body: GradientBackground(
          child: TabBarView(children: [
            _agePolicyTab(),
            _termsTab(),
            _privacyTab(),
          ]),
        ),
      ),
    );
  }

  Widget _agePolicyTab() => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GlassCard(
            gradient: const LinearGradient(colors: [Color(0xFFDC2626), Color(0xFFEA580C)]),
            child: const Row(children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: Colors.white,
                child: Text('12+',
                    style: TextStyle(
                        color: Color(0xFFDC2626), fontWeight: FontWeight.w900, fontSize: 18)),
              ),
              SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('PHÂN LOẠI ĐỘ TUỔI: 12+ (DƯỚI 18T GIỚI HẠN 60 PHÚT)',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13.5)),
                  SizedBox(height: 4),
                  Text('Chơi quá 180 phút một ngày sẽ ảnh hưởng xấu đến sức khỏe.',
                      style: TextStyle(color: Colors.white70, fontSize: 12.5)),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 14),
          _section(
            '1. Quy định định danh & Độ tuổi (Nghị định 147)',
            '• Khi đăng ký tài khoản, người chơi bắt buộc cung cấp đầy đủ: Họ và tên, Ngày tháng năm sinh và Số điện thoại di động tại Việt Nam.\n'
                '• Người chơi phải xác thực tài khoản bằng số điện thoại di động Việt Nam (OTP) và xác minh Gmail.\n'
                '• Hệ thống phân loại độ tuổi rõ ràng và hiển thị khuyến cáo sức khỏe trong suốt quá trình chơi.',
          ),
          _section(
            '2. Kiểm soát thời gian chơi cho người dưới 18 tuổi',
            '• Với người chơi dưới 18 tuổi: hệ thống tự động giới hạn thời gian chơi tối đa 60 phút/trò chơi/ngày và tổng cộng không quá 180 phút/ngày cho tất cả các trò chơi.\n'
                '• Khi hết 60 phút, hệ thống tự động tạm khóa chức năng vào phòng chơi đến ngày hôm sau.\n'
                '• Khuyến cáo chung: "Chơi quá 180 phút một ngày sẽ ảnh hưởng xấu đến sức khỏe."',
          ),
          _section(
            '3. Nội dung lành mạnh — Không cờ bạc/casino, không đồi trụy',
            '• Ứng dụng là trò chơi dân gian giải trí, TUYỆT ĐỐI KHÔNG mô phỏng cờ bạc/casino, KHÔNG cho phép đổi xu thành tiền thật hay hiện vật.\n'
                '• Nghiêm cấm đăng tải Khoảnh khắc (Locket), hình ảnh, bình luận hoặc tin nhắn có nội dung đồi trụy, khiêu dâm, bạo lực, kích động hoặc vi phạm pháp luật.\n'
                '• Hệ thống có bộ lọc kiểm duyệt tự động và nút Báo cáo vi phạm để Admin xóa ngay lập tức và khóa vĩnh viễn tài khoản vi phạm.',
          ),
        ],
      );

  Widget _termsTab() => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _section(
            '1. Tài khoản & Xác minh',
            '• Mỗi người dùng nên xác minh Gmail và Số điện thoại để bảo vệ tài khoản và khôi phục mật khẩu khi cần.\n'
                '• Người dùng chịu trách nhiệm bảo mật mật khẩu đăng nhập của mình.\n'
                '• Mỗi tài khoản mới được tặng 50.000 xu miễn phí để trải nghiệm.',
          ),
          _section(
            '2. Quy tắc cộng đồng (Chat & Khoảnh khắc)',
            '• Không đăng tải hình ảnh, bình luận, tin nhắn có nội dung phản cảm, bạo lực, kích động thù địch hoặc vi phạm pháp luật Việt Nam.\n'
                '• Tôn trọng người chơi khác trong phòng lô tô và khi nhắn tin.\n'
                '• Không spam lời mời kết bạn hoặc gửi nội dung lừa đảo.',
          ),
          _section(
            '3. Quyền quản trị (Admin)',
            '• Quản trị viên có quyền xóa bài đăng vi phạm, đóng phòng chơi bất thường, điều chỉnh số dư xu khi có sai sót kỹ thuật và khóa vĩnh viễn tài khoản vi phạm điều khoản mà không cần báo trước.',
          ),
          _section(
            '4. Giao dịch nạp xu',
            '• Các gói nạp xu chỉ nhằm mục đích duy trì máy chủ và giải trí trong ứng dụng.\n'
                '• Đơn nạp sau khi đã được Admin duyệt và cộng xu sẽ không thể hoàn trả.',
          ),
        ],
      );

  Widget _privacyTab() => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _section(
            '1. Dữ liệu chúng tôi thu thập',
            '• Thông tin tài khoản: Tên hiển thị, địa chỉ Gmail, Số điện thoại (khi xác minh), Ngày sinh, Ảnh đại diện.\n'
                '• Dữ liệu hoạt động: Trạng thái Online/Offline, lịch sử ván chơi, tin nhắn và các khoảnh khắc bạn đăng tải.',
          ),
          _section(
            '2. Kiểm soát quyền riêng tư',
            '• Khi đăng Khoảnh khắc (Locket), bạn có toàn quyền chọn chế độ hiển thị: Công khai, Bạn bè hoặc Chỉ mình tôi (Riêng tư), và có thể thay đổi hoặc xóa bất kỳ lúc nào.\n'
                '• Chúng tôi cam kết không bán hoặc chia sẻ dữ liệu cá nhân của bạn cho bên thứ ba.',
          ),
          _section(
            '3. Bảo mật & Lưu trữ',
            '• Dữ liệu được bảo vệ bằng hệ thống xác thực và quy tắc bảo mật của Google Firebase.\n'
                '• Bạn có thể liên hệ Admin để yêu cầu xóa toàn bộ dữ liệu tài khoản của mình.',
          ),
        ],
      );

  Widget _section(String title, String body) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: GlassCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.primary)),
            const SizedBox(height: 8),
            Text(body, style: const TextStyle(height: 1.55, color: AppColors.textDark)),
          ]),
        ),
      );
}
