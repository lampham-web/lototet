import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../services/settings_service.dart';
import '../../widgets/common.dart';
import '../../widgets/ticket_view.dart';

/// Bảng hiển thị số đang gọi + lịch sử các số gần nhất.
class CallerPanel extends StatelessWidget {
  final List<int> called;
  final VoidCallback onShowBoard;
  final Widget? trailing;

  const CallerPanel({
    super.key,
    required this.called,
    required this.onShowBoard,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final current = called.isEmpty ? null : called.last;
    final recent = called.reversed.skip(1).take(6).toList();
    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          NumberBall(number: current, size: 78),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      current == null ? 'Đang chờ gọi số...' : 'Số ${numberToVietnamese(current)}',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                    ),
                    const Spacer(),
                    Text(
                      '${called.length}/90',
                      style: const TextStyle(
                          color: AppColors.gold, fontWeight: FontWeight.w800, fontSize: 13),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (recent.isEmpty)
                  const Text('Các số đã gọi sẽ hiện ở đây',
                      style: TextStyle(color: AppColors.textDim, fontSize: 12))
                else
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: recent
                        .map((n) => Container(
                              width: 28,
                              height: 28,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.cardLight,
                              ),
                              child: Text('$n',
                                  style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textDark)),
                            ))
                        .toList(),
                  ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    InkWell(
                      onTap: onShowBoard,
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.cardLight,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.grid_on_rounded, size: 14, color: AppColors.secondary),
                          SizedBox(width: 4),
                          Text('Bảng 90 số', style: TextStyle(fontSize: 12)),
                        ]),
                      ),
                    ),
                    if (trailing != null) ...[const SizedBox(width: 8), trailing!],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Nút KINH nổi bật khi đủ 1 hàng 5 số.
class KinhButton extends StatelessWidget {
  final VoidCallback onPressed;
  final bool loading;
  const KinhButton({super.key, required this.onPressed, this.loading = false});

  @override
  Widget build(BuildContext context) {
    return GradientButton(
      text: '🎉 BÁO KINH NGAY! 🎉',
      gradient: AppColors.goldGradient,
      loading: loading,
      height: 58,
      onPressed: onPressed,
    );
  }
}

void showCalledBoard(BuildContext context, Set<int> called, int? current) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (c) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
                width: 40,
                height: 4,
                decoration:
                    BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(4))),
            const SizedBox(height: 12),
            Row(
              children: [
                const Text('Bảng 90 số',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                const Spacer(),
                Text('Đã gọi: ${called.length}/90',
                    style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.w800)),
              ],
            ),
            const SizedBox(height: 12),
            CalledBoard(called: called, current: current),
          ],
        ),
      ),
    ),
  );
}

void showGameSettings(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (c) => ChangeNotifierProvider.value(
      value: SettingsService.instance,
      child: Consumer<SettingsService>(
        builder: (_, s, _) => SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(c).size.height * 0.85),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                Center(
                  child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                          color: Colors.white24, borderRadius: BorderRadius.circular(4))),
                ),
                const SizedBox(height: 14),
                const Text('Cài đặt giọng đọc & nhạc xổ số',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: s.voiceEnabled,
                  activeThumbColor: AppColors.primary,
                  onChanged: s.setVoice,
                  title: const Text('Giọng đọc gọi số (Tiếng Việt)'),
                  subtitle: const Text('Rao số kèm tiếng trống lô tô rộn ràng',
                      style: TextStyle(color: AppColors.textDim, fontSize: 12)),
                ),
                if (s.voiceEnabled) ...[
                  const SizedBox(height: 4),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<String>(
                      showSelectedIcon: false,
                      style: SegmentedButton.styleFrom(
                        selectedBackgroundColor: AppColors.primary,
                        selectedForegroundColor: Colors.white,
                      ),
                      segments: const [
                        ButtonSegment(value: 'female', label: Text('👩 Giọng Nữ')),
                        ButtonSegment(value: 'male', label: Text('👨 Giọng Nam')),
                      ],
                      selected: {s.voiceGender},
                      onSelectionChanged: (v) => s.setGender(v.first),
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: s.musicEnabled,
                  activeThumbColor: AppColors.primary,
                  onChanged: s.setMusic,
                  title: const Text('Nhạc nền xổ số kịch tính 🎵'),
                  subtitle: const Text('Phát nhạc xổ số khi đang quay số trong phòng',
                      style: TextStyle(color: AppColors.textDim, fontSize: 12)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: s.fancyCall,
                  activeThumbColor: AppColors.primary,
                  onChanged: s.voiceEnabled ? s.setFancy : null,
                  title: const Text('Rao lô tô có vần điệu miền Tây'),
                  subtitle: const Text('Ví dụ: "Cờ ra con mấy... Sáu tám lộc phát!"',
                      style: TextStyle(color: AppColors.textDim, fontSize: 12)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: s.autoMark,
                  activeThumbColor: AppColors.primary,
                  onChanged: s.setAutoMark,
                  title: const Text('Tự động đánh dấu số'),
                  subtitle: const Text('Tự tô số trên vé khi số đó được gọi',
                      style: TextStyle(color: AppColors.textDim, fontSize: 12)),
                ),
                const SizedBox(height: 6),
                Row(children: [
                  const Text('Tốc độ đọc', style: TextStyle(color: AppColors.textDim)),
                  Expanded(
                    child: Slider(
                      value: s.speechRate,
                      min: 0.3,
                      max: 0.8,
                      activeColor: AppColors.primary,
                      onChanged: s.setRate,
                    ),
                  ),
                ]),
                Row(children: [
                  const Text('Cao độ giọng', style: TextStyle(color: AppColors.textDim)),
                  Expanded(
                    child: Slider(
                      value: s.pitch,
                      min: 0.7,
                      max: 1.4,
                      activeColor: AppColors.secondary,
                      onChanged: s.setPitch,
                    ),
                  ),
                ]),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () => TtsService.instance.callNumber(68),
                    icon: const Icon(Icons.volume_up_rounded),
                    label: const Text('Nghe thử giọng đọc'),
                  ),
                ),
              ],
            ),
            ),
          ),
        ),
      ),
    ),
  );
}
