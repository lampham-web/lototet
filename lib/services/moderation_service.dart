import 'package:cloud_firestore/cloud_firestore.dart';

/// Bộ lọc kiểm duyệt nội dung: nghiêm cấm cờ bạc/casino, đồi trụy, vi phạm pháp luật.
class ModerationService {
  ModerationService._();
  static final instance = ModerationService._();

  static final List<String> _bannedKeywords = [
    // Cờ bạc / casino / cá độ trái phép
    'casino', 'cờ bạc', 'co bac', 'cá độ', 'ca do', 'tài xỉu', 'tai xiu',
    'xóc đĩa', 'xoc dia', 'nổ hũ', 'no hu', 'đánh bạc', 'danh bac',
    'đổi thưởng tiền thật', 'doi thuong', 'rút tiền mặt', 'rut tien mat',
    'nhà cái', 'nha cai', 'lô đề', 'lo de', 'bet88', 'kubet', 'sunwin',
    // Đồi trụy / phản cảm / vi phạm
    'sex', 'porn', 'xxx', 'khiêu dâm', 'khieu dam', 'đồi trụy', 'doi truy',
    'mại dâm', 'mai dam', 'gái gọi', 'gai goi', 'clip nóng', 'clip nong',
    '18+ nóng', 'khỏa thân', 'khoa than', 'ma túy', 'ma tuy', 'cần sa', 'can sa',
  ];

  /// Trả về thông báo lỗi nếu văn bản chứa nội dung vi phạm, ngược lại trả về null.
  static String? validateText(String text) {
    final lower = text.toLowerCase();
    for (final kw in _bannedKeywords) {
      if (lower.contains(kw)) {
        return 'Nội dung chứa từ khóa bị cấm ("$kw"). Nghiêm cấm nội dung đồi trụy, cờ bạc/casino hoặc vi phạm pháp luật!';
      }
    }
    return null;
  }

  /// Kiểm tra số điện thoại di động Việt Nam hợp lệ (10 chữ số đầu 03, 05, 07, 08, 09).
  static bool isValidVietnamPhone(String raw) {
    var s = raw.replaceAll(RegExp(r'[\s\-\.]'), '');
    if (s.startsWith('+84')) s = '0${s.substring(3)}';
    if (s.startsWith('84') && s.length == 11) s = '0${s.substring(2)}';
    return RegExp(r'^(03|05|07|08|09)\d{8}$').hasMatch(s);
  }

  static String normalizeVietnamPhone(String raw) {
    var s = raw.replaceAll(RegExp(r'[\s\-\.]'), '');
    if (s.startsWith('+84')) s = '0${s.substring(3)}';
    if (s.startsWith('84') && s.length == 11) s = '0${s.substring(2)}';
    return s;
  }

  /// Gửi báo cáo bài đăng khoảnh khắc vi phạm lên Admin.
  Future<void> reportPost({
    required String postId,
    required String postAuthorName,
    required String postCaption,
    required String reporterId,
    required String reporterName,
    required String reason,
  }) =>
      FirebaseFirestore.instance.collection('reports').add({
        'postId': postId,
        'postAuthorName': postAuthorName,
        'postCaption': postCaption,
        'reporterId': reporterId,
        'reporterName': reporterName,
        'reason': reason,
        'status': 'open',
        'createdAt': FieldValue.serverTimestamp(),
      });
}
