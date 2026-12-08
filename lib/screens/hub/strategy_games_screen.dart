import 'dart:math';

import 'package:flutter/material.dart';

// ============================================================================
// 4. XÂY NHÀ CHỌC TRỜI (NEON TOWER BUILDER - STACK BLOCKS)
// ============================================================================
class _TowerBlock {
  final double left; // 0..1
  final double width; // 0..1
  final Color color;
  _TowerBlock(this.left, this.width, this.color);
}

class TowerBuilderGameScreen extends StatefulWidget {
  const TowerBuilderGameScreen({super.key});

  @override
  State<TowerBuilderGameScreen> createState() => _TowerBuilderGameScreenState();
}

class _TowerBuilderGameScreenState extends State<TowerBuilderGameScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  )..addListener(_tick);

  final List<_TowerBlock> _stack = [];
  double _curLeft = 0.25;
  double _curWidth = 0.44;
  double _dir = 1;
  int _combo = 0;
  int _best = 0;
  bool _over = false;
  String _toast = 'Chạm màn hình để thả tầng nhà thật chuẩn!';

  static const _palette = [
    Color(0xFF0EA5E9),
    Color(0xFF6366F1),
    Color(0xFF8B5CF6),
    Color(0xFFEC4899),
    Color(0xFFF43F5E),
    Color(0xFFF59E0B),
    Color(0xFF10B981),
  ];

  @override
  void initState() {
    super.initState();
    _restart();
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  void _restart() {
    setState(() {
      _stack
        ..clear()
        ..add(_TowerBlock(0.28, 0.44, _palette.first));
      _curWidth = 0.44;
      _curLeft = 0.05;
      _dir = 1;
      _combo = 0;
      _over = false;
      _toast = 'Chạm màn hình để thả tầng nhà thật chuẩn!';
    });
    if (!_loop.isAnimating) _loop.repeat();
  }

  void _tick() {
    if (_over) return;
    final speed = (0.0085 + _stack.length * 0.00055).clamp(0.0085, 0.024);
    _curLeft += _dir * speed;
    if (_curLeft + _curWidth >= 0.98) {
      _curLeft = 0.98 - _curWidth;
      _dir = -1;
    } else if (_curLeft <= 0.02) {
      _curLeft = 0.02;
      _dir = 1;
    }
    setState(() {});
  }

  void _drop() {
    if (_over) {
      _restart();
      return;
    }
    final top = _stack.last;
    final overlapLeft = max(top.left, _curLeft);
    final overlapRight = min(top.left + top.width, _curLeft + _curWidth);
    final overlapW = overlapRight - overlapLeft;

    if (overlapW <= 0.02) {
      setState(() {
        _over = true;
        _toast = '💥 Tòa nhà đổ rồi! Thử lại nhé!';
      });
      _loop.stop();
      return;
    }

    final isPerfect = (top.left - _curLeft).abs() < 0.025;
    final newLeft = isPerfect ? top.left : overlapLeft;
    final newWidth = isPerfect ? min(0.46, top.width + 0.01) : overlapW;
    final color = _palette[_stack.length % _palette.length];

    setState(() {
      _stack.add(_TowerBlock(newLeft, newWidth, color));
      _curWidth = newWidth;
      _curLeft = _dir > 0 ? 0.02 : (0.98 - _curWidth);
      if (isPerfect) {
        _combo++;
        _toast = '✨ HOÀN HẢO x$_combo! Căn chỉnh tuyệt đối!';
      } else {
        _combo = 0;
        _toast = '🏗️ Đã xây lên Tầng ${_stack.length - 1}!';
      }
      if (_stack.length - 1 > _best) _best = _stack.length - 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final floors = _stack.length - 1;
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        foregroundColor: Colors.white,
        title: const Text('🏗️ Xây Nhà Chọc Trời', style: TextStyle(fontWeight: FontWeight.w900)),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 14),
              child: Text('🏆 $_best tầng',
                  style: const TextStyle(color: Color(0xFFFBBF24), fontWeight: FontWeight.w900)),
            ),
          ),
        ],
      ),
      body: GestureDetector(
        onTap: _drop,
        behavior: HitTestBehavior.opaque,
        child: Stack(children: [
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF020617), Color(0xFF1E1B4B), Color(0xFF0F172A)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: CustomPaint(
              painter: _TowerPainter(
                stack: _stack,
                curLeft: _curLeft,
                curWidth: _curWidth,
                curColor: _palette[_stack.length % _palette.length],
                over: _over,
              ),
            ),
          ),
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: Column(children: [
              Text(
                '$floors',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 52,
                  fontWeight: FontWeight.w900,
                  height: 1,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _toast,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _combo > 0 ? const Color(0xFFFDE047) : Colors.white70,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ]),
          ),
          if (_over)
            Center(
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0xFFF59E0B), width: 1.5),
                ),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Text('🏙️ TÒA NHÀ HOÀN THÀNH!',
                      style: TextStyle(
                          color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 8),
                  Text('Đạt $floors tầng  •  Kỷ lục: $_best tầng',
                      style: const TextStyle(color: Color(0xFFFDE047), fontSize: 15)),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _restart,
                    icon: const Icon(Icons.replay_rounded),
                    label: const Text('Xây tòa mới'),
                  ),
                ]),
              ),
            ),
        ]),
      ),
    );
  }
}

