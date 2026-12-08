import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../models/app_user.dart';
import '../../models/post.dart';
import '../../models/room.dart';
import '../../services/admin_service.dart';
import '../../services/auth_service.dart';
import '../../services/shop_service.dart';
import '../../widgets/avatar.dart';
import '../../widgets/common.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 7, vsync: this);
  String _userFilter = '';
  String _orderStatus = 'pending';
  String _reportStatus = 'open';
  String _ticketStatus = 'open';

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Widget _constrain(Widget child) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: child,
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(children: [
          Icon(Icons.admin_panel_settings_rounded, color: AppColors.primary),
          SizedBox(width: 8),
          Text('Quản trị Admin'),
        ]),
        actions: [
          IconButton(
            tooltip: 'Làm mới thống kê',
            onPressed: () => setState(() {}),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: [
            const Tab(icon: Icon(Icons.dashboard_rounded, size: 18), text: 'Tổng quan'),
            const Tab(icon: Icon(Icons.people_rounded, size: 18), text: 'Người dùng'),
            const Tab(icon: Icon(Icons.payments_rounded, size: 18), text: 'Đơn nạp xu'),
            StreamBuilder<List<ContentReport>>(
              stream: AdminService.instance.watchReports(status: 'open'),
              builder: (_, s) {
                final n = s.data?.length ?? 0;
                return Tab(
                  icon: Badge(
                    isLabelVisible: n > 0,
                    label: Text('$n'),
                    child: const Icon(Icons.flag_rounded, size: 18),
                  ),
                  text: 'Báo cáo',
                );
              },
            ),
            StreamBuilder<List<SupportTicket>>(
              stream: AdminService.instance.watchTickets(status: 'open'),
              builder: (_, s) {
                final n = s.data?.length ?? 0;
                return Tab(
                  icon: Badge(
                    isLabelVisible: n > 0,
                    label: Text('$n'),
                    child: const Icon(Icons.support_agent_rounded, size: 18),
                  ),
                  text: 'Hỗ trợ',
                );
              },
            ),
            const Tab(icon: Icon(Icons.casino_rounded, size: 18), text: 'Phòng chơi'),
            const Tab(icon: Icon(Icons.camera_alt_rounded, size: 18), text: 'Khoảnh khắc'),
          ],
        ),
      ),
      body: GradientBackground(
        child: TabBarView(
          controller: _tabs,
          children: [
            _constrain(_overviewTab()),
            _constrain(_usersTab()),
            _constrain(_ordersTab()),
            _constrain(_reportsTab()),
            _constrain(_ticketsTab()),
            _constrain(_roomsTab()),
            _constrain(_postsTab()),
          ],
        ),
      ),
    );
  }

  Widget _overviewTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        FutureBuilder<AdminStats>(
          future: AdminService.instance.stats(),
          builder: (_, s) {
            final st = s.data;
            Widget statCard(
              String title,
              String val,
              IconData icon,
              Color accent,
              int targetTab,
            ) =>
                GlassCard(
                  onTap: () => _tabs.animateTo(targetTab),
                  padding: const EdgeInsets.all(16),
                  child: Row(children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(icon, color: accent, size: 26),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(val,
                              style: TextStyle(
                                  fontSize: 26, fontWeight: FontWeight.w900, color: accent)),
                          Text(title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: AppColors.textDim,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: accent.withValues(alpha: 0.5)),
                  ]),
                );

            return LayoutBuilder(builder: (_, c) {
              final cols = c.maxWidth > 860 ? 3 : (c.maxWidth > 520 ? 2 : 1);
              return GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: cols,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: cols == 1 ? 3.4 : 2.3,
                children: [
                  statCard('Người dùng', '${st?.users ?? '-'}', Icons.people_rounded,
                      const Color(0xFF4F46E5), 1),
                  statCard('Đơn nạp chờ duyệt', '${st?.pendingOrders ?? '-'}',
                      Icons.payments_rounded, const Color(0xFFD97706), 2),
                  statCard('Báo cáo vi phạm', '${st?.openReports ?? '-'}', Icons.flag_rounded,
                      const Color(0xFFDC2626), 3),
                  statCard('Yêu cầu hỗ trợ', '${st?.openTickets ?? '-'}',
                      Icons.support_agent_rounded, const Color(0xFF0F766E), 4),
                  statCard('Phòng hiện có', '${st?.rooms ?? '-'}', Icons.casino_rounded,
                      const Color(0xFF0284C7), 5),
                  statCard('Khoảnh khắc', '${st?.posts ?? '-'}', Icons.camera_alt_rounded,
                      const Color(0xFF059669), 6),
                ],
              );
            });
          },
        ),
        const SectionTitle('Cấu hình tài khoản nhận nạp xu (VietQR)'),
        StreamBuilder<BankConfig>(
          stream: ShopService.instance.watchBank(),
          builder: (_, s) => _BankConfigForm(initial: s.data ?? BankConfig.fromMap(null)),
        ),
      ],
    );
  }

  Widget _usersTab() {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(14),
        child: TextField(
          decoration: const InputDecoration(
              hintText: 'Lọc theo tên, email hoặc SĐT...', prefixIcon: Icon(Icons.search)),
          onChanged: (v) => setState(() => _userFilter = v.trim().toLowerCase()),
        ),
      ),
      Expanded(
        child: StreamBuilder<List<AppUser>>(
          stream: AdminService.instance.watchUsers(),
          builder: (_, s) {
            var list = s.data ?? [];
            if (_userFilter.isNotEmpty) {
              list = list
                  .where((u) =>
                      u.displayName.toLowerCase().contains(_userFilter) ||
                      u.email.toLowerCase().contains(_userFilter) ||
                      u.phoneNumber.toLowerCase().contains(_userFilter))
                  .toList();
            }
            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 24),
              itemCount: list.length,
              itemBuilder: (_, i) {
                final u = list[i];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: GlassCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        UserAvatar(
                            avatar: u.avatar, name: u.displayName, size: 48, presenceUid: u.uid),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Wrap(spacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
                              Text(u.displayName,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800, fontSize: 15)),
                              if (u.isAdmin) _tag('ADMIN', AppColors.gold),
                              if (u.banned) _tag('ĐÃ KHÓA', Colors.redAccent),
                              if (u.isUnder18) _tag('DƯỚI 18T', const Color(0xFF0284C7)),
                            ]),
                            Text(
                                '${u.email}${u.phoneNumber.isNotEmpty ? ' • ${u.phoneNumber}' : ''}',
                                style: const TextStyle(color: AppColors.textDim, fontSize: 12.5)),
                            Text(
                                'Xu: ${formatCoins(u.coins)} • Thắng: ${u.gamesWon}/${u.gamesPlayed}',
                                style: const TextStyle(
                                    color: AppColors.gold,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800)),
                          ]),
                        ),
                      ]),
                      const SizedBox(height: 10),
                      Wrap(spacing: 8, runSpacing: 6, children: [
                        OutlinedButton.icon(
                          onPressed: () => _editCoins(u),
                          icon: const Icon(Icons.monetization_on_outlined, size: 16),
                          label: const Text('Sửa xu'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => AdminService.instance.setBanned(u.uid, !u.banned),
                          icon: Icon(u.banned ? Icons.lock_open : Icons.block, size: 16),
                          label: Text(u.banned ? 'Mở khóa' : 'Khóa TK'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () =>
                              AdminService.instance.setRole(u.uid, u.isAdmin ? 'user' : 'admin'),
                          icon: const Icon(Icons.security, size: 16),
                          label: Text(u.isAdmin ? 'Hạ quyền' : 'Lên Admin'),
                        ),
                        IconButton(
                          tooltip: 'Xóa dữ liệu người dùng',
                          icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                          onPressed: () async {
                            final ok = await confirmDialog(
                                context, 'Xóa tài khoản?', 'Xóa hồ sơ của ${u.displayName}?',
                                ok: 'Xóa', danger: true);
                            if (ok) await AdminService.instance.deleteUserData(u.uid);
                          },
                        ),
                      ]),
                    ]),
                  ),
                );
              },
            );
          },
        ),
      ),
    ]);
  }

  Widget _tag(String label, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.5)),
        ),
        child: Text(label,
            style: TextStyle(color: color, fontSize: 10.5, fontWeight: FontWeight.w900)),
      );

  Future<void> _editCoins(AppUser u) async {
    final ctrl = TextEditingController(text: '${u.coins}');
    final action = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Xu của ${u.displayName}'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(labelText: 'Số xu'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Hủy')),
          OutlinedButton(onPressed: () => Navigator.pop(c, 'add'), child: const Text('Cộng thêm')),
          FilledButton(onPressed: () => Navigator.pop(c, 'set'), child: const Text('Đặt số xu')),
        ],
      ),
    );
    final v = int.tryParse(ctrl.text);
    if (action == null || v == null) return;
    if (action == 'add') {
      await AdminService.instance.addCoins(u.uid, v);
    } else {
      await AdminService.instance.setCoins(u.uid, v);
    }
    if (mounted) showSnack(context, 'Đã cập nhật xu cho ${u.displayName}');
  }

  Widget _ordersTab() {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 4),
        child: SegmentedButton<String>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: 'pending', label: Text('Chờ duyệt')),
            ButtonSegment(value: 'approved', label: Text('Đã duyệt')),
            ButtonSegment(value: 'rejected', label: Text('Từ chối')),
          ],
          selected: {_orderStatus},
          onSelectionChanged: (v) => setState(() => _orderStatus = v.first),
        ),
      ),
      Expanded(
        child: StreamBuilder<List<CoinOrder>>(
          stream: AdminService.instance.watchOrders(_orderStatus),
          builder: (_, s) {
            final list = s.data ?? [];
            if (list.isEmpty) {
              return const EmptyState(
                  icon: Icons.check_circle_outline, title: 'Không có đơn nạp nào');
            }
            return ListView.builder(
              padding: const EdgeInsets.all(14),
              itemCount: list.length,
              itemBuilder: (_, i) {
                final o = list[i];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: GlassCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Expanded(
                          child: Text('${o.userName} (${o.userEmail})',
                              style: const TextStyle(fontWeight: FontWeight.w800)),
                        ),
                        Text(timeAgo(o.createdAt),
                            style: const TextStyle(color: AppColors.textDim, fontSize: 12)),
                      ]),
                      const SizedBox(height: 6),
                      Text('+${formatCoins(o.coins)} xu  •  ${formatVnd(o.price)}',
                          style: const TextStyle(
                              color: AppColors.gold,
                              fontWeight: FontWeight.w900,
                              fontSize: 16)),
                      Text('Nội dung CK: ${o.code}',
                          style: const TextStyle(color: AppColors.textDim)),
                      if (_orderStatus == 'pending') ...[
                        const SizedBox(height: 10),
                        Row(children: [
                          Expanded(
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(backgroundColor: AppColors.online),
                              onPressed: () async {
                                try {
                                  await AdminService.instance.approveOrder(o);
                                  if (mounted) showSnack(context, 'Đã duyệt và cộng xu!');
                                } catch (e) {
                                  if (mounted) {
                                    showSnack(context, AuthService.errorText(e), error: true);
                                  }
                                }
                              },
                              icon: const Icon(Icons.check, color: Colors.white),
                              label: const Text('Duyệt & cộng xu',
                                  style: TextStyle(
                                      color: Colors.white, fontWeight: FontWeight.w800)),
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: () => AdminService.instance.rejectOrder(o),
                            child: const Text('Từ chối',
                                style: TextStyle(color: Colors.redAccent)),
                          ),
                        ]),
                      ],
                    ]),
                  ),
                );
              },
            );
          },
        ),
      ),
    ]);
  }

  Widget _reportsTab() {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 4),
        child: SegmentedButton<String>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: 'open', label: Text('Chưa xử lý')),
            ButtonSegment(value: 'resolved', label: Text('Đã xử lý')),
          ],
          selected: {_reportStatus},
          onSelectionChanged: (v) => setState(() => _reportStatus = v.first),
        ),
      ),
      Expanded(
        child: StreamBuilder<List<ContentReport>>(
          stream: AdminService.instance.watchReports(status: _reportStatus),
          builder: (_, s) {
            final list = s.data ?? [];
            if (list.isEmpty) {
              return const EmptyState(
                icon: Icons.verified_outlined,
                title: 'Không có báo cáo vi phạm nào',
                subtitle: 'Khi người dùng bấm nút Báo cáo (🚩) trên Khoảnh khắc, báo cáo sẽ hiện ngay tại đây.',
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.all(14),
              itemCount: list.length,
              itemBuilder: (_, i) {
                final r = list[i];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: GlassCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        _tag(r.reason, const Color(0xFFDC2626)),
                        const Spacer(),
                        Text(timeAgo(r.createdAt),
                            style: const TextStyle(color: AppColors.textDim, fontSize: 12)),
                      ]),
                      const SizedBox(height: 8),
                      Text('Bài đăng của: ${r.postAuthorName}',
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                      Text(
                        r.postCaption.isEmpty
                            ? '(Bài đăng hình ảnh không có chú thích)'
                            : 'Nội dung: "${r.postCaption}"',
                        style: const TextStyle(color: AppColors.textDim),
                      ),
                      const SizedBox(height: 4),
                      Text('Người báo cáo: ${r.reporterName}',
                          style: const TextStyle(fontSize: 12, color: AppColors.textDim)),
                      if (_reportStatus == 'open') ...[
                        const SizedBox(height: 12),
                        Row(children: [
                          Expanded(
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
                              onPressed: () async {
                                await AdminService.instance.deleteReportedPost(r);
                                if (mounted) {
                                  showSnack(context, 'Đã xóa bài vi phạm và đóng báo cáo!');
                                }
                              },
                              icon: const Icon(Icons.delete_forever_rounded),
                              label: const Text('Xóa bài vi phạm'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: () async {
                              await AdminService.instance.resolveReport(r.id);
                              if (mounted) showSnack(context, 'Đã bỏ qua báo cáo');
                            },
                            child: const Text('Bỏ qua'),
                          ),
                        ]),
                      ],
                    ]),
                  ),
                );
              },
            );
          },
        ),
      ),
    ]);
  }

  Widget _ticketsTab() {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 4),
        child: SegmentedButton<String>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: 'open', label: Text('Đang chờ')),
            ButtonSegment(value: 'resolved', label: Text('Đã hỗ trợ')),
          ],
          selected: {_ticketStatus},
          onSelectionChanged: (v) => setState(() => _ticketStatus = v.first),
        ),
      ),
      Expanded(
        child: StreamBuilder<List<SupportTicket>>(
          stream: AdminService.instance.watchTickets(status: _ticketStatus),
          builder: (_, s) {
            final list = s.data ?? [];
            if (list.isEmpty) {
              return const EmptyState(
                icon: Icons.support_agent_rounded,
                title: 'Không có yêu cầu hỗ trợ nào',
                subtitle: 'Các sự cố người dùng gửi từ bong bóng AI sẽ hiển thị tại đây.',
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.all(14),
              itemCount: list.length,
              itemBuilder: (_, i) {
                final t = list[i];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: GlassCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Expanded(
                          child: Text(t.title,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 15,
                                  color: AppColors.primary)),
                        ),
                        Text(timeAgo(t.createdAt),
                            style: const TextStyle(color: AppColors.textDim, fontSize: 12)),
                      ]),
                      const SizedBox(height: 6),
                      Text(t.message),
                      const SizedBox(height: 6),
                      Text('Từ: ${t.userName} (${t.userEmail})',
                          style: const TextStyle(fontSize: 12, color: AppColors.textDim)),
                      if (_ticketStatus == 'open') ...[
                        const SizedBox(height: 10),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(backgroundColor: AppColors.online),
                          onPressed: () async {
                            await AdminService.instance.resolveTicket(t.id);
                            if (mounted) showSnack(context, 'Đã đánh dấu hỗ trợ xong!');
                          },
                          icon: const Icon(Icons.check, color: Colors.white),
                          label: const Text('Đánh dấu đã xử lý',
                              style: TextStyle(color: Colors.white)),
                        ),
                      ],
                    ]),
                  ),
                );
              },
            );
          },
        ),
      ),
    ]);
  }

  Widget _roomsTab() {
    return StreamBuilder<List<Room>>(
      stream: AdminService.instance.watchRooms(),
      builder: (_, s) {
        final list = s.data ?? [];
        if (list.isEmpty) {
          return const EmptyState(icon: Icons.meeting_room_outlined, title: 'Không có phòng nào');
        }
        return ListView.builder(
          padding: const EdgeInsets.all(14),
          itemCount: list.length,
          itemBuilder: (_, i) {
            final r = list[i];
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GlassCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Phòng #${r.code} • ${r.status.toUpperCase()}',
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                      Text(
                          '${r.playerIds.length}/${r.maxPlayers} người • Cược ${formatCoins(r.bet)} • Hũ ${formatCoins(r.pot)}',
                          style: const TextStyle(color: AppColors.textDim, fontSize: 12)),
                    ]),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                    onPressed: () => AdminService.instance.deleteRoom(r.id),
                  ),
                ]),
              ),
            );
          },
        );
      },
    );
  }

  Widget _postsTab() {
    return StreamBuilder<List<Post>>(
      stream: AdminService.instance.watchPosts(),
      builder: (_, s) {
        final list = s.data ?? [];
        if (list.isEmpty) {
          return const EmptyState(icon: Icons.camera_alt_outlined, title: 'Không có bài đăng nào');
        }
        return ListView.builder(
          padding: const EdgeInsets.all(14),
          itemCount: list.length,
          itemBuilder: (_, i) {
            final p = list[i];
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GlassCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(p.authorName, style: const TextStyle(fontWeight: FontWeight.w800)),
                      Text(
                          p.caption.isEmpty ? '(Bài đăng hình ảnh)' : p.caption,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: AppColors.textDim, fontSize: 12.5)),
                      Text(
                          '${p.reactions.length} cảm xúc • ${p.commentCount} bình luận • ${timeAgo(p.createdAt)}',
                          style: const TextStyle(color: AppColors.textDim, fontSize: 11)),
                    ]),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                    onPressed: () => AdminService.instance.deletePost(p.id),
                  ),
                ]),
              ),
            );
          },
        );
      },
    );
  }
}

