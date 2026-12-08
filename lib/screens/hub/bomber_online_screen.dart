import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../services/session.dart';
import '../../services/voice_service.dart';
import '../../widgets/common.dart';

// ============================================================================
// GIỮ NGUYÊN 6 NHÂN VẬT GAME CHIBI ĐA DẠNG
// ============================================================================
class BomberSkin {
  final String id;
  final String name;
  final String role;
  final Color cardBg;
  final Color cardBorder;
  final Color primary;
  final Color accent;
  final Color hair;
  final String style;
  const BomberSkin({
    required this.id,
    required this.name,
    required this.role,
    required this.cardBg,
    required this.cardBorder,
    required this.primary,
    required this.accent,
    required this.hair,
    required this.style,
  });
}

const kBomberSkins = [
  BomberSkin(
    id: 'roboBlue',
    name: 'Bi Xanh',
    role: 'Robot siêu tốc',
    cardBg: Color(0xFF38BDF8),
    cardBorder: Color(0xFF0284C7),
    primary: Color(0xFF0EA5E9),
    accent: Color(0xFFBAE6FD),
    hair: Color(0xFF0369A1),
    style: 'roboBlue',
  ),
  BomberSkin(
    id: 'sailorPink',
    name: 'Mimi Tím',
    role: 'Thủy thủ kẹo ngọt',
    cardBg: Color(0xFFE879F9),
    cardBorder: Color(0xFFA21CAF),
    primary: Color(0xFFC026D3),
    accent: Color(0xFFF5D0FE),
    hair: Color(0xFF86198F),
    style: 'sailorPink',
  ),
  BomberSkin(
    id: 'roboOrange',
    name: 'Cam Cực Ngầu',
    role: 'Chiến binh lửa',
    cardBg: Color(0xFFFBBF24),
    cardBorder: Color(0xFFD97706),
    primary: Color(0xFFF59E0B),
    accent: Color(0xFFFEF08A),
    hair: Color(0xFFB45309),
    style: 'roboOrange',
  ),
  BomberSkin(
    id: 'popGirl',
    name: 'Bé Bỏng',
    role: 'Tóc vàng tai nghe',
    cardBg: Color(0xFFF472B6),
    cardBorder: Color(0xFFDB2777),
    primary: Color(0xFFEC4899),
    accent: Color(0xFFFDE047),
    hair: Color(0xFFFACC15),
    style: 'popGirl',
  ),
  BomberSkin(
    id: 'ninja',
    name: 'Ninja Đêm',
    role: 'Băng trán đỏ',
    cardBg: Color(0xFF818CF8),
    cardBorder: Color(0xFF4338CA),
    primary: Color(0xFF312E81),
    accent: Color(0xFFEF4444),
    hair: Color(0xFF0F172A),
    style: 'ninja',
  ),
  BomberSkin(
    id: 'kingCat',
    name: 'Vua Mèo',
    role: 'Vương miện vàng',
    cardBg: Color(0xFF34D399),
    cardBorder: Color(0xFF059669),
    primary: Color(0xFF10B981),
    accent: Color(0xFFFDE047),
    hair: Color(0xFFD97706),
    style: 'kingCat',
  ),
];

// ============================================================================
// HỆ THỐNG THIẾT KẾ MÀN CHƠI BẰNG MẢNG 2 CHIỀU 15x13 (LEVEL DESIGN 2D ARRAY)
// '#' : Tường cứng | '*' : Gạch mềm | '.' : Đường đi | 'P' : Player | 'E' : Enemy
// ============================================================================
const int kCols = 15;
const int kRows = 13;
const double kTilePx = 48.0;

const List<List<String>> kBomberLevels = [
  // LEVEL 1: Bố cục cổ điển cân bằng (3 Quái vật E ở 3 góc, Player P ở góc trên-trái)
  [
    '###############',
    '#P..*..*..*..E#',
    '#.#*#.#*#.#*#.#',
    '#.*.*..*..*.*.#',
    '#.#.#*#.#*#.#.#',
    '#..*..*.*..*..#',
    '#*#.#.#*#.#.#*#',
    '#..*..*.*..*..#',
    '#.#.#*#.#*#.#.#',
    '#.*.*..*..*.*.#',
    '#.#*#.#*#.#*#.#',
    '#E..*..*..*..E#',
    '###############',
  ],
  // LEVEL 2: Mê cung đối xứng nhiều ngõ cụt tăng độ khó (4 Quái vật E)
  [
    '###############',
    '#P..#*.*.*#..E#',
    '#.#.#.#*#.#.#.#',
    '#.*...*.*...*.#',
    '###.#*###*#.###',
    '#..*..*.*..*..#',
    '#.#*###.###*#.#',
    '#..*..*.*..*..#',
    '###.#*###*#.###',
    '#.*...*.*...*.#',
    '#.#.#.#*#.#.#.#',
    '#E..#*.*.*#..E#',
    '###############',
  ],
];

// ============================================================================
// CẤU TRÚC THỰC THỂ GAME (60FPS TOP-DOWN BOMBERMAN)
// ============================================================================
class _BombEntity {
  final int col;
  final int row;
  final int range;
  double timer = 2.5; // Đếm ngược từ 2.5 giây
  bool ownerInside = true; // True cho tới khi Player rời khỏi ô bom
  _BombEntity({
    required this.col,
    required this.row,
    required this.range,
  });
}

class _BlastCell {
  final int col;
  final int row;
  final bool isCore;
  double timer = 0.48; // Hiển thị vụ nổ 0.48s
  _BlastCell(this.col, this.row, {this.isCore = false});
}

enum _PowerUpKind { bombUp, fireUp, speedUp }

class _PowerUp {
  final int col;
  final int row;
  final _PowerUpKind kind;
  _PowerUp(this.col, this.row, this.kind);
}