class _TowerPainter extends CustomPainter {
  final List<_TowerBlock> stack;
  final double curLeft;
  final double curWidth;
  final Color curColor;
  final bool over;
  _TowerPainter({
    required this.stack,
    required this.curLeft,
    required this.curWidth,
    required this.curColor,
    required this.over,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const bh = 30.0;
    final visibleStart = max(0, stack.length - 10);
    final baseY = size.height - 64.0;

    for (var i = visibleStart; i < stack.length; i++) {
      final b = stack[i];
      final idx = i - visibleStart;
      final y = baseY - idx * bh;
      _drawFloor(canvas, b.left * size.width, y, b.width * size.width, bh - 2, b.color);
    }

    if (!over) {
      final curIdx = stack.length - visibleStart;
      final curY = baseY - curIdx * bh;
      _drawFloor(canvas, curLeft * size.width, curY, curWidth * size.width, bh - 2, curColor);
    }
  }

  void _drawFloor(Canvas canvas, double x, double y, double w, double h, Color c) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), const Radius.circular(6)),
      Paint()..color = c,
    );
    // Cửa sổ kính sáng trên mỗi tầng
    final winPaint = Paint()..color = Colors.white.withValues(alpha: 0.32);
    for (var wx = x + 8; wx < x + w - 12; wx += 18) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(wx, y + 7, 10, h - 14), const Radius.circular(2)),
        winPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TowerPainter old) => true;
}

// ============================================================================
// 5. BẮN PHI THUYỀN VŨ TRỤ (GALAXY SPACE SHOOTER - 60FPS)
// ============================================================================
class _Alien {
  double x, y;
  int hp;
  _Alien(this.x, this.y, this.hp);
}

class _Laser {
  double x, y;
  _Laser(this.x, this.y);
}

class SpaceShooterGameScreen extends StatefulWidget {
  const SpaceShooterGameScreen({super.key});

  @override
  State<SpaceShooterGameScreen> createState() => _SpaceShooterGameScreenState();
}

class _SpaceShooterGameScreenState extends State<SpaceShooterGameScreen>
    with SingleTickerProviderStateMixin {
  final _rnd = Random();
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  )..addListener(_tick);

  double _shipX = 0.5;
  int _score = 0;
  int _best = 0;
  int _lives = 3;
  int _cd = 0;
  int _spawnCd = 20;
  bool _over = false;
  final List<_Alien> _aliens = [];
  final List<_Laser> _lasers = [];

  @override
  void initState() {
    super.initState();
    _loop.repeat();
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  void _restart() {
    setState(() {
      _shipX = 0.5;
      _score = 0;
      _lives = 3;
      _over = false;
      _aliens.clear();
      _lasers.clear();
    });
    if (!_loop.isAnimating) _loop.repeat();
  }

  void _tick() {
    if (_over) return;
    _cd--;
    if (_cd <= 0) {
      _cd = 10;
      _lasers.add(_Laser(_shipX - 0.025, 0.80));
      _lasers.add(_Laser(_shipX + 0.025, 0.80));
    }

    _spawnCd--;
    if (_spawnCd <= 0) {
      _spawnCd = max(14, 34 - (_score ~/ 250));
      _aliens.add(_Alien(0.1 + _rnd.nextDouble() * 0.8, -0.05, 1 + (_score ~/ 500)));
    }

    for (var i = _lasers.length - 1; i >= 0; i--) {
      final l = _lasers[i];
      l.y -= 0.028;
      if (l.y < -0.05) {
        _lasers.removeAt(i);
        continue;
      }
      for (var j = _aliens.length - 1; j >= 0; j--) {
        final a = _aliens[j];
        if ((l.x - a.x).abs() < 0.06 && (l.y - a.y).abs() < 0.05) {
          a.hp--;
          _lasers.removeAt(i);
          if (a.hp <= 0) {
            _aliens.removeAt(j);
            _score += 20;
            if (_score > _best) _best = _score;
          }
          break;
        }
      }
    }

    final aSpeed = 0.004 + (_score / 120000);
    for (var i = _aliens.length - 1; i >= 0; i--) {
      final a = _aliens[i];
      a.y += aSpeed;
      if (a.y > 0.92 || ((a.x - _shipX).abs() < 0.07 && (a.y - 0.84).abs() < 0.06)) {
        _aliens.removeAt(i);
        _lives--;
        if (_lives <= 0) {
          _over = true;
          _loop.stop();
        }
      }
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF030712),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        foregroundColor: Colors.white,
        title: const Text('🚀 Bắn Phi Thuyền', style: TextStyle(fontWeight: FontWeight.w900)),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 14),
              child: Text('${'❤️' * _lives}  •  $_score',
                  style: const TextStyle(color: Color(0xFF38BDF8), fontWeight: FontWeight.w900)),
            ),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, c) => GestureDetector(
          onPanUpdate: (d) {
            if (_over) return;
            setState(() => _shipX = (_shipX + d.delta.dx / c.maxWidth).clamp(0.08, 0.92));
          },
          onTapDown: (d) {
            if (_over) return;
            setState(() => _shipX = (d.localPosition.dx / c.maxWidth).clamp(0.08, 0.92));
          },
          child: Stack(children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _SpacePainter(shipX: _shipX, aliens: _aliens, lasers: _lasers),
              ),
            ),
            if (_over)
              Center(
                child: Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A).withValues(alpha: 0.94),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: const Color(0xFF38BDF8)),
                  ),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Text('💥 PHI THUYỀN HỎNG!',
                        style: TextStyle(
                            color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 8),
                    Text('Điểm: $_score  •  Kỷ lục: $_best',
                        style: const TextStyle(color: Color(0xFF38BDF8), fontSize: 15)),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _restart,
                      icon: const Icon(Icons.replay_rounded),
                      label: const Text('Chiến đấu lại'),
                    ),
                  ]),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

