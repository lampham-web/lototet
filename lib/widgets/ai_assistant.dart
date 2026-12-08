import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../models/app_user.dart';
import '../services/session.dart';
import 'common.dart';

class _AiMsg {
  final String text;
  final bool fromUser;
  final bool showTicketBtn;
  _AiMsg(this.text, {this.fromUser = false, this.showTicketBtn = false});
}

/// Nút linh vật AI cute ở góc dưới bên phải + cửa sổ bong bóng chat hỗ trợ người dùng.
class AiAssistantOverlay extends StatefulWidget {
  const AiAssistantOverlay({super.key});

  @override
  State<AiAssistantOverlay> createState() => _AiAssistantOverlayState();
}

class _AiAssistantOverlayState extends State<AiAssistantOverlay> {
  bool _open = false;
  bool _showHint = true;
  bool _typing = false;
  final _ctrl = TextEditingController();
  final _scroll = ScrollController();

  final List<_AiMsg> _msgs = [
    _AiMsg(
      'Xin chào! Mình là Bé Lô Tô AI 🤖✨\n'
      'Bạn đang gặp sự cố hay cần hướng dẫn gì cứ nhắn mình nha!',
    ),
  ];

  static const _quickQuestions = [
    '💰 Hết xu làm sao?',
    '🎲 Cách chơi & Báo chờ 4 số',
    '🔊 Chỉnh giọng đọc & nhạc',
    '🆘 Báo sự cố cho Admin',
  ];

