import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../models/post.dart';
import '../../services/auth_service.dart';
import '../../services/session.dart';
import '../../services/shop_service.dart';
import '../../widgets/common.dart';

class ShopScreen extends StatelessWidget {
  const ShopScreen({super.key});

  Future<void> _buy(BuildContext context, CoinPackage pkg, BankConfig bank) async {
    final me = context.read<Session>().user!;
    try {
      final order = await ShopService.instance.createOrder(me, pkg);
      if (context.mounted) _showPaymentDialog(context, order, bank);
    } catch (e) {
      if (context.mounted) showSnack(context, AuthService.errorText(e), error: true);
    }
  }

  void _showPaymentDialog(BuildContext context, CoinOrder order, BankConfig bank) {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Thanh toán nạp xu'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.network(
                bank.qrUrl(order.price, order.code),
                height: 220,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const SizedBox(
                  height: 120,
                  child: Center(child: Icon(Icons.qr_code_2, size: 72, color: AppColors.textDim)),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text('+${formatCoins(order.coins)} xu',
                style: const TextStyle(
                    fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.gold)),
            Text('Số tiền: ${formatVnd(order.price)}',
                style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            GlassCard(
              padding: const EdgeInsets.all(10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Ngân hàng: ${bank.bankId}'),
                Text('STK: ${bank.accountNo}'),
                Text('Chủ TK: ${bank.accountName}'),
                Row(children: [
                  Expanded(
                    child: Text('Nội dung: ${order.code}',
                        style: const TextStyle(
                            color: AppColors.gold, fontWeight: FontWeight.w900)),
                  ),
                  IconButton(
                    icon: const Icon(Icons.copy, size: 18),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: order.code));
                      showSnack(c, 'Đã sao chép nội dung chuyển khoản');
                    },
                  ),
                ]),
              ]),
            ),
            const SizedBox(height: 8),
            Text(bank.note,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: AppColors.textDim)),
          ]),
        ),
        actions: [
          FilledButton(onPressed: () => Navigator.pop(c), child: const Text('Đã hiểu')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final me = context.watch<Session>().user!;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cửa hàng xu'),
        actions: [Padding(padding: const EdgeInsets.only(right: 12), child: CoinBadge(coins: me.coins))],
      ),
      body: GradientBackground(
        child: StreamBuilder<BankConfig>(
          stream: ShopService.instance.watchBank(),
          builder: (_, bs) {
            final bank = bs.data ?? BankConfig.fromMap(null);
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                GlassCard(
                  gradient: AppColors.goldGradient,
                  child: Row(children: [
                    const CoinIcon(size: 46),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('Số dư hiện tại', style: TextStyle(color: Color(0xFF6A3B00))),
                        Text('${formatCoins(me.coins)} xu',
                            style: const TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF6A3B00))),
                      ]),
                    ),
                  ]),
                ),
                const SectionTitle('Chọn gói nạp xu'),
                ...CoinPackage.all.map((pkg) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: GlassCard(
                        onTap: () => _buy(context, pkg, bank),
                        padding: const EdgeInsets.all(14),
                        child: Row(children: [
                          const CoinIcon(size: 36),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Row(children: [
                                Text('${formatCoins(pkg.coins)} xu',
                                    style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w900,
                                        color: AppColors.gold)),
                                if (pkg.hot) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding:
                                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                        gradient: AppColors.mainGradient,
                                        borderRadius: BorderRadius.circular(10)),
                                    child: const Text('HOT',
                                        style: TextStyle(
                                            fontSize: 10, fontWeight: FontWeight.w900)),
                                  ),
                                ],
                              ]),
                              Text(pkg.label,
                                  style:
                                      const TextStyle(color: AppColors.textDim, fontSize: 12.5)),
                            ]),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                                gradient: AppColors.mainGradient,
                                borderRadius: BorderRadius.circular(14)),
                            child: Text(formatVnd(pkg.price),
                                style: const TextStyle(fontWeight: FontWeight.w900)),
                          ),
                        ]),
                      ),
                    )),
                const SectionTitle('Lịch sử đơn nạp của bạn'),
                StreamBuilder<List<CoinOrder>>(
                  stream: ShopService.instance.watchMyOrders(),
                  builder: (_, os) {
                    final list = os.data ?? [];
                    if (list.isEmpty) {
                      return const GlassCard(
                        child: Text('Chưa có đơn nạp nào',
                            style: TextStyle(color: AppColors.textDim)),
                      );
                    }
                    return Column(
                      children: list
                          .map((o) => Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: GlassCard(
                                  onTap: o.status == 'pending'
                                      ? () => _showPaymentDialog(context, o, bank)
                                      : null,
                                  padding: const EdgeInsets.all(12),
                                  child: Row(children: [
                                    Expanded(
                                      child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text('+${formatCoins(o.coins)} xu (${o.code})',
                                                style:
                                                    const TextStyle(fontWeight: FontWeight.w800)),
                                            Text('${formatVnd(o.price)} • ${timeAgo(o.createdAt)}',
                                                style: const TextStyle(
                                                    color: AppColors.textDim, fontSize: 12)),
                                          ]),
                                    ),
                                    _statusChip(o.status),
                                    if (o.status == 'pending')
                                      IconButton(
                                        tooltip: 'Hủy đơn',
                                        icon: const Icon(Icons.close,
                                            size: 18, color: Colors.redAccent),
                                        onPressed: () async {
                                          final ok = await confirmDialog(
                                              context, 'Hủy đơn nạp?', 'Xóa đơn nạp ${o.code}?',
                                              ok: 'Hủy đơn', danger: true);
                                          if (ok) await ShopService.instance.cancelOrder(o.id);
                                        },
                                      ),
                                  ]),
                                ),
                              ))
                          .toList(),
                    );
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _statusChip(String status) {
    final (label, color) = switch (status) {
      'approved' => ('Đã duyệt', AppColors.online),
      'rejected' => ('Từ chối', Colors.redAccent),
      _ => ('Chờ duyệt', AppColors.secondary),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
          color: color.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color)),
      child: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 12)),
    );
  }
}