class _EnemyAI {
  double x; // Tọa độ tâm theo đơn vị ô (VD: 13.5)
  double y;
  int dx;
  int dy;
  final Color color;
  _EnemyAI({
    required this.x,
    required this.y,
    required this.dx,
    required this.dy,
    required this.color,
  });
}

// ============================================================================
// MÀN HÌNH CHÍNH GAME ĐẶT BOM (BOMBERMAN 15x13 TOP-DOWN 2D)
// ============================================================================
class BomberOnlineScreen extends StatefulWidget {
  const BomberOnlineScreen({super.key});

  @override
  State<BomberOnlineScreen> createState() => _BomberOnlineScreenState();
}

class _BomberOnlineScreenState extends State<BomberOnlineScreen>
    with SingleTickerProviderStateMixin {
  final _rnd = Random();
  final _focusNode = FocusNode();
  late final AnimationController _ticker = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  )..addListener(_onFrame);

  int _lastFrameUs = 0;
  double _animTime = 0;

  // Chọn nhân vật (giữ nguyên 6 nhân vật!)
  BomberSkin _skin = kBomberSkins.first;
  bool _inMenu = true;
  bool _randomMode = false;

  // Trạng thái màn chơi
  int _levelIdx = 0;
  // 0 = trống ('.'), 1 = tường cứng ('#'), 2 = gạch mềm ('*')
  late List<List<int>> _grid;

  // Nhân vật Player (tọa độ tâm theo đơn vị ô lưới)
  double _px = 1.5;
  double _py = 1.5;
  int _maxBombs = 1;
  int _fireRange = 2;
  int _speedLevel = 1;
  double get _playerSpeed => 3.6 + (_speedLevel - 1) * 0.65; // ô/giây

  // Thực thể
  final List<_BombEntity> _bombs = [];
  final List<_BlastCell> _blasts = [];
  final List<_PowerUp> _powerups = [];
  final List<_EnemyAI> _enemies = [];

  // Phím bấm / D-pad đang giữ
  final Set<LogicalKeyboardKey> _heldKeys = {};
  int _padDx = 0;
  int _padDy = 0;

  // Trạng thái kết thúc / chuyển màn
  String _state = 'playing'; // 'playing' | 'levelClear' | 'win' | 'gameover'
  Timer? _nextLevelTimer;

  static const _enemyColors = [
    Color(0xFFEF4444),
    Color(0xFFA855F7),
    Color(0xFFF97316),
    Color(0xFFEC4899),
  ];

  @override
  void initState() {
    super.initState();
    final me = context.read<Session>().user;
    if (me != null) {
      VoiceService.instance.watchRoom('bomber_main', me.uid, me.displayName,
          collection: 'bomber_rooms');
    }
    _loadLevel(0, resetStats: true);
    _ticker.repeat();
  }

  @override
  void dispose() {
    VoiceService.instance.leaveRoom();
    _nextLevelTimer?.cancel();
    _ticker.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  /// Nạp màn chơi từ mảng 2D (Level 1 / Level 2) hoặc sinh ngẫu nhiên 60% gạch mềm
  void _loadLevel(int levelIndex, {required bool resetStats, bool randomMap = false}) {
    _nextLevelTimer?.cancel();
    _levelIdx = levelIndex;
    _randomMode = randomMap;
    _bombs.clear();
    _blasts.clear();
    _powerups.clear();
    _enemies.clear();
    _state = 'playing';

    if (resetStats) {
      _maxBombs = 1;
      _fireRange = 2;
      _speedLevel = 1;
    }

    _grid = List.generate(kRows, (_) => List.filled(kCols, 0));

    if (randomMap) {
      // Bản đồ ngẫu nhiên 60% gạch mềm, chừa trống 3 ô ở mỗi góc (Player + 3 Enemy)
      for (var r = 0; r < kRows; r++) {
        for (var c = 0; c < kCols; c++) {
          final isBorder = r == 0 || r == kRows - 1 || c == 0 || c == kCols - 1;
          final isPillar = r.isEven && c.isEven;
          if (isBorder || isPillar) {
            _grid[r][c] = 1;
            continue;
          }
          final safeTL = (r == 1 && c <= 2) || (c == 1 && r <= 2);
          final safeTR = (r == 1 && c >= kCols - 3) || (c == kCols - 2 && r <= 2);
          final safeBL = (r == kRows - 2 && c <= 2) || (c == 1 && r >= kRows - 3);
          final safeBR = (r == kRows - 2 && c >= kCols - 3) || (c == kCols - 2 && r >= kRows - 3);
          if (!safeTL && !safeTR && !safeBL && !safeBR && _rnd.nextDouble() < 0.60) {
            _grid[r][c] = 2;
          }
        }
      }
      _px = 1.5;
      _py = 1.5;
      _spawnEnemy(kCols - 2, 1, 0);
      _spawnEnemy(1, kRows - 2, 1);
      _spawnEnemy(kCols - 2, kRows - 2, 2);
    } else {
      final layout = kBomberLevels[levelIndex % kBomberLevels.length];
      var eIdx = 0;
      for (var r = 0; r < kRows; r++) {
        final rowStr = layout[r];
        for (var c = 0; c < kCols; c++) {
          final ch = rowStr[c];
          if (ch == '#') {
            _grid[r][c] = 1;
          } else if (ch == '*') {
            _grid[r][c] = 2;
          } else {
            _grid[r][c] = 0;
            if (ch == 'P') {
              _px = c + 0.5;
              _py = r + 0.5;
            } else if (ch == 'E') {
              _spawnEnemy(c, r, eIdx++);
            }
          }
        }
      }
    }
    setState(() {});
  }

  void _spawnEnemy(int c, int r, int idx) {
    final dirs = [(1, 0), (-1, 0), (0, 1), (0, -1)];
    final d = dirs[_rnd.nextInt(dirs.length)];
    _enemies.add(_EnemyAI(
      x: c + 0.5,
      y: r + 0.5,
      dx: d.$1,
      dy: d.$2,
      color: _enemyColors[idx % _enemyColors.length],
    ));
  }

  // Kiểm tra ô (c, r) có chặn bước chân không
  bool _isSolidForPlayer(int c, int r) {
    if (c < 0 || c >= kCols || r < 0 || r >= kRows) return true;
    if (_grid[r][c] != 0) return true;
    for (final b in _bombs) {
      if (b.col == c && b.row == r && !b.ownerInside) return true;
    }
    return false;
  }

  bool _isSolidForEnemy(int c, int r) {
    if (c < 0 || c >= kCols || r < 0 || r >= kRows) return true;
    if (_grid[r][c] != 0) return true;
    for (final b in _bombs) {
      if (b.col == c && b.row == r) return true;
    }
    return false;
  }

  bool _canStandPlayer(double x, double y) {
    const half = 0.34;
    return !_isSolidForPlayer((x - half).floor(), (y - half).floor()) &&
        !_isSolidForPlayer((x + half).floor(), (y - half).floor()) &&
        !_isSolidForPlayer((x - half).floor(), (y + half).floor()) &&
        !_isSolidForPlayer((x + half).floor(), (y + half).floor());
  }

  bool _canStandEnemy(double x, double y) {
    const half = 0.36;
    return !_isSolidForEnemy((x - half).floor(), (y - half).floor()) &&
        !_isSolidForEnemy((x + half).floor(), (y - half).floor()) &&
        !_isSolidForEnemy((x - half).floor(), (y + half).floor()) &&
        !_isSolidForEnemy((x + half).floor(), (y + half).floor());
  }

  /// Đặt bom chính giữa ô lưới gần nhất (walk-through cho tới khi rời ô)
  void _placeBomb() {
    if (_inMenu || _state != 'playing') return;
    if (_bombs.length >= _maxBombs) return;
    final col = _px.floor();
    final row = _py.floor();
    if (_bombs.any((b) => b.col == col && b.row == row)) return;
    _bombs.add(_BombEntity(col: col, row: row, range: _fireRange));
    setState(() {});
  }

  /// Kích nổ bom + tia nổ chữ thập (+) + Nổ dây chuyền (Chain Reaction)!
  void _detonateBomb(_BombEntity bomb) {
    if (!_bombs.contains(bomb)) return;
    _bombs.remove(bomb);

    final triggeredCells = <(int, int, bool)>[(bomb.col, bomb.row, true)];
    for (final dir in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
      for (var step = 1; step <= bomb.range; step++) {
        final tc = bomb.col + dir.$1 * step;
        final tr = bomb.row + dir.$2 * step;
        if (tc < 0 || tc >= kCols || tr < 0 || tr >= kRows) break;
        final cell = _grid[tr][tc];
        if (cell == 1) break; // Gặp tường cứng -> dừng ngay!
        triggeredCells.add((tc, tr, false));
        if (cell == 2) {
          // Phá hủy gạch mềm đầu tiên chạm phải và dừng tia nổ ở ô đó!
          _grid[tr][tc] = 0;
          if (_rnd.nextDouble() < 0.35) {
            final kinds = _PowerUpKind.values;
            _powerups.add(_PowerUp(tc, tr, kinds[_rnd.nextInt(kinds.length)]));
          }
          break;
        }
      }
    }

    for (final cell in triggeredCells) {
      _blasts.add(_BlastCell(cell.$1, cell.$2, isCore: cell.$3));
      // Nổ dây chuyền (Chain Reaction): chạm bom khác chưa nổ -> nổ ngay lập tức!
      final chained = _bombs.where((b) => b.col == cell.$1 && b.row == cell.$2).toList();
      for (final other in chained) {
        _detonateBomb(other);
      }
    }
  }

  void _onFrame() {
    final nowUs = DateTime.now().microsecondsSinceEpoch;
    if (_lastFrameUs == 0) {
      _lastFrameUs = nowUs;
      return;
    }
    final dt = ((nowUs - _lastFrameUs) / 1e6).clamp(0.0, 0.05);
    _lastFrameUs = nowUs;
    _animTime += dt;

    if (_inMenu || _state != 'playing') return;

    // 1. Đọc hướng di chuyển từ bàn phím (WASD / Mũi tên) hoặc D-pad
    var ix = _padDx;
    var iy = _padDy;
    if (_heldKeys.contains(LogicalKeyboardKey.arrowLeft) ||
        _heldKeys.contains(LogicalKeyboardKey.keyA)) {
      ix = -1;
    } else if (_heldKeys.contains(LogicalKeyboardKey.arrowRight) ||
        _heldKeys.contains(LogicalKeyboardKey.keyD)) {
      ix = 1;
    }
    if (_heldKeys.contains(LogicalKeyboardKey.arrowUp) ||
        _heldKeys.contains(LogicalKeyboardKey.keyW)) {
      iy = -1;
    } else if (_heldKeys.contains(LogicalKeyboardKey.arrowDown) ||
        _heldKeys.contains(LogicalKeyboardKey.keyS)) {
      iy = 1;
    }

    // 2. Di chuyển Player + Hỗ trợ TRƯỢT GÓC (Corner Sliding) siêu mượt!
    final step = _playerSpeed * dt;
    if (ix != 0) {
      final nx = _px + ix * step;
      if (_canStandPlayer(nx, _py)) {
        _px = nx;
      } else {
        // Corner sliding theo trục Y khi đi ngang bị cấn nhẹ mép cột tường
        final centerY = _py.floor() + 0.5;
        final diffY = centerY - _py;
        if (diffY.abs() <= 0.44 && diffY.abs() > 0.02) {
          final slideY = _py + diffY.sign * min(step * 1.15, diffY.abs());
          if (_canStandPlayer(_px, slideY)) _py = slideY;
        }
      }
    }
    if (iy != 0) {
      final ny = _py + iy * step;
      if (_canStandPlayer(_px, ny)) {
        _py = ny;
      } else {
        // Corner sliding theo trục X khi đi dọc bị cấn nhẹ mép cột tường
        final centerX = _px.floor() + 0.5;
        final diffX = centerX - _px;
        if (diffX.abs() <= 0.44 && diffX.abs() > 0.02) {
          final slideX = _px + diffX.sign * min(step * 1.15, diffX.abs());
          if (_canStandPlayer(slideX, _py)) _px = slideX;
        }
      }
    }

    // 3. Cập nhật walk-through bom (khi Player rời khỏi ô bom -> biến thành vật cản cứng)
    for (final b in _bombs) {
      if (b.ownerInside) {
        final distX = (_px - (b.col + 0.5)).abs();
        final distY = (_py - (b.row + 0.5)).abs();
        if (distX > 0.72 || distY > 0.72) {
          b.ownerInside = false;
        }
      }
    }

    // 4. Nhặt vật phẩm Power-up
    final pCol = _px.floor();
    final pRow = _py.floor();
    for (var i = _powerups.length - 1; i >= 0; i--) {
      final pu = _powerups[i];
      if (pu.col == pCol && pu.row == pRow) {
        if (pu.kind == _PowerUpKind.bombUp) _maxBombs = min(8, _maxBombs + 1);
        if (pu.kind == _PowerUpKind.fireUp) _fireRange = min(8, _fireRange + 1);
        if (pu.kind == _PowerUpKind.speedUp) _speedLevel = min(6, _speedLevel + 1);
        _powerups.removeAt(i);
      }
    }

    // 5. Đếm ngược Bom (2.5 giây)
    final readyBombs = < _BombEntity>[];
    for (final b in _bombs) {
      b.timer -= dt;
      if (b.timer <= 0) readyBombs.add(b);
    }
    for (final b in readyBombs) {
      _detonateBomb(b);
    }

    // 6. Cập nhật tia nổ & kiểm tra tiêu diệt Quái / Player
    for (var i = _blasts.length - 1; i >= 0; i--) {
      _blasts[i].timer -= dt;
      if (_blasts[i].timer <= 0) _blasts.removeAt(i);
    }

    for (final bl in _blasts) {
      // Trúng Player -> Game Over!
      if ((_px - (bl.col + 0.5)).abs() < 0.52 && (_py - (bl.row + 0.5)).abs() < 0.52) {
        _state = 'gameover';
      }
      // Trúng Quái vật -> tiêu diệt quái!
      _enemies.removeWhere(
        (e) => (e.x - (bl.col + 0.5)).abs() < 0.58 && (e.y - (bl.row + 0.5)).abs() < 0.58,
      );
    }

    // 7. Di chuyển Quái vật AI ngẫu nhiên & đổi hướng khi gặp tường/gạch/bom
    final eSpeed = 2.05 + _levelIdx * 0.45;
    for (final e in _enemies) {
      final nx = e.x + e.dx * eSpeed * dt;
      final ny = e.y + e.dy * eSpeed * dt;
      if (_canStandEnemy(nx, ny)) {
        e.x = nx;
        e.y = ny;
        // Tại giao lộ có thể rẽ ngẫu nhiên
        if ((e.x - (e.x.floor() + 0.5)).abs() < 0.06 &&
            (e.y - (e.y.floor() + 0.5)).abs() < 0.06 &&
            _rnd.nextDouble() < 0.08) {
          _pickNewEnemyDir(e);
        }
      } else {
        _pickNewEnemyDir(e);
      }
      // Quái chạm Player -> Game Over!
      if ((e.x - _px).abs() < 0.55 && (e.y - _py).abs() < 0.55) {
        _state = 'gameover';
      }
    }

    // 8. Kiểm tra điều kiện thắng màn / tự động sang Level 2!
    if (_state == 'playing' && _enemies.isEmpty) {
      if (!_randomMode && _levelIdx + 1 < kBomberLevels.length) {
        _state = 'levelClear';
        _nextLevelTimer = Timer(const Duration(milliseconds: 1800), () {
          if (mounted) _loadLevel(_levelIdx + 1, resetStats: false);
        });
      } else {
        _state = 'win';
      }
    }

    setState(() {});
  }

  void _pickNewEnemyDir(_EnemyAI e) {
    final dirs = [(1, 0), (-1, 0), (0, 1), (0, -1)]..shuffle(_rnd);
    for (final d in dirs) {
      if (_canStandEnemy(e.x + d.$1 * 0.2, e.y + d.$2 * 0.2)) {
        e.dx = d.$1;
        e.dy = d.$2;
        return;
      }
    }
    e.dx = -e.dx;
    e.dy = -e.dy;
  }

  @override
  Widget build(BuildContext context) {
    if (_inMenu) return _buildMenuScreen();

    return KeyboardListener(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: (ev) {
        if (ev is KeyDownEvent) {
          _heldKeys.add(ev.logicalKey);
          if (ev.logicalKey == LogicalKeyboardKey.space) _placeBomb();
        } else if (ev is KeyUpEvent) {
          _heldKeys.remove(ev.logicalKey);
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF0F172A),
        appBar: AppBar(
          backgroundColor: const Color(0xFF1E293B),
          foregroundColor: Colors.white,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => setState(() => _inMenu = true),
          ),
          title: Text(
            _randomMode
                ? '💣 Đặt Bom • Bản đồ ngẫu nhiên'
                : '💣 Đặt Bom • Màn ${_levelIdx + 1}/${kBomberLevels.length}',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
          ),
          actions: [
            ListenableBuilder(
              listenable: VoiceService.instance,
              builder: (ctx, _) {
                final v = VoiceService.instance;
                return IconButton(
                  tooltip: v.micOn ? 'Tắt Mic thoại' : 'Bật Mic nói chuyện',
                  onPressed: v.busy
                      ? null
                      : () async {
                          final err = await v.toggleMic();
                          if (err != null && ctx.mounted) showSnack(ctx, err, error: true);
                        },
                  icon: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: v.micOn ? const Color(0xFF10B981) : Colors.white12,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      v.micOn ? Icons.mic_rounded : Icons.mic_off_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                );
              },
            ),
            IconButton(
              tooltip: 'Chơi lại màn này',
              onPressed: () => _loadLevel(_levelIdx, resetStats: false, randomMap: _randomMode),
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        body: SafeArea(
          child: Column(children: [
            // Thanh thông số phía trên: Bom tối đa, Tầm nổ, Tốc độ, Quái còn lại
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              color: const Color(0xFF1E293B),
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                children: [
                  _statPill('💣 Bom tối đa', '$_maxBombs', const Color(0xFF38BDF8)),
                  _statPill('🔥 Tầm nổ', '$_fireRange', const Color(0xFFFB923C)),
                  _statPill('👟 Tốc độ', 'Lv.$_speedLevel', const Color(0xFFFDE047)),
                  _statPill('👾 Quái còn lại', '${_enemies.length}', const Color(0xFFF43F5E)),
                ],
              ),
            ),

            // Bàn cờ lưới 15x13 Pixel Art sắc nét (tỉ lệ chuẩn 48x48 mỗi ô!)
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: AspectRatio(
                    aspectRatio: kCols / kRows,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFF475569), width: 3),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withValues(alpha: 0.45), blurRadius: 20),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(9),
                        child: Stack(children: [
                          Positioned.fill(
                            child: CustomPaint(
                              painter: _PixelBomberPainter(
                                grid: _grid,
                                px: _px,
                                py: _py,
                                skin: _skin,
                                bombs: _bombs,
                                blasts: _blasts,
                                powerups: _powerups,
                                enemies: _enemies,
                                t: _animTime,
                              ),
                            ),
                          ),
                          if (_state == 'levelClear')
                            _overlayCard(
                              title: '🎉 HOÀN THÀNH MÀN 1!',
                              subtitle: 'Đang chuyển sang Màn 2 (Mê cung đối xứng)...',
                              color: const Color(0xFF10B981),
                            ),
                          if (_state == 'win')
                            _overlayCard(
                              title: '🏆 YOU WIN!',
                              subtitle: 'Bạn đã tiêu diệt toàn bộ quái vật & phá đảo game!',
                              color: const Color(0xFFF59E0B),
                              actionLabel: 'Chơi lại (Play Again)',
                              onAction: () =>
                                  _loadLevel(0, resetStats: true, randomMap: _randomMode),
                            ),
                          if (_state == 'gameover')
                            _overlayCard(
                              title: '💀 GAME OVER',
                              subtitle: 'Bạn đã trúng tia nổ hoặc chạm phải quái vật!',
                              color: const Color(0xFFEF4444),
                              actionLabel: 'Chơi lại (Play Again)',
                              onAction: () =>
                                  _loadLevel(0, resetStats: true, randomMap: _randomMode),
                            ),
                        ]),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Bộ điều khiển D-Pad cảm ứng mượt (chạm giữ di chuyển liên tục) + Nút Đặt Bom
            Container(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
              color: const Color(0xFF0F172A),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Row(children: [
                  _holdPad(Icons.arrow_back_rounded, -1, 0),
                  const SizedBox(width: 6),
                  Column(children: [
                    _holdPad(Icons.arrow_upward_rounded, 0, -1),
                    const SizedBox(height: 6),
                    _holdPad(Icons.arrow_downward_rounded, 0, 1),
                  ]),
                  const SizedBox(width: 6),
                  _holdPad(Icons.arrow_forward_rounded, 1, 0),
                ]),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  FilledButton.icon(
                    onPressed: _state == 'playing' ? _placeBomb : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFEF4444),
                      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: const BorderSide(color: Color(0xFFFDE047), width: 2),
                      ),
                    ),
                    icon: const Icon(Icons.brightness_7_rounded, size: 22),
                    label: const Text('ĐẶT BOM (Space)',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900)),
                  ),
                  const SizedBox(height: 3),
                  const Text('PC: WASD / Mũi tên + Space',
                      style: TextStyle(color: Colors.white38, fontSize: 10)),
                ]),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _buildMenuScreen() {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E293B),
        foregroundColor: Colors.white,
        title: const Text('💣 Đặt Bom Cổ Điển (15×13)',
            style: TextStyle(fontWeight: FontWeight.w900)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
        children: [
          const Text('1. Chọn Nhân Vật (Giữ nguyên 6 nhân vật)',
              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          SizedBox(
            height: 132,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: kBomberSkins.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (_, i) {
                final s = kBomberSkins[i];
                final active = _skin.id == s.id;
                return GestureDetector(
                  onTap: () => setState(() => _skin = s),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 108,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [s.cardBg, s.cardBorder],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: active ? const Color(0xFFFEF08A) : Colors.white38,
                        width: active ? 3 : 1.2,
                      ),
                    ),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      CustomPaint(
                        size: const Size(50, 52),
                        painter: _BombItCharPainter(skin: s, t: 0),
                      ),
                      const SizedBox(height: 5),
                      Text(s.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900)),
                      Text(s.role,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white70, fontSize: 9.5)),
                    ]),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 20),
          const Text('2. Chọn Màn Chơi (Ma trận 15×13 Pixel Art)',
              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          _levelTile(
            title: 'Màn 1 → Màn 2 (Chiến dịch chuẩn 15×13)',
            subtitle: 'Thắng Màn 1 tự động chuyển sang Màn 2 (Mê cung đối xứng nhiều ngõ cụt)',
            badge: '2 MÀN CHƠI',
            color: const Color(0xFF10B981),
            onTap: () {
              _loadLevel(0, resetStats: true, randomMap: false);
              setState(() => _inMenu = false);
            },
          ),
          const SizedBox(height: 10),
          _levelTile(
            title: 'Màn 2: Mê Cung Đối Xứng (Chơi thẳng)',
            subtitle: 'Nhiều ngõ cụt, tường đá dày & 4 quái vật AI',
            badge: 'KHÓ',
            color: const Color(0xFFF59E0B),
            onTap: () {
              _loadLevel(1, resetStats: true, randomMap: false);
              setState(() => _inMenu = false);
            },
          ),
          const SizedBox(height: 10),
          _levelTile(
            title: 'Bản Đồ Ngẫu Nhiên (60% Gạch Mềm)',
            subtitle: 'Sinh ngẫu nhiên thùng gỗ mỗi ván, chừa trống 4 góc + 3 quái vật',
            badge: 'RANDOM',
            color: const Color(0xFF0EA5E9),
            onTap: () {
              _loadLevel(0, resetStats: true, randomMap: true);
              setState(() => _inMenu = false);
            },
          ),
        ],
      ),
    );
  }

  Widget _levelTile({
    required String title,
    required String subtitle,
    required String badge,
    required Color color,
    required VoidCallback onTap,
  }) =>
      Material(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: color.withValues(alpha: 0.55)),
            ),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.grid_on_rounded, color: color, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(
                      child: Text(title,
                          style: const TextStyle(
                              color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14)),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(badge,
                          style: const TextStyle(
                              color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w900)),
                    ),
                  ]),
                  const SizedBox(height: 3),
                  Text(subtitle, style: const TextStyle(color: Colors.white60, fontSize: 12)),
                ]),
              ),
            ]),
          ),
        ),
      );

  Widget _statPill(String label, String val, Color c) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: c.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: c.withValues(alpha: 0.5)),
        ),
        child: Text('$label: $val',
            style: TextStyle(color: c, fontWeight: FontWeight.w900, fontSize: 11.5)),
      );

  Widget _holdPad(IconData icon, int dx, int dy) => Listener(
        onPointerDown: (_) => setState(() {
          _padDx = dx;
          _padDy = dy;
        }),
        onPointerUp: (_) => setState(() {
          if (_padDx == dx && _padDy == dy) {
            _padDx = 0;
            _padDy = 0;
          }
        }),
        onPointerCancel: (_) => setState(() {
          _padDx = 0;
          _padDy = 0;
        }),
        child: Container(
          width: 48,
          height: 44,
          decoration: BoxDecoration(
            color: (_padDx == dx && _padDy == dy) ? const Color(0xFF0EA5E9) : Colors.white12,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white24),
          ),
          child: Icon(icon, color: Colors.white, size: 24),
        ),
      );

  Widget _overlayCard({
    required String title,
    required String subtitle,
    required Color color,
    String? actionLabel,
    VoidCallback? onAction,
  }) =>
      Center(
        child: Container(
          margin: const EdgeInsets.all(20),
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: const Color(0xFF0F172A).withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color, width: 2),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(title,
                style: TextStyle(color: color, fontSize: 22, fontWeight: FontWeight.w900)),
            const SizedBox(height: 8),
            Text(subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 13.5)),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onAction,
                style: FilledButton.styleFrom(backgroundColor: color),
                icon: const Icon(Icons.replay_rounded),
                label: Text(actionLabel, style: const TextStyle(fontWeight: FontWeight.w900)),
              ),
            ],
          ]),
        ),
      );
}

