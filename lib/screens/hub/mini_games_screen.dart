import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../widgets/common.dart';

// ===================== 1. CỜ CARO 3x3 (Đấu AI hoặc 2 người) =====================
class CaroGameScreen extends StatefulWidget {
  const CaroGameScreen({super.key});

  @override
  State<CaroGameScreen> createState() => _CaroGameScreenState();
}

class _CaroGameScreenState extends State<CaroGameScreen> {
  final _rnd = Random();
  List<String> _board = List.filled(9, '');
  bool _xTurn = true;
  bool _vsAi = true;
  String? _winner;
  int _xScore = 0, _oScore = 0;

  static const _lines = [
    [0, 1, 2], [3, 4, 5], [6, 7, 8],
    [0, 3, 6], [1, 4, 7], [2, 5, 8],
    [0, 4, 8], [2, 4, 6],
  ];

  void _reset() => setState(() {
        _board = List.filled(9, '');
        _xTurn = true;
        _winner = null;
      });

  String? _checkWinner(List<String> b) {
    for (final l in _lines) {
      if (b[l[0]].isNotEmpty && b[l[0]] == b[l[1]] && b[l[1]] == b[l[2]]) return b[l[0]];
    }
    if (!b.contains('')) return 'DRAW';
    return null;
  }

  void _tap(int i) {
    if (_board[i].isNotEmpty || _winner != null) return;
    setState(() {
      _board[i] = _xTurn ? 'X' : 'O';
      _xTurn = !_xTurn;
      _winner = _checkWinner(_board);
      if (_winner == 'X') _xScore++;
      if (_winner == 'O') _oScore++;
    });
    if (_vsAi && !_xTurn && _winner == null) {
      Future.delayed(const Duration(milliseconds: 350), _aiMove);
    }
  }

  void _aiMove() {
    if (!mounted || _winner != null) return;
    // 1. Thắng ngay nếu có
    for (final p in ['O', 'X']) {
      for (final l in _lines) {
        final vals = [for (final idx in l) _board[idx]];
        if (vals.where((v) => v == p).length == 2 && vals.contains('')) {
          final move = l[vals.indexOf('')];
          _tap(move);
          return;
        }
      }
    }
    if (_board[4].isEmpty) {
      _tap(4);
      return;
    }
    final empty = [for (var i = 0; i < 9; i++) if (_board[i].isEmpty) i];
    if (empty.isNotEmpty) _tap(empty[_rnd.nextInt(empty.length)]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cờ Caro')),
      body: GradientBackground(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(children: [
                SegmentedButton<bool>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: true, label: Text('Đấu với Máy')),
                    ButtonSegment(value: false, label: Text('2 Người chơi')),
                  ],
                  selected: {_vsAi},
                  onSelectionChanged: (v) {
                    setState(() => _vsAi = v.first);
                    _reset();
                  },
                ),
                const SizedBox(height: 16),
                GlassCard(
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                    _scoreBox('Bạn (X)', _xScore, AppColors.primary),
                    Text(
                      _winner == null
                          ? (_xTurn ? 'Lượt X' : 'Lượt O')
                          : (_winner == 'DRAW' ? 'HÒA!' : '$_winner THẮNG!'),
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                    ),
                    _scoreBox(_vsAi ? 'Máy (O)' : 'Người 2 (O)', _oScore, const Color(0xFFEA580C)),
                  ]),
                ),
                const SizedBox(height: 18),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3, mainAxisSpacing: 10, crossAxisSpacing: 10),
                  itemCount: 9,
                  itemBuilder: (_, i) {
                    final v = _board[i];
                    return GlassCard(
                      onTap: () => _tap(i),
                      padding: EdgeInsets.zero,
                      child: Center(
                        child: Text(
                          v,
                          style: TextStyle(
                            fontSize: 44,
                            fontWeight: FontWeight.w900,
                            color: v == 'X' ? AppColors.primary : const Color(0xFFEA580C),
                          ),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 18),
                GradientButton(text: 'CHƠI LẠI', icon: Icons.refresh, onPressed: _reset),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _scoreBox(String label, int score, Color color) => Column(children: [
        Text('$score', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: color)),
        Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textDim)),
      ]);
}

// ===================== 2. LẬT THẺ TRÍ NHỚ =====================
class MemoryMatchScreen extends StatefulWidget {
  const MemoryMatchScreen({super.key});

  @override
  State<MemoryMatchScreen> createState() => _MemoryMatchScreenState();
}

class _MemoryMatchScreenState extends State<MemoryMatchScreen> {
  static const _icons = ['🏮', '🧧', '🌸', '🐉', '🍉', '🎋', '🥁', '⭐'];
  late List<String> _cards;
  final Set<int> _matched = {};
  final List<int> _flipped = [];
  int _moves = 0;
  bool _lock = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  void _init() {
    _cards = [..._icons, ..._icons]..shuffle();
    _matched.clear();
    _flipped.clear();
    _moves = 0;
    _lock = false;
  }

