import 'dart:math';

import 'package:flutter/material.dart';

// ============================================================================
// 1. ĐUA XE SIÊU TỐC (NEON HIGHWAY RACER - 60FPS)
// ============================================================================
class _RoadObstacle {
  int lane;
  double y; // 0.0 (trên) -> 1.2 (dưới)
  final bool isCoin;
  final Color color;
  _RoadObstacle(this.lane, this.y, {this.isCoin = false, required this.color});
}

class RacingGameScreen extends StatefulWidget {
  const RacingGameScreen({super.key});

  @override
  State<RacingGameScreen> createState() => _RacingGameScreenState();
}

class _RacingGameScreenState extends State<RacingGameScreen>
    with SingleTickerProviderStateMixin {
  final _rnd = Random();
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  )..addListener(_tick);

  int _lane = 1; // 0, 1, 2
  double _carX = 1.0;
  double _roadOffset = 0;
  double _speed = 0.011;
  bool _nitro = false;
  double _nitroEnergy = 1.0;
  int _score = 0;
  int _best = 0;
  int _coins = 0;
  bool _over = false;
  int _spawnCd = 0;
  final List<_RoadObstacle> _items = [];

  static const _carColors = [
    Color(0xFFEF4444),
    Color(0xFF3B82F6),
    Color(0xFFA855F7),
    Color(0xFFF59E0B),
    Color(0xFFEC4899),
  ];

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
      _lane = 1;
      _carX = 1.0;
      _speed = 0.011;
      _nitro = false;
      _nitroEnergy = 1.0;
      _score = 0;
      _coins = 0;
      _over = false;
      _spawnCd = 0;
      _items.clear();
    });
    if (!_loop.isAnimating) _loop.repeat();
  }

  void _tick() {
    if (_over) return;
    final curSpeed = _nitro && _nitroEnergy > 0 ? _speed * 1.85 : _speed;
    if (_nitro) {
      _nitroEnergy = (_nitroEnergy - 0.008).clamp(0.0, 1.0);
      if (_nitroEnergy <= 0) _nitro = false;
    } else {
      _nitroEnergy = (_nitroEnergy + 0.0025).clamp(0.0, 1.0);
    }

    _carX += (_lane - _carX) * 0.24;
    _roadOffset = (_roadOffset + curSpeed * 2.6) % 1.0;
    _score += _nitro ? 3 : 1;
    if (_score > _best) _best = _score;
    _speed = (0.011 + (_score / 60000)).clamp(0.011, 0.028);

    _spawnCd--;
    if (_spawnCd <= 0) {
      _spawnCd = (26 - (_speed * 500).round()).clamp(14, 28);
      final lane = _rnd.nextInt(3);
      if (_rnd.nextDouble() < 0.34) {
        _items.add(_RoadObstacle(lane, -0.1, isCoin: true, color: const Color(0xFFFBBF24)));
      } else {
        _items.add(
            _RoadObstacle(lane, -0.14, color: _carColors[_rnd.nextInt(_carColors.length)]));
      }
    }

    for (var i = _items.length - 1; i >= 0; i--) {
      final it = _items[i];
      it.y += curSpeed * (it.isCoin ? 1.0 : 0.95);
      if (it.y > 1.15) {
        _items.removeAt(i);
        continue;
      }
      // Kiểm tra va chạm vùng xe người chơi (y ~ 0.78)
      if ((it.y - 0.78).abs() < 0.085 && (it.lane - _carX).abs() < 0.42) {
        if (it.isCoin) {
          _coins++;
          _score += 50;
          _nitroEnergy = (_nitroEnergy + 0.15).clamp(0.0, 1.0);
          _items.removeAt(i);
        } else if (!_nitro) {
          _over = true;
          _loop.stop();
        } else {
          // Nitro húc bay xe đối thủ!
          _score += 80;
          _items.removeAt(i);
        }
      }
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final kmh = (120 + (_speed * 8000).round() + (_nitro ? 110 : 0));
    return Scaffold(
      backgroundColor: const Color(0xFF090D16),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        foregroundColor: Colors.white,
        title: const Text('🏎️ Đua Xe Siêu Tốc', style: TextStyle(fontWeight: FontWeight.w900)),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 14),
              child: Text('🏆 $_best',
                  style: const TextStyle(color: Color(0xFFFBBF24), fontWeight: FontWeight.w900)),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(children: [
          // Thanh chỉ số HUD
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            color: const Color(0xFF0F172A),
            child: Row(children: [
              _hudChip('Điểm', '$_score', const Color(0xFF38BDF8)),
              const SizedBox(width: 8),
              _hudChip('Tốc độ', '$kmh km/h', const Color(0xFFF472B6)),
              const SizedBox(width: 8),
              _hudChip('Xu', '$_coins', const Color(0xFFFBBF24)),
              const Spacer(),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                const Text('NITRO',
                    style: TextStyle(
                        color: Color(0xFFFB923C), fontSize: 9.5, fontWeight: FontWeight.w900)),
                const SizedBox(height: 3),
                SizedBox(
                  width: 72,
                  height: 7,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: _nitroEnergy,
                      backgroundColor: Colors.white12,
                      color: _nitro ? const Color(0xFFEF4444) : const Color(0xFFFB923C),
                    ),
                  ),
                ),
              ]),
            ]),
          ),
          // Sân đua 60fps
          Expanded(
            child: GestureDetector(
              onHorizontalDragEnd: (d) {
                final v = d.primaryVelocity ?? 0;
                if (v < -80 && _lane > 0) setState(() => _lane--);
                if (v > 80 && _lane < 2) setState(() => _lane++);
              },
              child: Stack(children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _RacingPainter(
                      roadOffset: _roadOffset,
                      carX: _carX,
                      nitro: _nitro,
                      items: _items,
                    ),
                  ),
                ),
                if (_over)
                  Center(
                    child: Container(
                      margin: const EdgeInsets.all(24),
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A).withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: const Color(0xFF38BDF8), width: 1.5),
                      ),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        const Text('💥 VA CHẠM!',
                            style: TextStyle(
                                color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
                        const SizedBox(height: 8),
                        Text('Điểm: $_score  •  Kỷ lục: $_best',
                            style: const TextStyle(color: Color(0xFF38BDF8), fontSize: 15)),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: _restart,
                          icon: const Icon(Icons.replay_rounded),
                          label: const Text('Đua lại ngay'),
                        ),
                      ]),
                    ),
                  ),
              ]),
            ),
          ),
          // Cụm nút lái xe siêu nhạy cho điện thoại & PC
          Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            color: const Color(0xFF0F172A),
            child: Row(children: [
              Expanded(
                child: FilledButton.tonal(
                  onPressed: _over ? null : () => setState(() => _lane = max(0, _lane - 1)),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white12,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Icon(Icons.chevron_left_rounded, size: 30),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: (_over || _nitroEnergy < 0.25)
                      ? null
                      : () => setState(() => _nitro = !_nitro),
                  style: FilledButton.styleFrom(
                    backgroundColor: _nitro ? const Color(0xFFEF4444) : const Color(0xFFEA580C),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  icon: const Icon(Icons.bolt_rounded),
                  label: const Text('NITRO', style: TextStyle(fontWeight: FontWeight.w900)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.tonal(
                  onPressed: _over ? null : () => setState(() => _lane = min(2, _lane + 1)),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white12,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Icon(Icons.chevron_right_rounded, size: 30),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _hudChip(String k, String v, Color c) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: c.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: c.withValues(alpha: 0.45)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text('$k: ', style: const TextStyle(color: Colors.white60, fontSize: 11)),
          Text(v, style: TextStyle(color: c, fontWeight: FontWeight.w900, fontSize: 12)),
        ]),
      );
}

class _RacingPainter extends CustomPainter {
  final double roadOffset;
  final double carX;
  final bool nitro;
  final List<_RoadObstacle> items;
  _RacingPainter({
    required this.roadOffset,
    required this.carX,
    required this.nitro,
    required this.items,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final roadW = min(size.width * 0.84, 380.0);
    final roadL = (size.width - roadW) / 2;
    final laneW = roadW / 3;

    // Lề đường neon
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF090D16));
    canvas.drawRect(
      Rect.fromLTWH(roadL, 0, roadW, size.height),
      Paint()..color = const Color(0xFF1E293B),
    );
    final edgePaint = Paint()
      ..color = nitro ? const Color(0xFFF43F5E) : const Color(0xFF38BDF8)
      ..strokeWidth = 4;
    canvas.drawLine(Offset(roadL, 0), Offset(roadL, size.height), edgePaint);
    canvas.drawLine(Offset(roadL + roadW, 0), Offset(roadL + roadW, size.height), edgePaint);

    // Vạch kẻ đường chạy 60fps
    final dashPaint = Paint()
      ..color = Colors.white38
      ..strokeWidth = 3;
    const step = 64.0;
    for (var l = 1; l <= 2; l++) {
      final lx = roadL + laneW * l;
      for (var y = -step + roadOffset * step; y < size.height; y += step) {
        canvas.drawLine(Offset(lx, y), Offset(lx, y + 32), dashPaint);
      }
    }

    // Vẽ chướng ngại vật & xu vàng
    for (final it in items) {
      final cx = roadL + laneW * (it.lane + 0.5);
      final cy = it.y * size.height;
      if (it.isCoin) {
        canvas.drawCircle(Offset(cx, cy), 14, Paint()..color = const Color(0xFFFBBF24));
        canvas.drawCircle(Offset(cx, cy), 9, Paint()..color = const Color(0xFFFDE68A));
      } else {
        _drawCar(canvas, cx, cy, it.color, isPlayer: false);
      }
    }

    // Vẽ siêu xe người chơi
    final px = roadL + laneW * (carX + 0.5);
    final py = size.height * 0.78;
    if (nitro) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(px, py + 38), width: 22, height: 34),
        Paint()..color = const Color(0xFFFB923C).withValues(alpha: 0.85),
      );
    }
    _drawCar(canvas, px, py, const Color(0xFF14B8A6), isPlayer: true);
  }

  void _drawCar(Canvas canvas, double cx, double cy, Color color, {required bool isPlayer}) {
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(cx, cy), width: 42, height: 68),
      const Radius.circular(12),
    );
    canvas.drawRRect(rect, Paint()..color = color);
    // Kính chắn gió
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, cy - 6), width: 30, height: 22),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFF0F172A),
    );
    // Đèn pha
    if (isPlayer) {
      final beam = Paint()..color = const Color(0xFFFEF08A).withValues(alpha: 0.25);
      canvas.drawOval(Rect.fromCenter(center: Offset(cx - 12, cy - 52), width: 16, height: 36), beam);
      canvas.drawOval(Rect.fromCenter(center: Offset(cx + 12, cy - 52), width: 16, height: 36), beam);
    }
  }

  @override
  bool shouldRepaint(covariant _RacingPainter old) => true;
}

