import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/ticket.dart';
import '../../services/settings_service.dart';
import '../../widgets/common.dart';
import '../../widgets/ticket_view.dart';
import 'game_widgets.dart';

/// Chế độ luyện tập offline: máy gọi số, không tốn xu.
class PracticeScreen extends StatefulWidget {
  const PracticeScreen({super.key});

  @override
  State<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends State<PracticeScreen> {
  final _rnd = Random();
  LotoTicket _ticket = LotoTicket.generate();
  final List<int> _called = [];
  final Set<int> _marked = {};
  Timer? _timer;
  bool _running = false;
  bool _won = false;
  int _interval = 10;

  @override
  void dispose() {
    _timer?.cancel();
    TtsService.instance.stop();
    TtsService.instance.stopMusic();
    super.dispose();
  }

  void _start() {
    setState(() => _running = true);
    TtsService.instance.startMusic();
    _callNext();
    _timer = Timer.periodic(Duration(seconds: _interval), (_) => _callNext());
  }

  void _pause() {
    _timer?.cancel();
    TtsService.instance.stopMusic();
    setState(() => _running = false);
  }

  void _reset() {
    _timer?.cancel();
    TtsService.instance.stop();
    TtsService.instance.stopMusic();
    setState(() {
      _ticket = LotoTicket.generate();
      _called.clear();
      _marked.clear();
      _running = false;
      _won = false;
    });
  }

  void _callNext() {
    if (_called.length >= 90 || _won) {
      _pause();
      return;
    }
    final remaining = [for (var n = 1; n <= 90; n++) if (!_called.contains(n)) n];
    final n = remaining[_rnd.nextInt(remaining.length)];
    setState(() {
      _called.add(n);
      if (SettingsService.instance.autoMark && _ticket.cells.contains(n)) _marked.add(n);
    });
    TtsService.instance.callNumber(n);
  }

  void _tap(int n) {
    setState(() {
      if (_marked.contains(n)) {
        _marked.remove(n);
      } else {
        _marked.add(n);
      }
    });
  }

  void _kinh() {
    final row = _ticket.completedRow(_marked.intersection(_called.toSet()));
    if (row < 0) {
      showSnack(context, 'Chưa đủ hàng để kinh!', error: true);
      return;
    }
    _pause();
    setState(() => _won = true);
    TtsService.instance.playWinFanfare();
    TtsService.instance.speak('Kinh rồi! Chúc mừng bạn đã chiến thắng!');
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final template = TicketTemplate.byId(settings.templateId);
    final calledSet = _called.toSet();
    final validRow = _ticket.completedRow(_marked.intersection(calledSet));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Luyện tập'),
        actions: [
          IconButton(
              onPressed: () => showGameSettings(context), icon: const Icon(Icons.tune_rounded)),
        ],
      ),
      body: GradientBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              CallerPanel(called: _called, onShowBoard: () => showCalledBoard(context, calledSet, _called.isEmpty ? null : _called.last)),
              const SizedBox(height: 16),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: TicketView(
                    ticket: _ticket,
                    template: template,
                    marked: _marked,
                    called: calledSet,
                    showHints: true,
                    highlightRow: validRow,
                    onTapNumber: _won ? null : _tap,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (_won)
                GlassCard(
                  gradient: AppColors.goldGradient,
                  child: const Column(children: [
                    Text('🎉 KINH! 🎉',
                        style: TextStyle(
                            fontSize: 28, fontWeight: FontWeight.w900, color: Color(0xFF6A3B00))),
                    Text('Bạn đã chiến thắng ván luyện tập',
                        style: TextStyle(color: Color(0xFF6A3B00))),
                  ]),
                )
              else if (validRow >= 0)
                KinhButton(onPressed: _kinh),
              const SizedBox(height: 14),
              if (!_running && !_won && _called.isEmpty) ...[
                const Text('Tốc độ gọi số', style: TextStyle(color: AppColors.textDim)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: [5, 8, 10, 12]
                      .map((s) => ChoiceChip(
                            label: Text('$s giây'),
                            selected: _interval == s,
                            showCheckmark: false,
                            selectedColor: AppColors.primary,
                            labelStyle: TextStyle(
                                color: _interval == s ? Colors.white : AppColors.textDark,
                                fontWeight: FontWeight.w700),
                            onSelected: (_) => setState(() => _interval = s),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 14),
              ],
              Row(children: [
                Expanded(
                  child: GradientButton(
                    text: _won
                        ? 'VÁN MỚI'
                        : _running
                            ? 'TẠM DỪNG'
                            : (_called.isEmpty ? 'BẮT ĐẦU' : 'TIẾP TỤC'),
                    icon: _won
                        ? Icons.refresh
                        : _running
                            ? Icons.pause
                            : Icons.play_arrow,
                    onPressed: _won ? _reset : (_running ? _pause : _start),
                  ),
                ),
                if (!_won && !_running) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: GradientButton(
                      text: 'ĐỔI TỜ',
                      icon: Icons.shuffle,
                      gradient: AppColors.purpleGradient,
                      onPressed: _reset,
                    ),
                  ),
                ],
              ]),
            ],
          ),
        ),
      ),
    );
  }
}
