import 'dart:math';

import 'package:intl/intl.dart';

final _coinFormat = NumberFormat.decimalPattern('vi_VN');

String formatCoins(int value) => _coinFormat.format(value);

String formatVnd(int value) => '${_coinFormat.format(value)}đ';

/// Đọc số (1..99) bằng tiếng Việt.
String numberToVietnamese(int n) {
  const digits = ['không', 'một', 'hai', 'ba', 'bốn', 'năm', 'sáu', 'bảy', 'tám', 'chín'];
  if (n < 10) return digits[n];
  if (n == 10) return 'mười';
  final t = n ~/ 10;
  final u = n % 10;
  final tens = t == 1 ? 'mười' : '${digits[t]} mươi';
  if (u == 0) return tens;
  String unit;
  if (u == 1) {
    unit = t == 1 ? 'một' : 'mốt';
  } else if (u == 5) {
    unit = 'lăm';
  } else if (u == 4 && t > 1) {
    unit = 'tư';
  } else {
    unit = digits[u];
  }
  return '$tens $unit';
}

final _rnd = Random();

const _intros = [
  'Lô tô đây, lô tô đây, bà con ơi!',
  'Cờ ra con mấy, con mấy gì ra nè!',
  'Lắng tai nghe kỹ, dò cho thật nhanh nha bà con!',
  'Tò te tí te, gánh lô tô lại về!',
  'Ai đang chờ kinh thì chuẩn bị la lên nha!',
  'Ra rồi, ra rồi, con số đẹp quá trời ơi!',
  'Bà con cô bác ơi, nhìn lên tờ giấy liền nha!',
];

const _rhymes = <int, String>{
  1: 'Một cây làm chẳng nên non, ba cây chụm lại nên hòn núi cao',
  2: 'Hai con mắt ngó, đôi lứa xứng đôi',
  3: 'Ba ông táo quân, chụm đầu kể chuyện',
  4: 'Bốn mùa xuân hạ thu đông, chúc bà con phát tài',
  5: 'Năm ngón tay ngoan, năm châu bốn biển',
  6: 'Sáu câu vọng cổ, ngọt lịm miền Tây',
  7: 'Bảy nổi ba chìm, chín lênh đênh',
  8: 'Tám phương hội tụ, phát tài phát lộc',
  9: 'Chín bỏ làm mười, cười lên cho tươi',
  10: 'Mười phân vẹn mười, tròn trịa yêu thương',
  12: 'Mười hai bến nước, trong nhờ đục chịu',
  15: 'Trăng rằm mười lăm, sáng soi khắp chốn',
  18: 'Mười tám đôi mươi, tuổi xuân phơi phới',
  20: 'Hai mươi tuổi trẻ, rạng rỡ nụ cười',
  24: 'Hai tư giờ nhớ, thương hoài không nguôi',
  27: 'Bé ơi hai bảy, mau mau dò liền',
  30: 'Ba mươi Tết đến, sum vầy bên nhau',
  33: 'Ba ba hai con, chậm mà chắc nha',
  36: 'Ba sáu phố phường, tấp nập người qua',
  39: 'Thần tài nhỏ ba chín, rước lộc về nhà',
  45: 'Bốn lăm bốn lăm, nghe là thấy mê',
  49: 'Bốn chín chưa qua, năm ba đã tới',
  50: 'Năm mươi năm chẵn, giữa đường hạnh phúc',
  55: 'Năm lăm năm lăm, đôi số thật xinh',
  66: 'Sáu sáu lộc lộc, đầy ắp niềm vui',
  68: 'Sáu tám lộc phát, tiền vô như nước',
  69: 'Sáu chín lộn ngược, cười vang cả xóm',
  77: 'Bảy bảy thất thất, ai chờ thì kinh',
  79: 'Thần tài lớn bảy chín, gõ cửa đầu năm',
  86: 'Tám sáu phát lộc, làm ăn tấn tới',
  88: 'Tám tám phát phát, giàu sang phú quý',
  90: 'Chín mươi bà lão, hết số luôn rồi',
};

/// Câu rao số kiểu lô tô truyền thống có nhấn nhá.
String buildCallPhrase(int n, {bool fancy = true}) {
  final words = numberToVietnamese(n);
  if (!fancy) return 'Con số... $words! $words!';
  final intro = _intros[_rnd.nextInt(_intros.length)];
  final rhyme = _rhymes[n];
  if (rhyme != null) {
    return '$intro $rhyme... Là con số, $words! Số $words nha bà con!';
  }
  return '$intro Kìa con số gì ra... Là con số, $words! Số $words!';
}

/// Hiển thị thời gian dạng "5 phút trước".
String timeAgo(DateTime? time, {String prefix = ''}) {
  if (time == null) return '';
  final diff = DateTime.now().difference(time);
  String s;
  if (diff.inSeconds < 60) {
    s = 'vừa xong';
    return prefix.isEmpty ? s : '$prefix $s';
  } else if (diff.inMinutes < 60) {
    s = '${diff.inMinutes} phút trước';
  } else if (diff.inHours < 24) {
    s = '${diff.inHours} giờ trước';
  } else if (diff.inDays < 7) {
    s = '${diff.inDays} ngày trước';
  } else if (diff.inDays < 30) {
    s = '${diff.inDays ~/ 7} tuần trước';
  } else if (diff.inDays < 365) {
    s = '${diff.inDays ~/ 30} tháng trước';
  } else {
    s = '${diff.inDays ~/ 365} năm trước';
  }
  return prefix.isEmpty ? s : '$prefix $s';
}

String shortTime(DateTime? t) {
  if (t == null) return '';
  final now = DateTime.now();
  if (now.year == t.year && now.month == t.month && now.day == t.day) {
    return DateFormat('HH:mm').format(t);
  }
  if (now.difference(t).inDays < 7) {
    const wd = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
    return wd[t.weekday - 1];
  }
  return DateFormat('dd/MM').format(t);
}

String chatIdOf(String a, String b) => a.compareTo(b) < 0 ? '${a}_$b' : '${b}_$a';

String randomCode(int length, {bool digitsOnly = true}) {
  const digits = '0123456789';
  const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  final src = digitsOnly ? digits : chars;
  return List.generate(length, (_) => src[_rnd.nextInt(src.length)]).join();
}