  @override
  void dispose() {
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send(String text) async {
    final q = text.trim();
    if (q.isEmpty) return;
    _ctrl.clear();
    setState(() {
      _msgs.add(_AiMsg(q, fromUser: true));
      _typing = true;
    });
    _scrollBottom();

    await Future.delayed(const Duration(milliseconds: 450));
    if (!mounted) return;
    final reply = _generateReply(q);
    setState(() {
      _typing = false;
      _msgs.add(reply);
    });
    _scrollBottom();
  }

  _AiMsg _generateReply(String input) {
    final s = input.toLowerCase();
    if (s.contains('admin') ||
        s.contains('sự cố') ||
        s.contains('su co') ||
        s.contains('lỗi') ||
        s.contains('loi') ||
        s.contains('mất xu') ||
        s.contains('khiếu nại') ||
        s.contains('bị khóa')) {
      return _AiMsg(
        'Mình rất tiếc khi bạn gặp sự cố 🥺\n'
        'Bạn có thể bấm nút bên dưới để gửi phiếu hỗ trợ trực tiếp cho Admin kèm mô tả chi tiết, Admin sẽ kiểm tra và xử lý sớm nhất nhé!',
        showTicketBtn: true,
      );
    }
    if (s.contains('xu') || s.contains('nạp') || s.contains('nap') || s.contains('tiền')) {
      return _AiMsg(
        '💰 Về Xu trong game:\n'
        '• Mỗi tài khoản mới được tặng 50.000 xu.\n'
        '• Hằng ngày bạn có thể bấm **Điểm danh** (+5.000 xu) và quay **Vòng quay may mắn** (trúng đến 50.000 xu) ngay tại Sảnh chính!\n'
        '• Khi hết xu, bấm vào số xu ở góc trên phải để vào **Cửa hàng xu** tạo đơn nạp VietQR nhé.',
      );
    }
    if (s.contains('chơi') ||
        s.contains('choi') ||
        s.contains('báo chờ') ||
        s.contains('bao cho') ||
        s.contains('kinh') ||
        s.contains('4 số') ||
        s.contains('ghép')) {
      return _AiMsg(
        '🎲 Hướng dẫn chơi Lô Tô:\n'
        '• Bấm **CHƠI NGAY** để tự động ghép với người lạ cùng mức cược, hoặc **Tạo phòng / Nhập mã phòng** để chơi cùng bạn bè.\n'
        '• Khi có **4 số** trên cùng 1 hàng, nút cam **🔔 BÁO CHỜ (4 SỐ)** sẽ hiện ra — bấm để báo cả phòng cùng biết!\n'
        '• Đủ **5 số** trên 1 hàng, bấm **🎉 BÁO KINH NGAY** — cả phòng sẽ dừng lại và chúc mừng bạn!',
      );
    }
    if (s.contains('giọng') ||
        s.contains('giong') ||
        s.contains('đọc') ||
        s.contains('nhạc') ||
        s.contains('nhac') ||
        s.contains('loa') ||
        s.contains('tiếng')) {
      return _AiMsg(
        '🔊 Về Giọng đọc & Nhạc xổ số:\n'
        '• Vào biểu tượng **Cài đặt (⚙️)** trong phòng hoặc tab **Tôi → Cài đặt giọng đọc & nhạc**.\n'
        '• Bạn có thể chọn **👩 Giọng Nữ** hoặc **👨 Giọng Nam**, bật/tắt **Nhạc nền xổ số**, chỉnh tốc độ đọc và bật **Tự động đánh dấu số**.\n'
        '• Mẹo: Mở bằng trình duyệt Microsoft Edge hoặc tăng âm lượng máy để nghe giọng tiếng Việt mượt nhất!',
      );
    }
    if (s.contains('bạn') || s.contains('nhắn') || s.contains('chat') || s.contains('mời')) {
      return _AiMsg(
        '💬 Kết bạn & Nhắn tin:\n'
        '• Vào tab **Bạn bè → Tìm kiếm** để tìm theo tên hoặc Gmail.\n'
        '• Chấm xanh 🟢 nghĩa là bạn bè đang online; khi offline sẽ hiện thời gian hoạt động gần nhất.\n'
        '• Trong phòng chơi, bấm nút **Mời bạn** để gửi lời mời trực tiếp qua popup và tin nhắn!',
      );
    }
    if (s.contains('khoảnh khắc') ||
        s.contains('locket') ||
        s.contains('ảnh') ||
        s.contains('riêng tư') ||
        s.contains('báo cáo')) {
      return _AiMsg(
        '📸 Khoảnh khắc (kiểu Locket):\n'
        '• Vào tab **Khoảnh khắc** → bấm nút máy ảnh góc trên phải để chụp ảnh hoặc viết trạng thái.\n'
        '• Bạn có thể chọn quyền hiển thị: **🌍 Công khai**, **👥 Bạn bè** hoặc **🔒 Riêng tư**.\n'
        '• Nếu thấy bài vi phạm, bấm biểu tượng cờ **🚩** để báo cáo cho Admin xử lý ngay!',
      );
    }
    if (s.contains('xác minh') ||
        s.contains('sđt') ||
        s.contains('sdt') ||
        s.contains('gmail') ||
        s.contains('tuổi') ||
        s.contains('60 phút')) {
      return _AiMsg(
        '🛡️ Xác minh & Quy định độ tuổi:\n'
        '• Vào tab **Tôi → Xác minh Gmail & SĐT** để xác nhận Gmail và nhận OTP xác thực số điện thoại Việt Nam.\n'
        '• Theo quy định, tài khoản dưới 18 tuổi được giới hạn tối đa **60 phút/trò chơi** và **180 phút/ngày** để bảo vệ sức khỏe.',
      );
    }
    if (s.contains('mật khẩu') || s.contains('quên')) {
      return _AiMsg(
        '🔑 Quên / Đổi mật khẩu:\n'
        '• Ở màn hình Đăng nhập bấm **Quên mật khẩu?** để nhận email đặt lại mật khẩu.\n'
        '• Nếu đã đăng nhập, vào tab **Tôi → Đổi mật khẩu**.',
      );
    }
    return _AiMsg(
      'Mình đã ghi nhận câu hỏi của bạn! 🤖\n'
      'Bạn có thể hỏi mình về: *cách chơi, báo chờ 4 số, nạp xu, giọng đọc, kết bạn, khoảnh khắc, xác minh SĐT/Gmail* — hoặc bấm nút dưới đây để gửi trực tiếp cho Admin hỗ trợ nhé!',
      showTicketBtn: true,
    );
  }

  Future<void> _openTicketDialog(AppUser me) async {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Row(children: [
          Icon(Icons.support_agent_rounded, color: AppColors.primary),
          SizedBox(width: 8),
          Text('Gửi sự cố cho Admin'),
        ]),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            controller: titleCtrl,
            decoration: const InputDecoration(labelText: 'Tiêu đề sự cố (VD: Lỗi nạp xu)'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: descCtrl,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Mô tả chi tiết vấn đề bạn gặp phải...'),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Hủy')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Gửi ngay')),
        ],
      ),
    );
    if (ok == true && descCtrl.text.trim().isNotEmpty) {
      try {
        await FirebaseFirestore.instance.collection('support_tickets').add({
          'userId': me.uid,
          'userName': me.displayName,
          'userEmail': me.email,
          'title': titleCtrl.text.trim().isEmpty ? 'Yêu cầu hỗ trợ' : titleCtrl.text.trim(),
          'message': descCtrl.text.trim(),
          'status': 'open',
          'adminReply': '',
          'createdAt': FieldValue.serverTimestamp(),
        });
        if (mounted) {
          setState(() {
            _msgs.add(_AiMsg(
                '✅ Đã gửi yêu cầu hỗ trợ lên Admin thành công! Admin sẽ xem và xử lý sớm nhất cho bạn nha 💚'));
          });
          _scrollBottom();
          showSnack(context, 'Đã gửi phiếu hỗ trợ cho Admin!');
        }
      } catch (e) {
        if (mounted) showSnack(context, 'Không gửi được: $e', error: true);
      }
    }
    titleCtrl.dispose();
    descCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final me = context.watch<Session>().user;
    if (me == null) return const SizedBox.shrink();
    final size = MediaQuery.of(context).size;

    return Positioned(
      right: 14,
      bottom: 86,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_open)
            Container(
              width: (size.width - 28).clamp(280.0, 360.0),
              height: (size.height * 0.56).clamp(340.0, 480.0),
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.border),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.16),
                    blurRadius: 28,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(children: [
                // Header bong bóng chat AI
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                  decoration: const BoxDecoration(gradient: AppColors.mainGradient),
                  child: Row(children: [
                    const SizedBox(
                      width: 38,
                      height: 38,
                      child: CuteAiMascot(size: 38, compact: true),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Bé Lô Tô AI',
                            style: TextStyle(
                                color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15)),
                        Text('● Trợ lý hỗ trợ 24/7',
                            style: TextStyle(color: Color(0xFFA7F3D0), fontSize: 11.5)),
                      ]),
                    ),
                    IconButton(
                      tooltip: 'Gửi sự cố cho Admin',
                      onPressed: () => _openTicketDialog(me),
                      icon: const Icon(Icons.support_agent_rounded, color: Colors.white),
                    ),
                    IconButton(
                      onPressed: () => setState(() => _open = false),
                      icon: const Icon(Icons.close_rounded, color: Colors.white),
                    ),
                  ]),
                ),
                // Danh sách tin nhắn
                Expanded(
                  child: ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.all(12),
                    itemCount: _msgs.length + (_typing ? 1 : 0),
                    itemBuilder: (_, i) {
                      if (_typing && i == _msgs.length) {
                        return const Align(
                          alignment: Alignment.centerLeft,
                          child: Padding(
                            padding: EdgeInsets.symmetric(vertical: 6),
                            child: Text('🤖 Bé AI đang gõ...',
                                style: TextStyle(color: AppColors.textDim, fontSize: 12)),
                          ),
                        );
                      }
                      final m = _msgs[i];
                      return Align(
                        alignment: m.fromUser ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                          constraints: const BoxConstraints(maxWidth: 265),
                          decoration: BoxDecoration(
                            gradient: m.fromUser ? AppColors.mainGradient : null,
                            color: m.fromUser ? null : AppColors.cardLight,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(
                              m.text,
                              style: TextStyle(
                                fontSize: 13,
                                height: 1.4,
                                color: m.fromUser ? Colors.white : AppColors.textDark,
                              ),
                            ),
                            if (m.showTicketBtn) ...[
                              const SizedBox(height: 8),
                              FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  visualDensity: VisualDensity.compact,
                                ),
                                onPressed: () => _openTicketDialog(me),
                                icon: const Icon(Icons.send_rounded, size: 15),
                                label: const Text('Gửi phiếu hỗ trợ Admin',
                                    style: TextStyle(fontSize: 12)),
                              ),
                            ],
                          ]),
                        ),
                      );
                    },
                  ),
                ),
                // Gợi ý nhanh
                SizedBox(
                  height: 34,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    scrollDirection: Axis.horizontal,
                    itemCount: _quickQuestions.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 6),
                    itemBuilder: (_, i) => ActionChip(
                      label: Text(_quickQuestions[i], style: const TextStyle(fontSize: 11.5)),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => _send(_quickQuestions[i]),
                    ),
                  ),
                ),
                // Ô nhập tin nhắn
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
                  child: Row(children: [
                    Expanded(
                      child: TextField(
                        controller: _ctrl,
                        decoration: const InputDecoration(
                          hintText: 'Hỏi Bé AI về sự cố...',
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        ),
                        onSubmitted: _send,
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton.filled(
                      style: IconButton.styleFrom(backgroundColor: AppColors.primary),
                      onPressed: () => _send(_ctrl.text),
                      icon: const Icon(Icons.send_rounded, color: Colors.white, size: 18),
                    ),
                  ]),
                ),
              ]),
            ),

          // Nút AI Cute nổi ở góc dưới bên phải
          Row(mainAxisSize: MainAxisSize.min, children: [
            if (!_open && _showHint)
              GestureDetector(
                onTap: () => setState(() {
                  _open = true;
                  _showHint = false;
                }),
                child: Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.primary.withValues(alpha: 0.35)),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 12,
                          offset: const Offset(0, 4)),
                    ],
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Text('Cần hỗ trợ? 💬',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary)),
                    const SizedBox(width: 4),
                    GestureDetector(
                      onTap: () => setState(() => _showHint = false),
                      child: const Icon(Icons.close, size: 14, color: AppColors.textDim),
                    ),
                  ]),
                ),
              ),
            GestureDetector(
              onTap: () => setState(() {
                _open = !_open;
                _showHint = false;
              }),
              child: _open
                  ? Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: AppColors.mainGradient,
                        border: Border.all(color: Colors.white, width: 3),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.4),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: const Icon(Icons.close_rounded, color: Colors.white, size: 28),
                    )
                  : const CuteAiMascot(size: 82),
            ),
          ]),
        ],
      ),
    );
  }
}

