import 'package:flutter/material.dart';

import '../models/ticket.dart';

/// Hiển thị tờ lô tô theo mẫu.
class TicketView extends StatelessWidget {
  final LotoTicket ticket;
  final TicketTemplate template;
  final Set<int> marked;
  final Set<int> called;
  final ValueChanged<int>? onTapNumber;
  final int highlightRow;
  final bool showHints; // gợi ý số đã gọi nhưng chưa đánh dấu
  final String? title;

  const TicketView({
    super.key,
    required this.ticket,
    required this.template,
    this.marked = const {},
    this.called = const {},
    this.onTapNumber,
    this.highlightRow = -1,
    this.showHints = false,
    this.title,
  });

  @override
  Widget build(BuildContext context) {
    final t = template;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
            colors: t.background, begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: t.borderColor, width: 2),
        boxShadow: [
          BoxShadow(
              color: t.background.first.withValues(alpha: 0.45),
              blurRadius: 18,
              offset: const Offset(0, 8)),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              children: [
                Text(t.emoji, style: const TextStyle(fontSize: 16)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    title ?? 'LÔ TÔ • ${t.name.toUpperCase()}',
                    style: TextStyle(
                      color: t.borderColor,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                      fontSize: 12,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(t.emoji, style: const TextStyle(fontSize: 16)),
              ],
            ),
          ),
          for (var r = 0; r < LotoTicket.rows; r++) ...[
            if (r > 0 && r % 3 == 0) const SizedBox(height: 5),
            _row(r),
          ],
        ],
      ),
    );
  }

  Widget _row(int r) {
    final highlighted = r == highlightRow;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 1),
      decoration: highlighted
          ? BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              boxShadow: [BoxShadow(color: Colors.yellowAccent.withValues(alpha: 0.9), blurRadius: 10)],
            )
          : null,
      child: Row(
        children: [
          for (var c = 0; c < LotoTicket.cols; c++)
            Expanded(
              child: AspectRatio(
                aspectRatio: 1,
                child: _cell(ticket.at(r, c), highlighted),
              ),
            ),
        ],
      ),
    );
  }

  Widget _cell(int n, bool highlighted) {
    final t = template;
    if (n == 0) {
      return Container(
        margin: const EdgeInsets.all(1),
        decoration: BoxDecoration(
          color: t.emptyCellColor,
          borderRadius: BorderRadius.circular(4),
        ),
      );
    }
    final isMarked = marked.contains(n);
    final isHint = showHints && !isMarked && called.contains(n);
    return GestureDetector(
      onTap: onTapNumber == null ? null : () => onTapNumber!(n),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.all(1),
        decoration: BoxDecoration(
          color: highlighted ? Colors.yellow.shade100 : t.cellColor,
          borderRadius: BorderRadius.circular(4),
          border: isHint ? Border.all(color: t.markColor, width: 2) : null,
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            FittedBox(
              child: Padding(
                padding: const EdgeInsets.all(3),
                child: Text(
                  '$n',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: t.numberColor,
                    fontSize: 18,
                  ),
                ),
              ),
            ),
            if (isMarked)
              LayoutBuilder(
                builder: (_, c) => Container(
                  width: c.maxWidth * 0.84,
                  height: c.maxWidth * 0.84,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: t.markColor.withValues(alpha: 0.55),
                    border: Border.all(color: t.markColor, width: 2),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Quả bóng số đang được gọi.
class NumberBall extends StatelessWidget {
  final int? number;
  final double size;
  final List<Color> colors;
  const NumberBall({super.key, this.number, this.size = 90, this.colors = const [Color(0xFFFFE27A), Color(0xFFFF8A3D)]});

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 450),
      transitionBuilder: (child, anim) => ScaleTransition(
        scale: CurvedAnimation(parent: anim, curve: Curves.elasticOut),
        child: RotationTransition(turns: Tween(begin: 0.6, end: 1.0).animate(anim), child: child),
      ),
      child: Container(
        key: ValueKey(number),
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: colors, center: const Alignment(-0.3, -0.4)),
          boxShadow: [BoxShadow(color: colors.last.withValues(alpha: 0.6), blurRadius: 24)],
        ),
        alignment: Alignment.center,
        child: Container(
          width: size * 0.64,
          height: size * 0.64,
          decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
          alignment: Alignment.center,
          child: Text(
            number?.toString() ?? '?',
            style: TextStyle(
              fontSize: size * 0.34,
              fontWeight: FontWeight.w900,
              color: const Color(0xFF9E0F25),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bảng 90 số, tô màu các số đã gọi.
class CalledBoard extends StatelessWidget {
  final Set<int> called;
  final int? current;
  const CalledBoard({super.key, required this.called, this.current});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 10, mainAxisSpacing: 4, crossAxisSpacing: 4),
      itemCount: 90,
      itemBuilder: (_, i) {
        final n = i + 1;
        final isCalled = called.contains(n);
        final isCurrent = n == current;
        return Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: isCurrent
                ? const LinearGradient(colors: [Color(0xFFFFE27A), Color(0xFFFF8A3D)])
                : isCalled
                    ? const LinearGradient(colors: [Color(0xFFFF3D6E), Color(0xFFB0124A)])
                    : null,
            color: isCalled || isCurrent ? null : const Color(0xFFF1F3F9),
          ),
          alignment: Alignment.center,
          child: FittedBox(
            child: Padding(
              padding: const EdgeInsets.all(3),
              child: Text('$n',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: isCalled || isCurrent ? Colors.white : const Color(0xFF9CA3AF),
                  )),
            ),
          ),
        );
      },
    );
  }
}