class _BankConfigForm extends StatefulWidget {
  final BankConfig initial;
  const _BankConfigForm({required this.initial});

  @override
  State<_BankConfigForm> createState() => _BankConfigFormState();
}

class _BankConfigFormState extends State<_BankConfigForm> {
  late final _bank = TextEditingController(text: widget.initial.bankId);
  late final _no = TextEditingController(text: widget.initial.accountNo);
  late final _name = TextEditingController(text: widget.initial.accountName);
  late final _note = TextEditingController(text: widget.initial.note);
  bool _saving = false;

  @override
  void dispose() {
    _bank.dispose();
    _no.dispose();
    _name.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(children: [
        TextField(
            controller: _bank,
            decoration: const InputDecoration(labelText: 'Mã ngân hàng (VD: MB, VCB, TCB, ACB)')),
        const SizedBox(height: 10),
        TextField(controller: _no, decoration: const InputDecoration(labelText: 'Số tài khoản')),
        const SizedBox(height: 10),
        TextField(controller: _name, decoration: const InputDecoration(labelText: 'Tên chủ TK')),
        const SizedBox(height: 10),
        TextField(
            controller: _note,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Ghi chú hiển thị cho người nạp')),
        const SizedBox(height: 14),
        GradientButton(
          text: 'LƯU CẤU HÌNH',
          loading: _saving,
          onPressed: () async {
            setState(() => _saving = true);
            try {
              await AdminService.instance.saveBank({
                'bankId': _bank.text.trim().toUpperCase(),
                'accountNo': _no.text.trim(),
                'accountName': _name.text.trim().toUpperCase(),
                'note': _note.text.trim(),
              });
              if (context.mounted) showSnack(context, 'Đã lưu thông tin ngân hàng');
            } finally {
              if (mounted) setState(() => _saving = false);
            }
          },
        ),
      ]),
    );
  }
}