class _SpacePainter extends CustomPainter {
  final double shipX;
  final List<_Alien> aliens;
  final List<_Laser> lasers;
  _SpacePainter({required this.shipX, required this.aliens, required this.lasers});

  @override
  void paint(Canvas canvas, Size size) {
    final star = Paint()..color = Colors.white38;
    for (var i = 0; i < 40; i++) {
      canvas.drawCircle(
          Offset((i * 97.0) % size.width, (i * 131.0) % size.height), (i % 2) + 1.0, star);
    }
    for (final l in lasers) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(l.x * size.width, l.y * size.height), width: 4, height: 14),
            const Radius.circular(2)),
        Paint()..color = const Color(0xFF38BDF8),
      );
    }
    for (final a in aliens) {
      final pos = Offset(a.x * size.width, a.y * size.height);
      canvas.drawCircle(pos, 16, Paint()..color = const Color(0xFFF43F5E));
      canvas.drawCircle(pos.translate(-5, -3), 3, Paint()..color = Colors.white);
      canvas.drawCircle(pos.translate(5, -3), 3, Paint()..color = Colors.white);
    }
    // Phi thuyền người chơi
    final sx = shipX * size.width;
    final sy = size.height * 0.84;
    final path = Path()
      ..moveTo(sx, sy - 24)
      ..lineTo(sx - 20, sy + 18)
      ..lineTo(sx, sy + 8)
      ..lineTo(sx + 20, sy + 18)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xFF14B8A6));
  }

  @override
  bool shouldRepaint(covariant _SpacePainter old) => true;
}

// ============================================================================
// 6. 2048 NEON (TRÍ TUỆ HIỆN ĐẠI - VUỐT HOẶC BẤM MŨI TÊN)
// ============================================================================
class Game2048Screen extends StatefulWidget {
  const Game2048Screen({super.key});

  @override
  State<Game2048Screen> createState() => _Game2048ScreenState();
}

class _Game2048ScreenState extends State<Game2048Screen> {
  final _rnd = Random();
  List<List<int>> _grid = List.generate(4, (_) => List.filled(4, 0));
  int _score = 0;
  int _best = 0;

  @override
  void initState() {
    super.initState();
    _restart();
  }

  void _restart() {
    _grid = List.generate(4, (_) => List.filled(4, 0));
    _score = 0;
    _addTile();
    _addTile();
    setState(() {});
  }

  void _addTile() {
    final empty = <(int, int)>[];
    for (var r = 0; r < 4; r++) {
      for (var c = 0; c < 4; c++) {
        if (_grid[r][c] == 0) empty.add((r, c));
      }
    }
    if (empty.isEmpty) return;
    final pos = empty[_rnd.nextInt(empty.length)];
    _grid[pos.$1][pos.$2] = _rnd.nextDouble() < 0.85 ? 2 : 4;
  }