/// Linh vật Bé Robot AI 3D cute: có tay vẫy, chân đung đưa, ăng-ten phát sáng & chớp mắt tự nhiên!
class CuteAiMascot extends StatefulWidget {
  final double size;
  final bool compact;
  const CuteAiMascot({super.key, this.size = 82, this.compact = false});

  @override
  State<CuteAiMascot> createState() => _CuteAiMascotState();
}

class _CuteAiMascotState extends State<CuteAiMascot> with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..repeat();

  Timer? _blinkTimer;
  bool _blinking = false;

  @override
  void initState() {
    super.initState();
    _scheduleBlink();
  }

  void _scheduleBlink() {
    _blinkTimer?.cancel();
    _blinkTimer = Timer(const Duration(milliseconds: 2600), () async {
      if (!mounted) return;
      setState(() => _blinking = true);
      await Future.delayed(const Duration(milliseconds: 170));
      if (!mounted) return;
      setState(() => _blinking = false);
      _scheduleBlink();
    });
  }

  @override
  void dispose() {
    _blinkTimer?.cancel();
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _anim,
        builder: (_, _) => CustomPaint(
          painter: _CuteRobot3DPainter(
            t: _anim.value,
            blinking: _blinking,
            compact: widget.compact,
          ),
        ),
      ),
    );
  }
}

