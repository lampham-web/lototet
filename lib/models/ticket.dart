import 'dart:math';

import 'package:flutter/material.dart';

/// Tờ lô tô 9 hàng x 9 cột. Mỗi hàng có 5 số, mỗi cột 5 số.
/// Cột 0: 1-9, cột 1: 10-19, ..., cột 8: 80-90. 0 = ô trống.
class LotoTicket {
  static const rows = 9;
  static const cols = 9;
  final List<int> cells; // length 81

  LotoTicket(this.cells) : assert(cells.length == 81);

  int at(int r, int c) => cells[r * cols + c];

  List<int> rowNumbers(int r) =>
      [for (var c = 0; c < cols; c++) at(r, c)].where((e) => e > 0).toList();

  /// Hàng có đủ 5 số đã được gọi (trả về index hàng, -1 nếu chưa có).
  int completedRow(Set<int> called) {
    for (var r = 0; r < rows; r++) {
      if (rowNumbers(r).every(called.contains)) return r;
    }
    return -1;
  }

  /// Số lượng số còn thiếu ít nhất của 1 hàng (chờ kinh).
  int minRemaining(Set<int> called) {
    var best = 5;
    for (var r = 0; r < rows; r++) {
      final rem = rowNumbers(r).where((n) => !called.contains(n)).length;
      if (rem < best) best = rem;
    }
    return best;
  }

  static String _rowSignature(List<int> nums) {
    final sorted = [...nums]..sort();
    return sorted.join('-');
  }

  /// Sinh tờ vé mới đảm bảo KHÔNG trùng tờ và KHÔNG trùng bất kỳ hàng 5 số nào
  /// với danh sách các tờ vé hiện có của những người chơi khác trong phòng.
  static LotoTicket generateUnique(List<List<int>> existingTickets, [Random? random]) {
    final rnd = random ?? Random();
    final usedRows = <String>{};
    for (final cells in existingTickets) {
      if (cells.length != 81) continue;
      final t = LotoTicket(cells);
      for (var r = 0; r < rows; r++) {
        usedRows.add(_rowSignature(t.rowNumbers(r)));
      }
    }
    LotoTicket best = generate(rnd);
    for (var attempt = 0; attempt < 50; attempt++) {
      final candidate = generate(rnd);
      var clash = false;
      for (var r = 0; r < rows; r++) {
        if (usedRows.contains(_rowSignature(candidate.rowNumbers(r)))) {
          clash = true;
          break;
        }
      }
      if (!clash) return candidate;
      best = candidate;
    }
    return best;
  }

  static LotoTicket generate([Random? random]) {
    final rnd = random ?? Random();
    // Ma trận nhị phân vòng: hàng r có cột (r+k)%9, k=0..4 -> mỗi hàng/cột đúng 5 ô.
    final rowPerm = List.generate(rows, (i) => i)..shuffle(rnd);
    final colPerm = List.generate(cols, (i) => i)..shuffle(rnd);
    final mask = List.generate(rows, (_) => List.filled(cols, false));
    for (var r = 0; r < rows; r++) {
      for (var k = 0; k < 5; k++) {
        mask[rowPerm[r]][colPerm[(r + k) % cols]] = true;
      }
    }
    final cells = List.filled(81, 0);
    for (var c = 0; c < cols; c++) {
      final start = c == 0 ? 1 : c * 10;
      final end = c == 8 ? 90 : c * 10 + 9;
      final pool = [for (var n = start; n <= end; n++) n]..shuffle(rnd);
      final picked = pool.take(5).toList()..sort();
      var idx = 0;
      for (var r = 0; r < rows; r++) {
        if (mask[r][c]) cells[r * cols + c] = picked[idx++];
      }
    }
    return LotoTicket(cells);
  }
}

/// Mẫu giấy lô tô.
class TicketTemplate {
  final String id;
  final String name;
  final List<Color> background; // gradient khung
  final Color cellColor;
  final Color emptyCellColor;
  final Color numberColor;
  final Color markColor;
  final Color borderColor;
  final String emoji;
  final int price; // 0 = miễn phí

  const TicketTemplate({
    required this.id,
    required this.name,
    required this.background,
    required this.cellColor,
    required this.emptyCellColor,
    required this.numberColor,
    required this.markColor,
    required this.borderColor,
    required this.emoji,
    this.price = 0,
  });

