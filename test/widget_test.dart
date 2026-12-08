import 'package:flutter_test/flutter_test.dart';
import 'package:lototet/models/ticket.dart';

void main() {
  test('LotoTicket sinh đủ 9 hàng, mỗi hàng 5 số hợp lệ (1..90)', () {
    final t = LotoTicket.generate();
    expect(t.cells.length, 81);
    for (var r = 0; r < LotoTicket.rows; r++) {
      final nums = t.rowNumbers(r);
      expect(nums.length, 5);
      for (final n in nums) {
        expect(n, inInclusiveRange(1, 90));
      }
    }
    expect(t.completedRow(t.rowNumbers(0).toSet()), 0);
  });
}