class _CuteRobot3DPainter extends CustomPainter {
  final double t; // 0..1
  final bool blinking;
  final bool compact;
  _CuteRobot3DPainter({required this.t, required this.blinking, required this.compact});

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final phase = t * 2 * pi;
    final floatY = compact ? 0.0 : sin(phase) * (s * 0.035);
    final waveAngle = sin(phase * 2) * 0.42; // tay phải vẫy chào
    final leftArmAngle = sin(phase) * 0.18;
    final leftLegAngle = sin(phase) * 0.22;
    final rightLegAngle = -sin(phase) * 0.22;

    // 1. Bóng đổ 3D dưới chân
    if (!compact) {
      final shadowScale = 1.0 - (sin(phase) * 0.12);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(s * 0.5, s * 0.94),
          width: s * 0.44 * shadowScale,
          height: s * 0.08 * shadowScale,
        ),
        Paint()..color = const Color(0xFF0F766E).withValues(alpha: 0.22),
      );
    }

    canvas.save();
    canvas.translate(0, floatY);

    // 2. Hai chân 3D đung đưa
    if (!compact) {
      void drawLeg(double cx, double angle) {
        canvas.save();
        canvas.translate(cx, s * 0.74);
        canvas.rotate(angle);
        final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(-s * 0.065, 0, s * 0.13, s * 0.15),
          Radius.circular(s * 0.065),
        );
        canvas.drawRRect(
          rect,
          Paint()
            ..shader = const LinearGradient(
              colors: [Color(0xFF38BDF8), Color(0xFF0F766E)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ).createShader(rect.outerRect),
        );
        canvas.restore();
      }

      drawLeg(s * 0.40, leftLegAngle);
      drawLeg(s * 0.60, rightLegAngle);
    }

    // 3. Cánh tay trái 3D
    if (!compact) {
      canvas.save();
      canvas.translate(s * 0.24, s * 0.58);
      canvas.rotate(0.45 + leftArmAngle);
      final armL = RRect.fromRectAndRadius(
        Rect.fromLTWH(-s * 0.055, 0, s * 0.11, s * 0.19),
        Radius.circular(s * 0.055),
      );
      canvas.drawRRect(
        armL,
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0xFFFFFFFF), Color(0xFFCBD5E1)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ).createShader(armL.outerRect),
      );
      canvas.drawCircle(
          Offset(0, s * 0.18), s * 0.048, Paint()..color = const Color(0xFF0EA5E9));
      canvas.restore();
    }

    // 4. Cánh tay phải 3D giơ lên vẫy chào
    if (!compact) {
      canvas.save();
      canvas.translate(s * 0.76, s * 0.56);
      canvas.rotate(-2.25 + waveAngle);
      final armR = RRect.fromRectAndRadius(
        Rect.fromLTWH(-s * 0.055, 0, s * 0.11, s * 0.20),
        Radius.circular(s * 0.055),
      );
      canvas.drawRRect(
        armR,
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0xFFFFFFFF), Color(0xFFCBD5E1)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ).createShader(armR.outerRect),
      );
      canvas.drawCircle(
          Offset(0, s * 0.19), s * 0.05, Paint()..color = const Color(0xFFF59E0B));
      canvas.restore();
    }

    // 5. Thân tròn 3D bóng loáng
    if (!compact) {
      final bodyRect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(s * 0.5, s * 0.66), width: s * 0.44, height: s * 0.28),
        Radius.circular(s * 0.14),
      );
      canvas.drawRRect(
        bodyRect,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.35, -0.45),
            radius: 0.9,
            colors: const [Color(0xFFFFFFFF), Color(0xFFE0F2FE), Color(0xFF94A3B8)],
          ).createShader(bodyRect.outerRect),
      );
      // Huy hiệu tròn trước ngực
      canvas.drawCircle(
        Offset(s * 0.5, s * 0.67),
        s * 0.065,
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0xFFFBBF24), Color(0xFFEA580C)],
          ).createShader(Rect.fromCircle(center: Offset(s * 0.5, s * 0.67), radius: s * 0.065)),
      );
      canvas.drawCircle(Offset(s * 0.5, s * 0.67), s * 0.032, Paint()..color = Colors.white);
    }

    // 6. Ăng-ten phát sáng trên đỉnh đầu
    final headCy = compact ? s * 0.54 : s * 0.36;
    final headW = compact ? s * 0.78 : s * 0.58;
    final headH = compact ? s * 0.66 : s * 0.44;

    canvas.drawLine(
      Offset(s * 0.5, headCy - headH * 0.5),
      Offset(s * 0.5, headCy - headH * 0.5 - s * 0.11),
      Paint()
        ..color = const Color(0xFF0F766E)
        ..strokeWidth = s * 0.03
        ..strokeCap = StrokeCap.round,
    );
    final glowPulse = 0.65 + 0.35 * sin(phase * 2);
    final antPos = Offset(s * 0.5, headCy - headH * 0.5 - s * 0.12);
    canvas.drawCircle(
      antPos,
      s * 0.085,
      Paint()..color = const Color(0xFFFBBF24).withValues(alpha: 0.35 * glowPulse),
    );
    canvas.drawCircle(antPos, s * 0.048, Paint()..color = const Color(0xFFF59E0B));

    // 7. Tai nghe 2 bên đầu
    for (final dir in [-1, 1]) {
      final ear = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(s * 0.5 + dir * (headW * 0.52), headCy),
          width: s * 0.09,
          height: headH * 0.42,
        ),
        Radius.circular(s * 0.05),
      );
      canvas.drawRRect(ear, Paint()..color = const Color(0xFF0F766E));
    }

    // 8. Đầu tròn 3D glossy
    final headRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(s * 0.5, headCy), width: headW, height: headH),
      Radius.circular(headH * 0.46),
    );
    canvas.drawRRect(
      headRect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.5),
          radius: 0.95,
          colors: const [Color(0xFFFFFFFF), Color(0xFFF0FDFA), Color(0xFFCBD5E1)],
        ).createShader(headRect.outerRect),
    );
    canvas.drawRRect(
      headRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.02
        ..color = const Color(0xFF0F766E).withValues(alpha: 0.35),
    );

    // 9. Màn hình mặt kính 3D
    final visor = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(s * 0.5, headCy + headH * 0.04),
        width: headW * 0.78,
        height: headH * 0.66,
      ),
      Radius.circular(headH * 0.28),
    );
    canvas.drawRRect(
      visor,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(visor.outerRect),
    );
    // Vệt bóng phản chiếu trên kính
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(s * 0.43, headCy - headH * 0.16),
        width: headW * 0.26,
        height: headH * 0.10,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.22),
    );

    // 10. Đôi mắt chớp sáng dễ thương + má hồng + miệng cười
    final eyeY = headCy + headH * 0.01;
    final eyeDx = headW * 0.17;
    if (blinking) {
      final blinkPaint = Paint()
        ..color = const Color(0xFF38BDF8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.028
        ..strokeCap = StrokeCap.round;
      for (final dir in [-1, 1]) {
        final cx = s * 0.5 + dir * eyeDx;
        final path = Path()
          ..moveTo(cx - headW * 0.07, eyeY + s * 0.01)
          ..quadraticBezierTo(cx, eyeY - s * 0.035, cx + headW * 0.07, eyeY + s * 0.01);
        canvas.drawPath(path, blinkPaint);
      }
    } else {
      for (final dir in [-1, 1]) {
        final c = Offset(s * 0.5 + dir * eyeDx, eyeY);
        canvas.drawCircle(c, headH * 0.14, Paint()..color = const Color(0xFF38BDF8));
        canvas.drawCircle(
          Offset(c.dx - headH * 0.04, c.dy - headH * 0.04),
          headH * 0.055,
          Paint()..color = Colors.white,
        );
      }
    }

    // Má hồng cute
    for (final dir in [-1, 1]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(s * 0.5 + dir * headW * 0.27, headCy + headH * 0.15),
          width: headW * 0.11,
          height: headH * 0.07,
        ),
        Paint()..color = const Color(0xFFFB7185).withValues(alpha: 0.65),
      );
    }

    // Miệng cười chúm chím
    final smile = Path()
      ..moveTo(s * 0.5 - headW * 0.07, headCy + headH * 0.16)
      ..quadraticBezierTo(
          s * 0.5, headCy + headH * 0.24, s * 0.5 + headW * 0.07, headCy + headH * 0.16);
    canvas.drawPath(
      smile,
      Paint()
        ..color = const Color(0xFF38BDF8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.022
        ..strokeCap = StrokeCap.round,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CuteRobot3DPainter old) =>
      old.t != t || old.blinking != blinking;
}