  static const List<TicketTemplate> all = [
    TicketTemplate(
      id: 'classic_red',
      name: 'Đỏ Truyền Thống',
      background: [Color(0xFFD7263D), Color(0xFF9E0F25)],
      cellColor: Color(0xFFFFF4E0),
      emptyCellColor: Color(0xFFE85A6B),
      numberColor: Color(0xFF9E0F25),
      markColor: Color(0xFF1B5E20),
      borderColor: Color(0xFFFFD45C),
      emoji: '🧧',
    ),
    TicketTemplate(
      id: 'ocean',
      name: 'Xanh Biển',
      background: [Color(0xFF00B4DB), Color(0xFF0083B0)],
      cellColor: Color(0xFFF0FBFF),
      emptyCellColor: Color(0xFF4FC3F7),
      numberColor: Color(0xFF01579B),
      markColor: Color(0xFFE53935),
      borderColor: Colors.white,
      emoji: '🌊',
    ),
    TicketTemplate(
      id: 'gold',
      name: 'Vàng Hoàng Kim',
      background: [Color(0xFFFFD45C), Color(0xFFF7971E)],
      cellColor: Color(0xFFFFFDF2),
      emptyCellColor: Color(0xFFFFC94D),
      numberColor: Color(0xFF8D4B00),
      markColor: Color(0xFFD50000),
      borderColor: Color(0xFF8D4B00),
      emoji: '👑',
    ),
    TicketTemplate(
      id: 'sakura',
      name: 'Hồng Đào Tết',
      background: [Color(0xFFFF9A9E), Color(0xFFF06292)],
      cellColor: Color(0xFFFFF0F5),
      emptyCellColor: Color(0xFFF8A5C2),
      numberColor: Color(0xFFAD1457),
      markColor: Color(0xFF6A1B9A),
      borderColor: Colors.white,
      emoji: '🌸',
    ),
    TicketTemplate(
      id: 'jade',
      name: 'Ngọc Bích',
      background: [Color(0xFF11998E), Color(0xFF38EF7D)],
      cellColor: Color(0xFFF1FFF7),
      emptyCellColor: Color(0xFF52D69A),
      numberColor: Color(0xFF00695C),
      markColor: Color(0xFFE65100),
      borderColor: Colors.white,
      emoji: '🍀',
    ),
    TicketTemplate(
      id: 'galaxy',
      name: 'Dải Ngân Hà',
      background: [Color(0xFF8E2DE2), Color(0xFF4A00E0)],
      cellColor: Color(0xFFF5EEFF),
      emptyCellColor: Color(0xFF9C6BFF),
      numberColor: Color(0xFF4A00E0),
      markColor: Color(0xFFFF4081),
      borderColor: Color(0xFFE1BEE7),
      emoji: '🌌',
      price: 10000,
    ),
    TicketTemplate(
      id: 'night',
      name: 'Đêm Huyền Bí',
      background: [Color(0xFF232526), Color(0xFF414345)],
      cellColor: Color(0xFF2E2E38),
      emptyCellColor: Color(0xFF1A1A20),
      numberColor: Color(0xFFFFD45C),
      markColor: Color(0xFF00E5FF),
      borderColor: Color(0xFFFFD45C),
      emoji: '🌙',
      price: 15000,
    ),
    TicketTemplate(
      id: 'sunset',
      name: 'Hoàng Hôn',
      background: [Color(0xFFFF512F), Color(0xFFDD2476)],
      cellColor: Color(0xFFFFF3EC),
      emptyCellColor: Color(0xFFFF7A59),
      numberColor: Color(0xFFBF360C),
      markColor: Color(0xFF283593),
      borderColor: Color(0xFFFFE0B2),
      emoji: '🌅',
      price: 20000,
    ),
    TicketTemplate(
      id: 'dragon',
      name: 'Rồng Vàng',
      background: [Color(0xFF8B0000), Color(0xFFFFB300)],
      cellColor: Color(0xFFFFF8E1),
      emptyCellColor: Color(0xFFB71C1C),
      numberColor: Color(0xFFB71C1C),
      markColor: Color(0xFF004D40),
      borderColor: Color(0xFFFFD700),
      emoji: '🐉',
      price: 50000,
    ),
    TicketTemplate(
      id: 'apricot',
      name: 'Hoa Mai Vàng',
      background: [Color(0xFFF59E0B), Color(0xFFD97706)],
      cellColor: Color(0xFFFFFBEB),
      emptyCellColor: Color(0xFFFBBF24),
      numberColor: Color(0xFF92400E),
      markColor: Color(0xFFDC2626),
      borderColor: Colors.white,
      emoji: '🌼',
    ),
    TicketTemplate(
      id: 'bamboo',
      name: 'Tre Xanh Quê Hương',
      background: [Color(0xFF15803D), Color(0xFF22C55E)],
      cellColor: Color(0xFFF0FDF4),
      emptyCellColor: Color(0xFF4ADE80),
      numberColor: Color(0xFF14532D),
      markColor: Color(0xFFEA580C),
      borderColor: Color(0xFFDCFCE7),
      emoji: '🎋',
    ),
    TicketTemplate(
      id: 'coral',
      name: 'Cam San Hô',
      background: [Color(0xFFFB7185), Color(0xFFF97316)],
      cellColor: Color(0xFFFFF7ED),
      emptyCellColor: Color(0xFFFDBA74),
      numberColor: Color(0xFF9A3412),
      markColor: Color(0xFF0F766E),
      borderColor: Colors.white,
      emoji: '🍊',
    ),
    TicketTemplate(
      id: 'sky',
      name: 'Xanh Thiên Thanh',
      background: [Color(0xFF38BDF8), Color(0xFF2563EB)],
      cellColor: Color(0xFFF0F9FF),
      emptyCellColor: Color(0xFF7DD3FC),
      numberColor: Color(0xFF1E3A8A),
      markColor: Color(0xFFE11D48),
      borderColor: Colors.white,
      emoji: '🦋',
    ),
    TicketTemplate(
      id: 'strawberry',
      name: 'Dâu Tây Ngọt Ngào',
      background: [Color(0xFFE11D48), Color(0xFFF43F5E)],
      cellColor: Color(0xFFFFF1F2),
      emptyCellColor: Color(0xFFFDA4AF),
      numberColor: Color(0xFF9F1239),
      markColor: Color(0xFF15803D),
      borderColor: Color(0xFFFFE4E6),
      emoji: '🍓',
      price: 5000,
    ),
    TicketTemplate(
      id: 'diamond',
      name: 'Kim Cương Băng Giá',
      background: [Color(0xFF0E7490), Color(0xFF67E8F9)],
      cellColor: Color(0xFFECFEFF),
      emptyCellColor: Color(0xFF22D3EE),
      numberColor: Color(0xFF164E63),
      markColor: Color(0xFF7C3AED),
      borderColor: Colors.white,
      emoji: '💎',
      price: 12000,
    ),
    TicketTemplate(
      id: 'peacock',
      name: 'Khổng Tước Hoàng Gia',
      background: [Color(0xFF0F766E), Color(0xFF4F46E5)],
      cellColor: Color(0xFFF0FDFA),
      emptyCellColor: Color(0xFF2DD4BF),
      numberColor: Color(0xFF134E4A),
      markColor: Color(0xFFD97706),
      borderColor: Color(0xFFFDE68A),
      emoji: '🦚',
      price: 18000,
    ),
    TicketTemplate(
      id: 'lantern',
      name: 'Đèn Lồng Hội An',
      background: [Color(0xFF991B1B), Color(0xFFEA580C)],
      cellColor: Color(0xFFFFFBEB),
      emptyCellColor: Color(0xFFDC2626),
      numberColor: Color(0xFF7F1D1D),
      markColor: Color(0xFF0284C7),
      borderColor: Color(0xFFFCD34D),
      emoji: '🏮',
      price: 25000,
    ),
    TicketTemplate(
      id: 'phoenix',
      name: 'Phượng Hoàng Lửa',
      background: [Color(0xFF7C2D12), Color(0xFFDC2626)],
      cellColor: Color(0xFFFFF7ED),
      emptyCellColor: Color(0xFFEA580C),
      numberColor: Color(0xFF9A3412),
      markColor: Color(0xFF4F46E5),
      borderColor: Color(0xFFFBBF24),
      emoji: '🔥',
      price: 40000,
    ),
  ];

  static TicketTemplate byId(String? id) =>
      all.firstWhere((t) => t.id == id, orElse: () => all.first);
}