  List<int> _slideRow(List<int> row) {
    final nonZero = row.where((v) => v != 0).toList();
    final res = <int>[];
    for (var i = 0; i < nonZero.length; i++) {
      if (i + 1 < nonZero.length && nonZero[i] == nonZero[i + 1]) {
        final merged = nonZero[i] * 2;
        _score += merged;
        if (_score > _best) _best = _score;
        res.add(merged);
        i++;
      } else {
        res.add(nonZero[i]);
      }
    }
    while (res.length < 4) {
      res.add(0);
    }
    return res;
  }

  void _move(int dir) {
    // 0: Left, 1: Right, 2: Up, 3: Down
    final before = _grid.map((r) => List<int>.from(r)).toList();
    if (dir == 0) {
      for (var r = 0; r < 4; r++) {
        _grid[r] = _slideRow(_grid[r]);
      }
    } else if (dir == 1) {
      for (var r = 0; r < 4; r++) {
        _grid[r] = _slideRow(_grid[r].reversed.toList()).reversed.toList();
      }
    } else if (dir == 2) {
      for (var c = 0; c < 4; c++) {
        final col = _slideRow([_grid[0][c], _grid[1][c], _grid[2][c], _grid[3][c]]);
        for (var r = 0; r < 4; r++) {
          _grid[r][c] = col[r];
        }
      }
    } else {
      for (var c = 0; c < 4; c++) {
        final col =
            _slideRow([_grid[3][c], _grid[2][c], _grid[1][c], _grid[0][c]]).reversed.toList();
        for (var r = 0; r < 4; r++) {
          _grid[r][c] = col[r];
        }
      }
    }
    var changed = false;
    for (var r = 0; r < 4; r++) {
      for (var c = 0; c < 4; c++) {
        if (before[r][c] != _grid[r][c]) changed = true;
      }
    }
    if (changed) _addTile();
    setState(() {});
  }

  Color _tileColor(int v) {
    switch (v) {
      case 0:
        return Colors.white.withValues(alpha: 0.06);
      case 2:
        return const Color(0xFF1E3A5F);
      case 4:
        return const Color(0xFF0F766E);
      case 8:
        return const Color(0xFF0284C7);
      case 16:
        return const Color(0xFF6366F1);
      case 32:
        return const Color(0xFF9333EA);
      case 64:
        return const Color(0xFFDB2777);
      case 128:
        return const Color(0xFFEA580C);
      case 256:
        return const Color(0xFFD97706);
      default:
        return const Color(0xFFF59E0B);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        foregroundColor: Colors.white,
        title: const Text('🧩 2048 Neon', style: TextStyle(fontWeight: FontWeight.w900)),
        actions: [
          IconButton(onPressed: _restart, icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Row(children: [
                  Expanded(child: _scoreCard('ĐIỂM', '$_score', const Color(0xFF38BDF8))),
                  const SizedBox(width: 12),
                  Expanded(child: _scoreCard('KỶ LỤC', '$_best', const Color(0xFFFBBF24))),
                ]),
                const SizedBox(height: 16),
                GestureDetector(
                  onHorizontalDragEnd: (d) {
                    final v = d.primaryVelocity ?? 0;
                    if (v < -80) _move(0);
                    if (v > 80) _move(1);
                  },
                  onVerticalDragEnd: (d) {
                    final v = d.primaryVelocity ?? 0;
                    if (v < -80) _move(2);
                    if (v > 80) _move(3);
                  },
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E293B),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: GridView.builder(
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                        ),
                        itemCount: 16,
                        itemBuilder: (_, i) {
                          final v = _grid[i ~/ 4][i % 4];
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 120),
                            decoration: BoxDecoration(
                              color: _tileColor(v),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            alignment: Alignment.center,
                            child: v == 0
                                ? null
                                : Text(
                                    '$v',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: v >= 1024 ? 20 : 26,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  _dirBtn(Icons.arrow_back_rounded, () => _move(0)),
                  const SizedBox(width: 8),
                  Column(children: [
                    _dirBtn(Icons.arrow_upward_rounded, () => _move(2)),
                    const SizedBox(height: 8),
                    _dirBtn(Icons.arrow_downward_rounded, () => _move(3)),
                  ]),
                  const SizedBox(width: 8),
                  _dirBtn(Icons.arrow_forward_rounded, () => _move(1)),
                ]),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _scoreCard(String k, String v, Color c) => Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: c.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: c.withValues(alpha: 0.45)),
        ),
        child: Column(children: [
          Text(k, style: const TextStyle(color: Colors.white60, fontSize: 11)),
          Text(v, style: TextStyle(color: c, fontSize: 22, fontWeight: FontWeight.w900)),
        ]),
      );

  Widget _dirBtn(IconData icon, VoidCallback onTap) => FilledButton.tonal(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          backgroundColor: Colors.white12,
          foregroundColor: Colors.white,
          minimumSize: const Size(52, 44),
          padding: EdgeInsets.zero,
        ),
        child: Icon(icon),
      );
}