// ============================================================================
// 2. CÂU CÁ ĐẠI DƯƠNG (OCEAN FISHING - THẢ CẦN & NÂNG CẤP CẦN CÂU)
// ============================================================================
class _SeaCreature {
  double x; // 0..1
  final double y; // 0.35..0.90
  final double speed;
  final String emoji;
  final String name;
  final int value;
  bool goingRight;
  _SeaCreature({
    required this.x,
    required this.y,
    required this.speed,
    required this.emoji,
    required this.name,
    required this.value,
    required this.goingRight,
  });
}

class FishingGameScreen extends StatefulWidget {
  const FishingGameScreen({super.key});

  @override
  State<FishingGameScreen> createState() => _FishingGameScreenState();
}

class _FishingGameScreenState extends State<FishingGameScreen>
    with SingleTickerProviderStateMixin {
  final _rnd = Random();
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  )..addListener(_tick);

  final List<_SeaCreature> _fish = [];
  double _hookX = 0.5;
  double _hookY = 0.22;
  bool _casting = false;
  bool _reeling = false;
  _SeaCreature? _caught;
  int _gold = 0;
  int _caughtCount = 0;
  int _rodLevel = 1;
  String _banner = 'Chạm nút THẢ CẦN để bắt cá hiếm!';

  static const _catalog = [
    ('🐠', 'Cá Hề', 15),
    ('🐟', 'Cá Thu', 20),
    ('🐡', 'Cá Nóc', 30),
    ('🐙', 'Bạch Tuộc', 45),
    ('🦈', 'Cá Mập', 75),
    ('🐳', 'Cá Voi Huyền Thoại', 140),
    ('💎', 'Rương Kho Báu', 180),
  ];

  @override
  void initState() {
    super.initState();
    for (var i = 0; i < 9; i++) {
      _fish.add(_spawnFish());
    }
    _loop.repeat();
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  _SeaCreature _spawnFish() {
    final c = _catalog[_rnd.nextInt(_catalog.length)];
    final right = _rnd.nextBool();
    return _SeaCreature(
      x: _rnd.nextDouble(),
      y: 0.38 + _rnd.nextDouble() * 0.50,
      speed: (0.002 + _rnd.nextDouble() * 0.004) * (c.$3 >= 75 ? 1.35 : 1.0),
      emoji: c.$1,
      name: c.$2,
      value: c.$3,
      goingRight: right,
    );
  }

  void _tick() {
    // Đung đưa lưỡi câu nhẹ trên mặt nước khi chưa thả
    if (!_casting && !_reeling) {
      _hookX = 0.5 + sin(DateTime.now().millisecondsSinceEpoch / 650.0) * 0.36;
      _hookY = 0.22;
    }

    // Di chuyển đàn cá
    for (final f in _fish) {
      if (f == _caught) continue;
      f.x += f.goingRight ? f.speed : -f.speed;
      if (f.x > 1.06) {
        f.x = 1.06;
        f.goingRight = false;
      } else if (f.x < -0.06) {
        f.x = -0.06;
        f.goingRight = true;
      }
    }

    final dropSpeed = 0.012 + _rodLevel * 0.004;
    if (_casting) {
      _hookY += dropSpeed;
      for (final f in _fish) {
        if ((f.x - _hookX).abs() < 0.075 && (f.y - _hookY).abs() < 0.065) {
          _caught = f;
          _casting = false;
          _reeling = true;
          break;
        }
      }
      if (_hookY >= 0.94) {
        _casting = false;
        _reeling = true;
      }
    } else if (_reeling) {
      _hookY -= dropSpeed * 1.15;
      if (_caught != null) {
        _caught!.x = _hookX;
      }
      if (_hookY <= 0.22) {
        _hookY = 0.22;
        _reeling = false;
        if (_caught != null) {
          final bonus = _caught!.value * _rodLevel;
          _gold += bonus;
          _caughtCount++;
          _banner = '🎉 Câu được ${_caught!.emoji} ${_caught!.name} (+$bonus vàng)!';
          _fish.remove(_caught);
          _fish.add(_spawnFish());
          _caught = null;
        } else {
          _banner = 'Hụt rồi! Canh chuẩn lúc cá bơi ngang qua nhé 🎣';
        }
      }
    }
    setState(() {});
  }

  void _cast() {
    if (_casting || _reeling) return;
    setState(() {
      _casting = true;
      _banner = 'Đang thả dây câu xuống đại dương...';
    });
  }

  void _upgradeRod() {
    final cost = _rodLevel * 150;
    if (_gold < cost) return;
    setState(() {
      _gold -= cost;
      _rodLevel++;
      _banner = '✨ Đã nâng cấp Cần Câu Cấp $_rodLevel (x$_rodLevel vàng mỗi con cá)!';
    });
  }

  @override
  Widget build(BuildContext context) {
    final upgradeCost = _rodLevel * 150;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF0C4A6E),
        foregroundColor: Colors.white,
        title: const Text('🎣 Câu Cá Đại Dương', style: TextStyle(fontWeight: FontWeight.w900)),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 14),
              child: Text('🪙 $_gold vàng',
                  style: const TextStyle(color: Color(0xFFFDE047), fontWeight: FontWeight.w900)),
            ),
          ),
        ],
      ),
      body: Column(children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          color: const Color(0xFF075985),
          child: Row(children: [
            Expanded(
              child: Text(_banner,
                  style: const TextStyle(
                      color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w700)),
            ),
            Text('🐟 $_caughtCount',
                style: const TextStyle(color: Color(0xFF7DD3FC), fontWeight: FontWeight.w900)),
          ]),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, c) {
              final w = c.maxWidth;
              final h = c.maxHeight;
              return GestureDetector(
                onTap: _cast,
                child: Stack(children: [
                  // Bầu trời hoàng hôn + Biển sâu phân tầng
                  Positioned.fill(
                    child: Column(children: [
                      Expanded(
                        flex: 24,
                        child: Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Color(0xFF0284C7), Color(0xFF38BDF8), Color(0xFFFDE68A)],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                          ),
                          alignment: Alignment.bottomCenter,
                          child: const Padding(
                            padding: EdgeInsets.only(bottom: 4),
                            child: Text('⛵', style: TextStyle(fontSize: 42)),
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 76,
                        child: Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Color(0xFF0369A1), Color(0xFF0C4A6E), Color(0xFF082F49)],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                          ),
                        ),
                      ),
                    ]),
                  ),
                  // Dây câu + Lưỡi câu
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _FishingLinePainter(
                        top: Offset(w * 0.5, h * 0.21),
                        hook: Offset(w * _hookX, h * _hookY),
                      ),
                    ),
                  ),
                  // Đàn cá bơi
                  ..._fish.map((f) {
                    final fx = (f.x * w - 18).clamp(-20.0, w - 10);
                    final fy = ((f == _caught ? _hookY : f.y) * h - 18).clamp(0.0, h - 24);
                    return Positioned(
                      left: fx,
                      top: fy,
                      child: Transform.flip(
                        flipX: f.goingRight,
                        child: Text(f.emoji, style: const TextStyle(fontSize: 32)),
                      ),
                    );
                  }),
                ]),
              );
            },
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
          color: const Color(0xFF082F49),
          child: SafeArea(
            top: false,
            child: Row(children: [
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  onPressed: (_casting || _reeling) ? null : _cast,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF0EA5E9),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  icon: const Icon(Icons.phishing_rounded),
                  label: Text(
                    _casting ? 'Đang thả...' : (_reeling ? 'Đang kéo...' : 'THẢ CẦN NGAY'),
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: _gold >= upgradeCost ? _upgradeRod : null,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFFDE047),
                    side: const BorderSide(color: Color(0xFFFDE047)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: Text('Cần Lv.${_rodLevel + 1}\n($upgradeCost🪙)',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _FishingLinePainter extends CustomPainter {
  final Offset top;
  final Offset hook;
  _FishingLinePainter({required this.top, required this.hook});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawLine(
      top,
      hook,
      Paint()
        ..color = Colors.white70
        ..strokeWidth = 2,
    );
    canvas.drawCircle(hook, 6, Paint()..color = const Color(0xFFFDE047));
  }

  @override
  bool shouldRepaint(covariant _FishingLinePainter old) => old.hook != hook;
}

// ============================================================================
// 3. SINH TỒN ĐÊM TỐI (ARENA SURVIVAL - KÉO DI CHUYỂN & TỰ BẮN QUÁI)
// ============================================================================
class _Enemy {
  double x, y;
  int hp;
  final bool isBoss;
  _Enemy(this.x, this.y, this.hp, {this.isBoss = false});
}

class _Bullet {
  double x, y, vx, vy;
  _Bullet(this.x, this.y, this.vx, this.vy);
}

class SurvivalGameScreen extends StatefulWidget {
  const SurvivalGameScreen({super.key});

  @override
  State<SurvivalGameScreen> createState() => _SurvivalGameScreenState();
}

class _SurvivalGameScreenState extends State<SurvivalGameScreen>
    with SingleTickerProviderStateMixin {
  final _rnd = Random();
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  )..addListener(_tick);

  double _px = 0.5, _py = 0.55;
  int _hp = 100;
  int _maxHp = 100;
  int _kills = 0;
  int _xp = 0;
  int _level = 1;
  int _fireRate = 18;
  int _multiShot = 1;
  int _fireCd = 0;
  int _spawnCd = 30;
  bool _over = false;
  bool _pickingUpgrade = false;

  final List<_Enemy> _enemies = [];
  final List<_Bullet> _bullets = [];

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
      _px = 0.5;
      _py = 0.55;
      _hp = 100;
      _maxHp = 100;
      _kills = 0;
      _xp = 0;
      _level = 1;
      _fireRate = 18;
      _multiShot = 1;
      _over = false;
      _pickingUpgrade = false;
      _enemies.clear();
      _bullets.clear();
    });
    if (!_loop.isAnimating) _loop.repeat();
  }

  void _tick() {
    if (_over || _pickingUpgrade) return;

    // Sinh quái vật từ 4 viền bản đồ
    _spawnCd--;
    if (_spawnCd <= 0) {
      _spawnCd = max(12, 42 - _level * 3);
      final edge = _rnd.nextInt(4);
      final ex = edge == 0 ? 0.0 : (edge == 1 ? 1.0 : _rnd.nextDouble());
      final ey = edge == 2 ? 0.0 : (edge == 3 ? 1.0 : _rnd.nextDouble());
      final boss = _kills > 0 && _kills % 18 == 0;
      _enemies.add(_Enemy(ex, ey, boss ? 5 + _level : 1 + (_level ~/ 3), isBoss: boss));
    }

    // Tự động bắn vào quái gần nhất
    _fireCd--;
    if (_fireCd <= 0 && _enemies.isNotEmpty) {
      _fireCd = _fireRate;
      _Enemy nearest = _enemies.first;
      double bestD = 999;
      for (final e in _enemies) {
        final d = pow(e.x - _px, 2) + pow(e.y - _py, 2);
        if (d < bestD) {
          bestD = d.toDouble();
          nearest = e;
        }
      }
      final baseAngle = atan2(nearest.y - _py, nearest.x - _px);
      for (var s = 0; s < _multiShot; s++) {
        final spread = (s - (_multiShot - 1) / 2) * 0.18;
        final ang = baseAngle + spread;
        _bullets.add(_Bullet(_px, _py, cos(ang) * 0.022, sin(ang) * 0.022));
      }
    }

    // Di chuyển đạn & kiểm tra trúng quái
    for (var i = _bullets.length - 1; i >= 0; i--) {
      final b = _bullets[i];
      b.x += b.vx;
      b.y += b.vy;
      if (b.x < -0.05 || b.x > 1.05 || b.y < -0.05 || b.y > 1.05) {
        _bullets.removeAt(i);
        continue;
      }
      for (var j = _enemies.length - 1; j >= 0; j--) {
        final e = _enemies[j];
        if ((b.x - e.x).abs() < 0.045 && (b.y - e.y).abs() < 0.045) {
          e.hp--;
          _bullets.removeAt(i);
          if (e.hp <= 0) {
            _enemies.removeAt(j);
            _kills++;
            _xp += e.isBoss ? 5 : 1;
            if (_xp >= _level * 6) {
              _xp = 0;
              _level++;
              _pickingUpgrade = true;
            }
          }
          break;
        }
      }
    }

    // Quái lao về phía người chơi
    final eSpeed = 0.0022 + _level * 0.00025;
    for (var i = _enemies.length - 1; i >= 0; i--) {
      final e = _enemies[i];
      final ang = atan2(_py - e.y, _px - e.x);
      e.x += cos(ang) * eSpeed;
      e.y += sin(ang) * eSpeed;
      if ((e.x - _px).abs() < 0.04 && (e.y - _py).abs() < 0.04) {
        _hp -= e.isBoss ? 20 : 8;
        _enemies.removeAt(i);
        if (_hp <= 0) {
          _hp = 0;
          _over = true;
          _loop.stop();
        }
      }
    }
    setState(() {});
  }

  void _applyUpgrade(int kind) {
    setState(() {
      if (kind == 0) _multiShot = min(5, _multiShot + 1);
      if (kind == 1) _fireRate = max(6, _fireRate - 3);
      if (kind == 2) {
        _maxHp += 25;
        _hp = min(_maxHp, _hp + 45);
      }
      _pickingUpgrade = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B1120),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        foregroundColor: Colors.white,
        title: const Text('🧟 Sinh Tồn Đêm Tối', style: TextStyle(fontWeight: FontWeight.w900)),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 14),
              child: Text('Lv.$_level • 💀 $_kills',
                  style: const TextStyle(color: Color(0xFF4ADE80), fontWeight: FontWeight.w900)),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            color: const Color(0xFF0F172A),
            child: Row(children: [
              const Text('❤️ HP ',
                  style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w900)),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: _hp / _maxHp,
                    minHeight: 10,
                    backgroundColor: Colors.white12,
                    color: _hp > 35 ? const Color(0xFF22C55E) : Colors.redAccent,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text('$_hp/$_maxHp',
                  style: const TextStyle(
                      color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
            ]),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, c) => GestureDetector(
                onPanUpdate: (d) {
                  if (_over || _pickingUpgrade) return;
                  setState(() {
                    _px = (_px + d.delta.dx / c.maxWidth).clamp(0.06, 0.94);
                    _py = (_py + d.delta.dy / c.maxHeight).clamp(0.06, 0.94);
                  });
                },
                child: Stack(children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _SurvivalPainter(
                        px: _px,
                        py: _py,
                        enemies: _enemies,
                        bullets: _bullets,
                      ),
                    ),
                  ),
                  const Positioned(
                    bottom: 10,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Text(
                        'Chạm & kéo ngón tay để né quái • Nhân vật tự động bắn!',
                        style: TextStyle(color: Colors.white54, fontSize: 11.5),
                      ),
                    ),
                  ),
                  if (_pickingUpgrade)
                    Center(
                      child: Container(
                        margin: const EdgeInsets.all(20),
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F172A).withValues(alpha: 0.96),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFF4ADE80), width: 1.5),
                        ),
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          Text('⚡ LÊN CẤP $_level! CHỌN KỸ NĂNG',
                              style: const TextStyle(
                                  color: Color(0xFF4ADE80),
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900)),
                          const SizedBox(height: 12),
                          _upBtn('🔫 Thêm 1 tia đạn (Hiện: $_multiShot tia)', () => _applyUpgrade(0)),
                          const SizedBox(height: 8),
                          _upBtn('⚡ Tăng tốc độ bắn +20%', () => _applyUpgrade(1)),
                          const SizedBox(height: 8),
                          _upBtn('❤️ Hồi +45 máu & +25 máu tối đa', () => _applyUpgrade(2)),
                        ]),
                      ),
                    ),
                  if (_over)
                    Center(
                      child: Container(
                        margin: const EdgeInsets.all(24),
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F172A).withValues(alpha: 0.95),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: Colors.redAccent),
                        ),
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          const Text('💀 BẠN ĐÃ HY SINH!',
                              style: TextStyle(
                                  color: Colors.white, fontSize: 21, fontWeight: FontWeight.w900)),
                          const SizedBox(height: 8),
                          Text('Tiêu diệt: $_kills quái  •  Đạt Cấp $_level',
                              style: const TextStyle(color: Color(0xFF4ADE80), fontSize: 15)),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed: _restart,
                            icon: const Icon(Icons.replay_rounded),
                            label: const Text('Chơi lại'),
                          ),
                        ]),
                      ),
                    ),
                ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _upBtn(String label, VoidCallback onTap) => SizedBox(
        width: double.infinity,
        child: FilledButton.tonal(
          onPressed: onTap,
          style: FilledButton.styleFrom(
            backgroundColor: Colors.white12,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
          ),
          child: Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
        ),
      );
}

