import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../models/ticket.dart';
import '../../services/auth_service.dart';
import '../../services/session.dart';
import '../../services/settings_service.dart';
import '../../services/user_service.dart';
import '../../widgets/common.dart';
import '../../widgets/ticket_view.dart';

/// Chọn mẫu giấy lô tô. Trả về templateId nếu được mở dạng chọn (pickMode).
class TemplatePickerScreen extends StatefulWidget {
  final bool pickMode;
  const TemplatePickerScreen({super.key, this.pickMode = false});

  @override
  State<TemplatePickerScreen> createState() => _TemplatePickerScreenState();
}

class _TemplatePickerScreenState extends State<TemplatePickerScreen> {
  // Mỗi mẫu giấy sinh 1 tờ số hoàn toàn khác nhau
  late final List<LotoTicket> _samples = () {
    final list = <LotoTicket>[];
    for (var i = 0; i < TicketTemplate.all.length; i++) {
      list.add(LotoTicket.generateUnique(list.map((e) => e.cells).toList()));
    }
    return list;
  }();

  Future<void> _select(TicketTemplate t, List<String> unlocked) async {
    final me = context.read<Session>().user!;
    final owned = t.price == 0 || unlocked.contains(t.id);
    if (!owned) {
      final ok = await confirmDialog(context, 'Mở khóa "${t.name}"',
          'Dùng ${formatCoins(t.price)} xu để mở khóa vĩnh viễn mẫu giấy này?\nSố dư: ${formatCoins(me.coins)} xu',
          ok: 'Mở khóa');
      if (!ok) return;
      try {
        await UserService.instance.unlockTemplate(t.id, t.price);
        if (mounted) showSnack(context, 'Đã mở khóa ${t.name} 🎉');
      } catch (e) {
        if (mounted) showSnack(context, AuthService.errorText(e), error: true);
        return;
      }
    }
    SettingsService.instance.setTemplate(t.id);
    if (widget.pickMode && mounted) Navigator.pop(context, t.id);
  }

  @override
  Widget build(BuildContext context) {
    final me = context.watch<Session>().user!;
    final selected = context.watch<SettingsService>().templateId;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mẫu giấy lô tô'),
        actions: [Padding(padding: const EdgeInsets.only(right: 12), child: CoinBadge(coins: me.coins))],
      ),
      body: StreamBuilder<List<String>>(
        stream: UserService.instance.watchUnlockedTemplates(me.uid),
        builder: (_, s) {
          final unlocked = s.data ?? [];
          return LayoutBuilder(builder: (context, c) {
            final cols = c.maxWidth > 900 ? 3 : (c.maxWidth > 560 ? 2 : 1);
            return GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                mainAxisSpacing: 18,
                crossAxisSpacing: 18,
                childAspectRatio: 0.92,
              ),
              itemCount: TicketTemplate.all.length,
              itemBuilder: (_, i) {
                final t = TicketTemplate.all[i];
                final owned = t.price == 0 || unlocked.contains(t.id);
                final sel = t.id == selected;
                return GestureDetector(
                  onTap: () => _select(t, unlocked),
                  child: Column(children: [
                    Expanded(
                      child: Stack(children: [
                        Positioned.fill(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                  color: sel ? AppColors.gold : Colors.transparent, width: 3),
                            ),
                            child: FittedBox(
                              fit: BoxFit.contain,
                              child: SizedBox(
                                  width: 360,
                                  child: TicketView(
                                      ticket: _samples[i],
                                      template: t,
                                      marked: _samples[i].rowNumbers(2).toSet())),
                            ),
                          ),
                        ),
                        if (!owned)
                          Positioned.fill(
                            child: Container(
                              margin: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: Colors.black54,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                                const Icon(Icons.lock_rounded, size: 40, color: AppColors.gold),
                                const SizedBox(height: 8),
                                Row(mainAxisSize: MainAxisSize.min, children: [
                                  const CoinIcon(size: 20),
                                  const SizedBox(width: 6),
                                  Text(formatCoins(t.price),
                                      style: const TextStyle(
                                          color: AppColors.gold,
                                          fontWeight: FontWeight.w900,
                                          fontSize: 18)),
                                ]),
                              ]),
                            ),
                          ),
                      ]),
                    ),
                    const SizedBox(height: 8),
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text('${t.emoji}  ${t.name}',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                      if (sel) ...[
                        const SizedBox(width: 6),
                        const Icon(Icons.check_circle, color: AppColors.gold, size: 18),
                      ],
                    ]),
                  ]),
                );
              },
            );
          });
        },
      ),
    );
  }
}