// ============================================================================
// BỘ GẠCH PIXEL ART SẮC NÉT (STONE WALL, WOODEN CRATE, BRIGHT GREEN GRASS)
// + HIỆU ỨNG BOM PHẬP PHỒNG, NỔ CHỮ THẬP, VẬT PHẨM & NHÂN VẬT GIỮ NGUYÊN
// ============================================================================
class _PixelBomberPainter extends CustomPainter {
  final List<List<int>> grid;
  final double px, py;
  final BomberSkin skin;
  final List<_BombEntity> bombs;
  final List<_BlastCell> blasts;
  final List<_PowerUp> powerups;
  final List<_EnemyAI> enemies;
  final double t;

  _PixelBomberPainter({
    required this.grid,
    required this.px,
    required this.py,
    required this.skin,
    required this.bombs,
    required this.blasts,
    required this.powerups,
    required this.enemies,
    required this.t,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cw = size.width / kCols;
    final ch = size.height / kRows;

    // 1. Vẽ Pixel Art Tileset (Cỏ xanh tươi, Khối đá xám đậm, Thùng gỗ nâu cam)
    for (var r = 0; r < kRows; r++) {
      for (var c = 0; c < kCols; c++) {
        final rect = Rect.fromLTWH(c * cw, r * ch, cw, ch);
        _drawPixelGrass(canvas, rect, (r + c).isEven);
        final v = grid[r][c];
        if (v == 1) {
          _drawPixelStoneWall(canvas, rect);
        } else if (v == 2) {
          _drawPixelWoodenCrate(canvas, rect);
        }
      }
    }

    // 2. Vẽ vật phẩm (Bomb Up xanh, Fire Up đỏ, Speed Up vàng)
    final bob = sin(t * 5) * 2.5;
    for (final pu in powerups) {
      final cx = (pu.col + 0.5) * cw;
      final cy = (pu.row + 0.5) * ch + bob;
      final r = min(cw, ch) * 0.34;
      final bg = pu.kind == _PowerUpKind.bombUp
          ? const Color(0xFF0284C7)
          : (pu.kind == _PowerUpKind.fireUp
              ? const Color(0xFFDC2626)
              : const Color(0xFFEAB308));
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(cx, cy), width: r * 2.1, height: r * 2.1),
            const Radius.circular(6)),
        Paint()..color = bg,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(cx, cy), width: r * 2.1, height: r * 2.1),
            const Radius.circular(6)),
        Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 2,
      );
      final sym = pu.kind == _PowerUpKind.bombUp
          ? '💣'
          : (pu.kind == _PowerUpKind.fireUp ? '🔥' : '👟');
      final tp = TextPainter(
        text: TextSpan(text: sym, style: TextStyle(fontSize: r * 1.15)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(cx - tp.width / 2, cy - tp.height / 2));
    }

    // 3. Vẽ Bom phập phồng trước khi nổ (2.5s)
    for (final b in bombs) {
      final cx = (b.col + 0.5) * cw;
      final cy = (b.row + 0.5) * ch;
      final urgency = (1.0 - (b.timer / 2.5)).clamp(0.0, 1.0);
      final pulse = 1.0 + sin(t * (10 + urgency * 18)) * 0.12;
      final r = min(cw, ch) * 0.35 * pulse;

      canvas.drawCircle(
        Offset(cx, cy),
        r * 1.32,
        Paint()..color = const Color(0xFFF97316).withValues(alpha: 0.22 + urgency * 0.25),
      );
      canvas.drawCircle(Offset(cx, cy), r, Paint()..color = const Color(0xFF1E293B));
      canvas.drawCircle(Offset(cx - r * 0.28, cy - r * 0.28), r * 0.28, Paint()..color = Colors.white70);
      // Ngòi lửa nhấp nháy
      canvas.drawCircle(
        Offset(cx + r * 0.55, cy - r * 0.72),
        r * (0.28 + urgency * 0.14),
        Paint()..color = const Color(0xFFEF4444),
      );
      canvas.drawCircle(
        Offset(cx + r * 0.55, cy - r * 0.72),
        r * 0.16,
        Paint()..color = const Color(0xFFFEF08A),
      );
    }

    // 4. Vẽ Tia Nổ Chữ Thập (+) rực rỡ
    for (final bl in blasts) {
      final rect = Rect.fromLTWH(bl.col * cw, bl.row * ch, cw, ch);
      final alpha = (bl.timer / 0.48).clamp(0.0, 1.0);
      canvas.drawRect(
        rect.deflate(1),
        Paint()..color = const Color(0xFFEF4444).withValues(alpha: 0.85 * alpha),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect.deflate(cw * 0.14), const Radius.circular(6)),
        Paint()..color = const Color(0xFFFACC15).withValues(alpha: 0.92 * alpha),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect.deflate(cw * 0.30), const Radius.circular(4)),
        Paint()..color = Colors.white.withValues(alpha: 0.9 * alpha),
      );
    }

    // 5. Vẽ Quái vật AI (Slime/Monster dễ nhìn, có mắt sắc nét)
    for (final e in enemies) {
      final cx = e.x * cw;
      final cy = e.y * ch;
      final r = min(cw, ch) * 0.38;
      final hop = sin(t * 7 + e.x).abs() * 2.5;
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, cy + r * 0.8), width: r * 1.4, height: r * 0.45),
        Paint()..color = Colors.black26,
      );
      canvas.drawCircle(Offset(cx, cy - hop), r, Paint()..color = e.color);
      canvas.drawCircle(
        Offset(cx, cy - hop),
        r,
        Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 1.6,
      );
      // Đôi mắt quái vật tinh nghịch
      canvas.drawCircle(Offset(cx - r * 0.32, cy - hop - r * 0.1), r * 0.24, Paint()..color = Colors.white);
      canvas.drawCircle(Offset(cx + r * 0.32, cy - hop - r * 0.1), r * 0.24, Paint()..color = Colors.white);
      canvas.drawCircle(Offset(cx - r * 0.32 + e.dx * 2, cy - hop - r * 0.1 + e.dy * 2), r * 0.12,
          Paint()..color = const Color(0xFF0F172A));
      canvas.drawCircle(Offset(cx + r * 0.32 + e.dx * 2, cy - hop - r * 0.1 + e.dy * 2), r * 0.12,
          Paint()..color = const Color(0xFF0F172A));
    }

    // 6. Vẽ Nhân vật Player (GIỮ NGUYÊN 6 NHÂN VẬT GAME!)
    canvas.save();
    canvas.translate((px - 0.46) * cw, (py - 0.50) * ch);
    _BombItCharPainter(skin: skin, t: t).paint(canvas, Size(cw * 0.92, ch * 0.96));
    canvas.restore();
  }

  /// Pixel Art: Thảm cỏ xanh tươi sáng (bright green grass floor tile)
  void _drawPixelGrass(Canvas canvas, Rect r, bool alt) {
    canvas.drawRect(r, Paint()..color = alt ? const Color(0xFF86EFAC) : const Color(0xFF6EE7B7));
    // Điểm pixel ngọn cỏ sắc nét
    final blade = Paint()..color = const Color(0xFF22C55E).withValues(alpha: 0.45);
    canvas.drawRect(Rect.fromLTWH(r.left + r.width * 0.2, r.top + r.height * 0.25, 3, 5), blade);
    canvas.drawRect(Rect.fromLTWH(r.left + r.width * 0.68, r.top + r.height * 0.62, 3, 5), blade);
  }

  /// Pixel Art: Tường đá cứng xám đậm viền nổi sắc nét (indestructible stone wall block)
  void _drawPixelStoneWall(Canvas canvas, Rect r) {
    canvas.drawRect(r, Paint()..color = const Color(0xFF334155));
    // Mặt đá chính
    canvas.drawRect(r.deflate(2.5), Paint()..color = const Color(0xFF64748B));
    // Viền sáng trên-trái (bevel pixel art)
    final hi = Paint()..color = const Color(0xFF94A3B8)..strokeWidth = 2.5;
    canvas.drawLine(r.topLeft.translate(2, 2), r.topRight.translate(-2, 2), hi);
    canvas.drawLine(r.topLeft.translate(2, 2), r.bottomLeft.translate(2, -2), hi);
    // Viền tối dưới-phải
    final lo = Paint()..color = const Color(0xFF1E293B)..strokeWidth = 2.5;
    canvas.drawLine(r.bottomLeft.translate(2, -2), r.bottomRight.translate(-2, -2), lo);
    canvas.drawLine(r.topRight.translate(-2, 2), r.bottomRight.translate(-2, -2), lo);
    // Đường gạch đá ngang giữa
    canvas.drawLine(
      Offset(r.left + 3, r.center.dy),
      Offset(r.right - 3, r.center.dy),
      Paint()..color = const Color(0xFF334155)..strokeWidth = 1.8,
    );
    canvas.drawLine(
      Offset(r.center.dx, r.top + 3),
      Offset(r.center.dx, r.center.dy),
      Paint()..color = const Color(0xFF334155)..strokeWidth = 1.8,
    );
  }

  /// Pixel Art: Thùng gỗ nâu cam phá được (destructible wooden crate)
  void _drawPixelWoodenCrate(Canvas canvas, Rect r) {
    final box = r.deflate(1.5);
    canvas.drawRect(box, Paint()..color = const Color(0xFF9A3412));
    final inner = box.deflate(2.5);
    canvas.drawRect(inner, Paint()..color = const Color(0xFFEA580C));
    // Ván gỗ sáng hơn ở giữa
    canvas.drawRect(inner.deflate(3), Paint()..color = const Color(0xFFF97316));
    // Nẹp gỗ chữ X sắc nét
    final trim = Paint()..color = const Color(0xFF7C2D12)..strokeWidth = 2.2;
    canvas.drawLine(inner.topLeft, inner.bottomRight, trim);
    canvas.drawLine(inner.topRight, inner.bottomLeft, trim);
    // Khung viền ngoài thùng gỗ
    canvas.drawRect(inner, Paint()..color = const Color(0xFF7C2D12)..style = PaintingStyle.stroke..strokeWidth = 2);
  }

  @override
  bool shouldRepaint(covariant _PixelBomberPainter old) => true;
}