class _SurvivalPainter extends CustomPainter {
  final double px, py;
  final List<_Enemy> enemies;
  final List<_Bullet> bullets;
  _SurvivalPainter({
    required this.px,
    required this.py,
    required this.enemies,
    required this.bullets,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Lưới chiến trường neon
    final grid = Paint()..color = Colors.white.withValues(alpha: 0.05);
    for (var x = 0.0; x < size.width; x += 36) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (var y = 0.0; y < size.height; y += 36) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    // Đạn plasma
    for (final b in bullets) {
      canvas.drawCircle(
        Offset(b.x * size.width, b.y * size.height),
        5,
        Paint()..color = const Color(0xFF38BDF8),
      );
    }
    // Quái vật
    for (final e in enemies) {
      final pos = Offset(e.x * size.width, e.y * size.height);
      canvas.drawCircle(
        pos,
        e.isBoss ? 18 : 11,
        Paint()..color = e.isBoss ? const Color(0xFFEF4444) : const Color(0xFFA855F7),
      );
      canvas.drawCircle(pos, e.isBoss ? 9 : 4, Paint()..color = Colors.white70);
    }
    // Chiến binh người chơi
    final hero = Offset(px * size.width, py * size.height);
    canvas.drawCircle(hero, 22, Paint()..color = const Color(0xFF10B981).withValues(alpha: 0.2));
    canvas.drawCircle(hero, 14, Paint()..color = const Color(0xFF10B981));
    canvas.drawCircle(hero, 6, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _SurvivalPainter old) => true;
}