  Future<void> _tap(int i) async {
    if (_lock || _matched.contains(i) || _flipped.contains(i)) return;
    setState(() => _flipped.add(i));
    if (_flipped.length == 2) {
      _moves++;
      final a = _flipped[0], b = _flipped[1];
      if (_cards[a] == _cards[b]) {
        setState(() {
          _matched.addAll([a, b]);
          _flipped.clear();
        });
        if (_matched.length == _cards.length && mounted) {
          showSnack(context, 'Xuất sắc! Bạn hoàn thành sau $_moves lượt lật!');
        }
      } else {
        _lock = true;
        await Future.delayed(const Duration(milliseconds: 650));
        if (mounted) {
          setState(() {
            _flipped.clear();
            _lock = false;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final won = _matched.length == _cards.length;
    return Scaffold(
      appBar: AppBar(title: const Text('Lật Thẻ Trí Nhớ')),
      body: GradientBackground(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(children: [
                GlassCard(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text('Số lượt lật: $_moves',
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                    Text('Đã ghép: ${_matched.length ~/ 2}/${_icons.length}',
                        style: const TextStyle(
                            color: AppColors.primary, fontWeight: FontWeight.w900)),
                  ]),
                ),
                const SizedBox(height: 16),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4, mainAxisSpacing: 10, crossAxisSpacing: 10),
                  itemCount: _cards.length,
                  itemBuilder: (_, i) {
                    final open = _matched.contains(i) || _flipped.contains(i);
                    return GestureDetector(
                      onTap: () => _tap(i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        decoration: BoxDecoration(
                          gradient: open ? null : AppColors.mainGradient,
                          color: open
                              ? (_matched.contains(i) ? const Color(0xFFECFDF5) : Colors.white)
                              : null,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                              color: _matched.contains(i)
                                  ? const Color(0xFF10B981)
                                  : AppColors.border,
                              width: 1.5),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          open ? _cards[i] : '?',
                          style: TextStyle(
                              fontSize: open ? 32 : 24,
                              color: Colors.white,
                              fontWeight: FontWeight.w900),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 18),
                GradientButton(
                  text: won ? 'CHƠI VÁN MỚI' : 'XÁO LẠI THẺ',
                  icon: Icons.refresh,
                  onPressed: () => setState(_init),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

// ===================== 3. ĐỐ VUI DÂN GIAN & KIẾN THỨC =====================
class QuizGameScreen extends StatefulWidget {
  const QuizGameScreen({super.key});

  @override
  State<QuizGameScreen> createState() => _QuizGameScreenState();
}

class _QuizGameScreenState extends State<QuizGameScreen> {
  static const _questions = [
    (
      'Cái gì càng rửa càng bẩn?',
      ['Nước', 'Quần áo', 'Bàn tay', 'Cái chén'],
      0,
      'Nước dùng để rửa đồ nên nước sẽ bị bẩn đi!'
    ),
    (
      'Việt Nam có bao nhiêu chữ cái trong bảng chữ cái tiếng Việt?',
      ['26 chữ cái', '29 chữ cái', '30 chữ cái', '28 chữ cái'],
      1,
      'Bảng chữ cái tiếng Việt hiện đại gồm đúng 29 chữ cái.'
    ),
    (
      'Cờ lô tô truyền thống Việt Nam gồm các con số từ mấy đến mấy?',
      ['1 đến 75', '1 đến 90', '1 đến 100', '0 đến 99'],
      1,
      'Lô tô Việt Nam có 90 con số từ 1 đến 90, mỗi hàng trên vé gồm 5 số.'
    ),
    (
      'Con gì đi đứng khom lưng, hai mắt lồi ra, tám cẳng hai càng?',
      ['Con tôm', 'Con cua', 'Con ếch', 'Con nhện'],
      1,
      'Câu đố dân gian quen thuộc chỉ con cua!'
    ),
    (
      'Đỉnh núi cao nhất Việt Nam là đỉnh nào?',
      ['Ngọc Linh', 'Bà Đen', 'Fansipan', 'Langbiang'],
      2,
      'Fansipan (3.143m) được mệnh danh là Nóc nhà Đông Dương.'
    ),
    (
      'Trong truyện cổ tích, ai đã làm ra Bánh Chưng, Bánh Dày?',
      ['Thánh Gióng', 'Lang Liêu', 'Sơn Tinh', 'Mai An Tiêm'],
      1,
      'Hoàng tử Lang Liêu dâng bánh chưng, bánh dày lên vua Hùng.'
    ),
  ];

  int _idx = 0;
  int _score = 0;
  int? _picked;

  void _pick(int i) {
    if (_picked != null) return;
    setState(() {
      _picked = i;
      if (i == _questions[_idx].$3) _score++;
    });
  }

  void _next() {
    if (_idx + 1 < _questions.length) {
      setState(() {
        _idx++;
        _picked = null;
      });
    } else {
      setState(() {
        _idx = 0;
        _score = 0;
        _picked = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = _questions[_idx];
    final last = _idx + 1 == _questions.length;
    return Scaffold(
      appBar: AppBar(title: const Text('Đố Vui Dân Gian')),
      body: GradientBackground(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text('Câu ${_idx + 1}/${_questions.length}',
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                  Text('Điểm: $_score',
                      style: const TextStyle(
                          color: AppColors.primary, fontWeight: FontWeight.w900, fontSize: 16)),
                ]),
                const SizedBox(height: 14),
                GlassCard(
                  padding: const EdgeInsets.all(20),
                  child: Text(q.$1,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(height: 16),
                for (var i = 0; i < q.$2.length; i++) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                        alignment: Alignment.centerLeft,
                        backgroundColor: _picked == null
                            ? Colors.white
                            : (i == q.$3
                                ? const Color(0xFFECFDF5)
                                : (i == _picked ? const Color(0xFFFEF2F2) : Colors.white)),
                        side: BorderSide(
                          color: _picked == null
                              ? AppColors.border
                              : (i == q.$3
                                  ? const Color(0xFF10B981)
                                  : (i == _picked ? Colors.redAccent : AppColors.border)),
                          width: 1.5,
                        ),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      onPressed: () => _pick(i),
                      child: Text(
                        '${String.fromCharCode(65 + i)}. ${q.$2[i]}',
                        style: const TextStyle(
                            color: AppColors.textDark, fontWeight: FontWeight.w700, fontSize: 15),
                      ),
                    ),
                  ),
                ],
                if (_picked != null) ...[
                  GlassCard(
                    child: Text(q.$4, style: const TextStyle(color: AppColors.textDim)),
                  ),
                  const SizedBox(height: 14),
                  GradientButton(
                    text: last ? 'HOÀN THÀNH ($_score/${_questions.length}) - CHƠI LẠI' : 'CÂU TIẾP THEO',
                    onPressed: _next,
                  ),
                ],
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

// ===================== 4. ĐOÁN SỐ BÍ MẬT (1 - 100) =====================
class GuessNumberScreen extends StatefulWidget {
  const GuessNumberScreen({super.key});

  @override
  State<GuessNumberScreen> createState() => _GuessNumberScreenState();
}

class _GuessNumberScreenState extends State<GuessNumberScreen> {
  final _ctrl = TextEditingController();
  int _secret = Random().nextInt(100) + 1;
  int _tries = 0;
  String _hint = 'Mình đã chọn 1 số bí mật từ 1 đến 100. Bạn đoán thử xem!';
  bool _won = false;

  void _guess() {
    final n = int.tryParse(_ctrl.text.trim());
    _ctrl.clear();
    if (n == null || n < 1 || n > 100) {
      showSnack(context, 'Vui lòng nhập số từ 1 đến 100', error: true);
      return;
    }
    setState(() {
      _tries++;
      if (n == _secret) {
        _won = true;
        _hint = 'Chính xác! Số bí mật là $_secret. Bạn đoán trúng sau $_tries lần!';
      } else if (n < _secret) {
        _hint = '$n nhỏ quá rồi! Thử số LỚN HƠN nhé.';
      } else {
        _hint = '$n lớn quá rồi! Thử số NHỎ HƠN nhé.';
      }
    });
  }

  void _reset() => setState(() {
        _secret = Random().nextInt(100) + 1;
        _tries = 0;
        _won = false;
        _hint = 'Mình đã chọn 1 số bí mật mới từ 1 đến 100!';
      });

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Đoán Số Bí Mật')),
      body: GradientBackground(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: GlassCard(
                padding: const EdgeInsets.all(22),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(_won ? '$_secret' : '?',
                      style: const TextStyle(
                          fontSize: 56, fontWeight: FontWeight.w900, color: AppColors.primary)),
                  const SizedBox(height: 10),
                  Text(_hint,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Text('Số lần đoán: $_tries', style: const TextStyle(color: AppColors.textDim)),
                  const SizedBox(height: 18),
                  if (!_won) ...[
                    TextField(
                      controller: _ctrl,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      decoration: const InputDecoration(hintText: 'Nhập số (1 - 100)'),
                      onSubmitted: (_) => _guess(),
                    ),
                    const SizedBox(height: 12),
                    GradientButton(text: 'ĐOÁN NGAY', onPressed: _guess),
                  ] else
                    GradientButton(text: 'CHƠI VÁN MỚI', icon: Icons.refresh, onPressed: _reset),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