/// GIỮ NGUYÊN 100% HỌA TIẾT 6 NHÂN VẬT CHIBI CUTE!
class _BombItCharPainter extends CustomPainter {
  final BomberSkin skin;
  final double t;
  _BombItCharPainter({required this.skin, required this.t});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final bounce = sin(t * 8).abs() * 2.0;

    canvas.save();
    canvas.translate(0, -bounce);

    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.5, h * 0.93), width: w * 0.58, height: h * 0.13),
      Paint()..color = Colors.black.withValues(alpha: 0.26),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(w * 0.5, h * 0.74), width: w * 0.46, height: h * 0.30),
        Radius.circular(w * 0.15),
      ),
      Paint()..color = skin.primary,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(w * 0.5, h * 0.74), width: w * 0.22, height: h * 0.16),
        Radius.circular(w * 0.08),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.85),
    );

    final headC = Offset(w * 0.5, h * 0.40);
    final headR = min(w, h) * 0.31;
    canvas.drawCircle(headC, headR, Paint()..color = skin.primary);
    canvas.drawCircle(
      headC,
      headR,
      Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 1.6,
    );
    canvas.drawOval(
      Rect.fromCenter(center: headC.translate(0, headR * 0.08), width: headR * 1.55, height: headR * 1.15),
      Paint()..color = const Color(0xFFFFF1E6),
    );

    for (final dx in [-0.34, 0.34]) {
      final ec = headC.translate(headR * dx, headR * 0.05);
      canvas.drawCircle(ec, headR * 0.22, Paint()..color = skin.hair);
      canvas.drawCircle(ec.translate(-headR * 0.06, -headR * 0.06), headR * 0.08,
          Paint()..color = Colors.white);
    }

    if (skin.style == 'roboBlue' || skin.style == 'roboOrange') {
      canvas.drawCircle(headC.translate(-headR, 0), headR * 0.24, Paint()..color = skin.accent);
      canvas.drawCircle(headC.translate(headR, 0), headR * 0.24, Paint()..color = skin.accent);
    } else if (skin.style == 'sailorPink') {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(center: headC.translate(0, -headR * 0.95), width: headR * 1.1, height: headR * 0.45),
            const Radius.circular(6)),
        Paint()..color = Colors.white,
      );
    } else if (skin.style == 'popGirl') {
      canvas.drawCircle(headC.translate(-headR * 0.65, -headR * 0.8), headR * 0.28, Paint()..color = skin.accent);
      canvas.drawCircle(headC.translate(headR * 0.65, -headR * 0.8), headR * 0.28, Paint()..color = skin.accent);
    } else if (skin.style == 'ninja') {
      canvas.drawRect(
        Rect.fromCenter(center: headC.translate(0, -headR * 0.55), width: headR * 1.9, height: headR * 0.32),
        Paint()..color = skin.accent,
      );
    } else if (skin.style == 'kingCat') {
      final crown = Path()
        ..moveTo(headC.dx - headR * 0.6, headC.dy - headR * 0.85)
        ..lineTo(headC.dx - headR * 0.4, headC.dy - headR * 1.4)
        ..lineTo(headC.dx, headC.dy - headR * 1.0)
        ..lineTo(headC.dx + headR * 0.4, headC.dy - headR * 1.4)
        ..lineTo(headC.dx + headR * 0.6, headC.dy - headR * 0.85)
        ..close();
      canvas.drawPath(crown, Paint()..color = const Color(0xFFFDE047));
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BombItCharPainter old) => old.t != t || old.skin.id != skin.id;
}
