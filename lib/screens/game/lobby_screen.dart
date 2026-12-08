import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../models/app_user.dart';
import '../../models/room.dart';
import '../../models/ticket.dart';
import '../../services/auth_service.dart';
import '../../services/friend_service.dart';
import '../../services/game_service.dart';
import '../../services/notification_service.dart';
import '../../services/playtime_service.dart';
import '../../services/presence_service.dart';
import '../../services/session.dart';
import '../../services/settings_service.dart';
import '../../services/user_service.dart';
import '../../widgets/avatar.dart';
import '../../widgets/common.dart';
import '../../widgets/ticket_view.dart';
import '../../widgets/user_tile.dart';
import '../friends/user_profile_screen.dart';
import '../home/main_shell.dart';
import '../home/notifications_screen.dart';
import '../hub/entertainment_hub_screen.dart';
import '../legal/policy_screen.dart';
import '../profile/shop_screen.dart';
import '../profile/verification_screen.dart';
import 'extras_screen.dart';
import 'template_picker_screen.dart';

class LobbyScreen extends StatefulWidget {
  const LobbyScreen({super.key});

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> {
  late final List<LotoTicket> _samples =
      List.generate(TicketTemplate.all.length, (_) => LotoTicket.generate());
  int _bet = AppConstants.betOptions.first;
  bool _busy = false;

  Future<void> _run(Future<String> Function(AppUser me) action, {bool invite = false}) async {
    if (PlaytimeService.instance.isLockedForUnder18) {
      showDialog(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Đã hết thời gian chơi hôm nay ⏰'),
          content: const Text(
              'Tài khoản dưới 18 tuổi được giới hạn tối đa 60 phút/trò chơi và 180 phút/ngày theo quy định bảo vệ sức khỏe. Hãy nghỉ ngơi và quay lại vào ngày mai nhé!'),
          actions: [FilledButton(onPressed: () => Navigator.pop(c), child: const Text('Đã hiểu'))],
        ),
      );
      return;
    }
    final me = context.read<Session>().user!;
    setState(() => _busy = true);
    try {
      final id = await action(me);
      if (mounted) openRoom(context, id, openInvite: invite);
    } catch (e) {
      if (mounted) {
        final msg = AuthService.errorText(e);
        showSnack(context, msg, error: true);
        if (msg.contains('xu')) _suggestShop();
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _suggestShop() {
    final me = context.read<Session>().user!;
    if (me.coins >= AppConstants.betOptions.first) return;
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Hết xu rồi! 😢'),
        content: const Text('Bạn không đủ xu để tham gia. Nạp thêm xu để tiếp tục chơi nhé!'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Để sau')),
          FilledButton(
            onPressed: () {
              Navigator.pop(c);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const ShopScreen()));
            },
            child: const Text('Nạp xu'),
          ),
        ],
      ),
    );
  }

  String get _template => SettingsService.instance.templateId;

  Future<void> _quickMatch() async {
    if (PlaytimeService.instance.isLockedForUnder18) {
      showDialog(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Đã hết thời gian chơi hôm nay ⏰'),
          content: const Text(
              'Tài khoản dưới 18 tuổi được giới hạn tối đa 60 phút/trò chơi và 180 phút/ngày theo quy định bảo vệ sức khỏe.'),
          actions: [FilledButton(onPressed: () => Navigator.pop(c), child: const Text('Đã hiểu'))],
        ),
      );
      return;
    }
    final me = context.read<Session>().user!;
    setState(() => _busy = true);
    String? roomId;
    try {
      roomId = await GameService.instance.quickMatch(me, _bet, _template);
    } catch (e) {
      if (mounted) {
        final msg = AuthService.errorText(e);
        showSnack(context, msg, error: true);
        if (msg.contains('xu')) _suggestShop();
      }
      if (mounted) setState(() => _busy = false);
      return;
    }
    if (mounted) setState(() => _busy = false);
    if (!mounted) return;

    // Hiện màn hình tìm ghép người chơi trực tuyến; tự động vào phòng ngay khi có >= 2 người!
    final matched = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _QuickMatchDialog(roomId: roomId!, bet: _bet, myUid: me.uid),
    );
    if (matched == true && mounted) {
      openRoom(context, roomId);
    } else {
      await GameService.instance.leave(roomId, me.uid);
    }
  }

  Future<void> _joinCode() async {
    final ctrl = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Nhập mã phòng'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          maxLength: 8,
          textAlign: TextAlign.center,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          style: const TextStyle(fontSize: 28, letterSpacing: 8, fontWeight: FontWeight.w900),
          decoration: const InputDecoration(hintText: '000000', counterText: ''),
          onSubmitted: (v) => Navigator.pop(c, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Hủy')),
          FilledButton(onPressed: () => Navigator.pop(c, ctrl.text), child: const Text('Vào phòng')),
        ],
      ),
    );
    if (code == null || code.trim().length < 4) return;
    _run((me) => GameService.instance.joinByCode(code, me, _template));
  }

  Future<void> _createRoom({bool friends = false}) async {
    final cfg = await showModalBottomSheet<_RoomConfig>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _CreateRoomSheet(friendsMode: friends),
    );
    if (cfg == null) return;
    _run(
      (me) => GameService.instance.createRoom(
        me: me,
        bet: cfg.bet,
        isPublic: cfg.isPublic,
        maxPlayers: cfg.maxPlayers,
        callInterval: cfg.interval,
        templateId: _template,
      ),
      invite: friends,
    );
  }

  @override
  Widget build(BuildContext context) {
    final me = context.watch<Session>().user!;
    final settings = context.watch<SettingsService>();
    final playtime = context.watch<PlaytimeService>();
    return SafeArea(
      bottom: false,
      child: Stack(children: [
        CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _header(me)),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
              sliver: SliverList.list(children: [
                _complianceBanner(me, playtime),
                const SizedBox(height: 10),
                _quickMatchCard(me),
                const SizedBox(height: 14),
                _modesGrid(),
                const SizedBox(height: 12),
                _extrasStrip(),
                SectionTitle('Bạn bè đang online',
                    trailing: Text('Mời chơi', style: TextStyle(color: AppColors.textDim.withValues(alpha: 0.8)))),
                _onlineFriends(),
                SectionTitle('Mẫu giấy lô tô',
                    trailing: TextButton(
                        onPressed: () => Navigator.push(context,
                            MaterialPageRoute(builder: (_) => const TemplatePickerScreen())),
                        child: const Text('Xem tất cả'))),
                _templates(settings.templateId),
                const SectionTitle('Phòng đang chờ người chơi'),
                _publicRooms(),
              ]),
            ),
          ],
        ),
        if (_busy)
          Positioned.fill(
            child: Container(
              color: Colors.black54,
              child: const Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  CircularProgressIndicator(color: AppColors.secondary),
                  SizedBox(height: 14),
                  Text('Đang kết nối phòng...'),
                ]),
              ),
            ),
          ),
      ]),
    );
  }

  Widget _header(AppUser me) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: Row(children: [
          UserAvatar(avatar: me.avatar, name: me.displayName, size: 46, ring: true),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Xin chào 👋', style: TextStyle(color: AppColors.textDim, fontSize: 13)),
              Row(mainAxisSize: MainAxisSize.min, children: [
                Flexible(
                  child: Text(me.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                ),
                if (me.isAdmin) const AdminVerifiedBadge(size: 19),
              ]),
            ]),
          ),
          CoinBadge(
            coins: me.coins,
            onTap: () =>
                Navigator.push(context, MaterialPageRoute(builder: (_) => const ShopScreen())),
          ),
          const SizedBox(width: 8),
          StreamBuilder<int>(
            stream: NotificationService.instance.watchUnreadCount(),
            builder: (_, s) {
              final n = s.data ?? 0;
              return Stack(clipBehavior: Clip.none, children: [
                Material(
                  color: Colors.white,
                  shape: const CircleBorder(side: BorderSide(color: AppColors.border)),
                  child: IconButton(
                    tooltip: 'Thông báo',
                    onPressed: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => const NotificationsScreen())),
                    icon: const Icon(Icons.notifications_none_rounded,
                        color: AppColors.textDark),
                  ),
                ),
                if (n > 0)
                  Positioned(
                    right: 2,
                    top: 2,
                    child: IgnorePointer(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        constraints: const BoxConstraints(minWidth: 18),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDC2626),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                        child: Text(n > 99 ? '99+' : '$n',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900)),
                      ),
                    ),
                  ),
              ]);
            },
          ),
        ]),
      );

  Widget _complianceBanner(AppUser me, PlaytimeService pt) => Column(children: [
        GestureDetector(
          onTap: () =>
              Navigator.push(context, MaterialPageRoute(builder: (_) => const PolicyScreen())),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7ED),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFFED7AA)),
            ),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                    color: const Color(0xFFDC2626), borderRadius: BorderRadius.circular(8)),
                child: const Text('12+',
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w900, fontSize: 11)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  me.isUnder18
                      ? 'Dưới 18 tuổi • Còn lại: ${pt.remainingFormatted} / 60 phút hôm nay. Chơi quá 180 phút/ngày có hại cho sức khỏe.'
                      : 'Chơi quá 180 phút một ngày sẽ ảnh hưởng xấu đến sức khỏe. (Đã chơi: ${pt.playedMinutesToday} phút)',
                  style: const TextStyle(
                      fontSize: 11.5, color: Color(0xFF9A3412), fontWeight: FontWeight.w600),
                ),
              ),
            ]),
          ),
        ),
        if (!me.phoneVerified) ...[
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => const VerificationScreen())),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFBFDBFE)),
              ),
              child: const Row(children: [
                Icon(Icons.verified_user_outlined, color: Color(0xFF2563EB), size: 18),
                SizedBox(width: 8),
                Expanded(
                  child: Text('Vui lòng xác thực Số điện thoại di động Việt Nam theo quy định.',
                      style: TextStyle(
                          fontSize: 12, color: Color(0xFF1E40AF), fontWeight: FontWeight.w700)),
                ),
                Text('Xác thực →',
                    style: TextStyle(
                        fontSize: 12, color: Color(0xFF2563EB), fontWeight: FontWeight.w900)),
              ]),
            ),
          ),
        ],
      ]);

  Widget _quickMatchCard(AppUser me) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              colors: [Color(0xFF0F766E), Color(0xFF0D9488), Color(0xFF0284C7)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(26),
          boxShadow: [
            BoxShadow(
                color: const Color(0xFF0F766E).withValues(alpha: 0.28),
                blurRadius: 22,
                offset: const Offset(0, 10))
          ],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('TÌM TRẬN NHANH',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1)),
                SizedBox(height: 4),
                Text('Ghép ngẫu nhiên với người chơi trực tuyến',
                    style: TextStyle(color: Colors.white70, fontSize: 13)),
              ]),
            ),
            const NumberBall(number: 68, size: 64),
          ]),
          const SizedBox(height: 14),
          const Text('Mức cược', style: TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 6),
          SizedBox(
            height: 38,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: AppConstants.betOptions.map((b) {
                final sel = b == _bet;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => setState(() => _bet = b),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: sel ? Colors.white : Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: sel ? Colors.white : Colors.white.withValues(alpha: 0.35)),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        formatCoins(b),
                        style: TextStyle(
                            color: sel ? const Color(0xFF0F766E) : Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 14),
          GradientButton(
            text: 'CHƠI NGAY',
            icon: Icons.play_arrow_rounded,
            gradient: AppColors.goldGradient,
            onPressed: me.coins >= _bet ? _quickMatch : _suggestShop,
          ),
        ]),
      );

  Widget _modesGrid() {
    Widget tile(String title, String sub, IconData icon, Gradient g, VoidCallback onTap) =>
        GlassCard(
          onTap: onTap,
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(gradient: g, borderRadius: BorderRadius.circular(14)),
              child: Icon(icon, color: Colors.white),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
                Text(sub,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11.5, color: AppColors.textDim)),
              ]),
            ),
          ]),
        );
    return Column(children: [
      Row(children: [
        Expanded(child: tile('Tạo phòng', 'Phòng riêng', Icons.add_home_rounded, AppColors.purpleGradient, _createRoom)),
        const SizedBox(width: 12),
        Expanded(child: tile('Mã phòng', 'Nhập mã vào', Icons.pin_rounded, AppColors.blueGradient, _joinCode)),
      ]),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(
            child: tile('Với bạn bè', 'Mời bạn chơi', Icons.groups_rounded, AppColors.mainGradient,
                () => _createRoom(friends: true))),
        const SizedBox(width: 12),
        Expanded(
            child: tile('Trò chơi khác', 'Mini-game, Truyện, Nhạc', Icons.sports_esports_rounded,
                AppColors.greenGradient,
                () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => const EntertainmentHubScreen())))),
      ]),
    ]);
  }

  Widget _extrasStrip() {
    Widget pill(String title, IconData icon, Color color, VoidCallback onTap) => Expanded(
          child: GlassCard(
            onTap: onTap,
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            child: Column(children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(height: 4),
              Text(title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
            ]),
          ),
        );
    return Row(children: [
      pill('Điểm danh', Icons.card_giftcard_rounded, const Color(0xFFEA580C), () async {
        try {
          final reward = await UserService.instance.dailyCheckIn();
          if (mounted) showSnack(context, '🎁 Điểm danh thành công! +${formatCoins(reward)} xu');
        } catch (e) {
          if (mounted) showSnack(context, AuthService.errorText(e), error: true);
        }
      }),
      const SizedBox(width: 10),
      pill(
          'Vòng quay',
          Icons.casino_rounded,
          AppColors.primary,
          () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => const LuckyWheelScreen()))),
      const SizedBox(width: 10),
      pill(
          'Xếp hạng',
          Icons.emoji_events_rounded,
          const Color(0xFFD97706),
          () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => const LeaderboardScreen()))),
    ]);
  }

  Widget _onlineFriends() {
    return StreamBuilder<List<String>>(
      stream: FriendService.instance.watchFriendIds(),
      builder: (_, fs) {
        final friends = fs.data ?? [];
        return StreamBuilder<Set<String>>(
          stream: PresenceService.instance.watchOnlineUsers(),
          builder: (_, os) {
            final online = friends.where((f) => (os.data ?? {}).contains(f)).toList();
            if (online.isEmpty) {
              return GlassCard(
                child: Row(children: [
                  const Icon(Icons.wifi_tethering_off, color: AppColors.textDim),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                        friends.isEmpty
                            ? 'Bạn chưa có bạn bè. Vào tab Bạn bè để tìm và kết bạn nhé!'
                            : 'Chưa có bạn bè nào đang online',
                        style: const TextStyle(color: AppColors.textDim)),
                  ),
                ]),
              );
            }
            return SizedBox(
              height: 92,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: online.length,
                separatorBuilder: (_, _) => const SizedBox(width: 14),
                itemBuilder: (_, i) => UserLoader(
                  uid: online[i],
                  placeholder: const SizedBox(width: 64),
                  builder: (c, u) => GestureDetector(
                    onTap: () => Navigator.push(
                        c, MaterialPageRoute(builder: (_) => UserProfileScreen(uid: u.uid))),
                    child: SizedBox(
                      width: 66,
                      child: Column(children: [
                        UserAvatar(avatar: u.avatar, name: u.displayName, size: 58, presenceUid: u.uid),
                        const SizedBox(height: 6),
                        Text(u.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12)),
                      ]),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _templates(String selected) {
    return SizedBox(
      height: 130,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: TicketTemplate.all.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (_, i) {
          final t = TicketTemplate.all[i];
          final sel = t.id == selected;
          return GestureDetector(
            onTap: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => const TemplatePickerScreen())),
            child: Container(
              width: 120,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: sel ? AppColors.gold : Colors.transparent, width: 2.5),
              ),
              child: Stack(children: [
                IgnorePointer(
                  child: FittedBox(
                    fit: BoxFit.cover,
                    child: SizedBox(width: 300, child: TicketView(ticket: _samples[i], template: t)),
                  ),
                ),
                if (sel)
                  const Positioned(
                      right: 4, top: 4, child: Icon(Icons.check_circle, color: AppColors.gold)),
              ]),
            ),
          );
        },
      ),
    );
  }

  Widget _publicRooms() {
    return StreamBuilder<List<Room>>(
      stream: GameService.instance.watchPublicRooms(),
      builder: (_, s) {
        final rooms = s.data ?? [];
        if (rooms.isEmpty) {
          return const GlassCard(
            child: Text('Chưa có phòng công khai nào. Hãy bấm "Chơi ngay" để tạo phòng mới!',
                style: TextStyle(color: AppColors.textDim)),
          );
        }
        return Column(
          children: rooms
              .map((r) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: GlassCard(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      onTap: () => _run((me) => GameService.instance.joinRoom(r.id, me, _template)),
                      child: Row(children: [
                        Container(
                          width: 46,
                          height: 46,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                              gradient: AppColors.purpleGradient,
                              borderRadius: BorderRadius.circular(14)),
                          child: const Icon(Icons.meeting_room_rounded),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('Phòng #${r.code}',
                                style: const TextStyle(fontWeight: FontWeight.w800)),
                            Text('${r.playerIds.length}/${r.maxPlayers} người • ${r.callInterval}s/số',
                                style: const TextStyle(color: AppColors.textDim, fontSize: 12)),
                          ]),
                        ),
                        const CoinIcon(size: 18),
                        const SizedBox(width: 4),
                        Text(formatCoins(r.bet),
                            style: const TextStyle(
                                color: AppColors.gold, fontWeight: FontWeight.w800)),
                        const Icon(Icons.chevron_right, color: AppColors.textDim),
                      ]),
                    ),
                  ))
              .toList(),
        );
      },
    );
  }
}

class _RoomConfig {
  final int bet, maxPlayers, interval;
  final bool isPublic;
  _RoomConfig(this.bet, this.maxPlayers, this.interval, this.isPublic);
}

/// Hộp thoại tìm ghép trận nhanh với người chơi trực tuyến khác.
class _QuickMatchDialog extends StatefulWidget {
  final String roomId;
  final int bet;
  final String myUid;
  const _QuickMatchDialog({required this.roomId, required this.bet, required this.myUid});

  @override
  State<_QuickMatchDialog> createState() => _QuickMatchDialogState();
}

class _QuickMatchDialogState extends State<_QuickMatchDialog> {
  bool _popped = false;

  void _enterRoom() {
    if (_popped) return;
    _popped = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.pop(context, true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Room?>(
      stream: GameService.instance.watchRoom(widget.roomId),
      builder: (context, s) {
        final room = s.data;
        final count = room?.playerIds.length ?? 1;
        if (room != null && (count >= AppConstants.minPlayersToStart || room.isPlaying)) {
          _enterRoom();
        }
        return AlertDialog(
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(height: 8),
            Container(
              width: 72,
              height: 72,
              decoration:
                  const BoxDecoration(shape: BoxShape.circle, gradient: AppColors.mainGradient),
              child: const Padding(
                padding: EdgeInsets.all(18),
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3.5),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              count >= AppConstants.minPlayersToStart
                  ? '🎉 Đã tìm thấy người chơi!'
                  : 'Đang tìm người chơi trực tuyến...',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            Text(
              'Mức cược: ${formatCoins(widget.bet)} xu • Đã ghép: $count người',
              style: const TextStyle(color: AppColors.textDim, fontSize: 13),
            ),
            const SizedBox(height: 8),
            const Text(
              'Khi có người chơi khác cũng bấm Chơi Nhanh cùng mức cược, hệ thống sẽ tự ghép vào chung phòng ngay lập tức!',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textDim, fontSize: 12),
            ),
          ]),
          actions: [
            TextButton(
              onPressed: () {
                if (!_popped) {
                  _popped = true;
                  Navigator.pop(context, false);
                }
              },
              child: const Text('Hủy tìm', style: TextStyle(color: Colors.redAccent)),
            ),
            FilledButton(
              onPressed: _enterRoom,
              child: const Text('Vào phòng chờ'),
            ),
          ],
        );
      },
    );
  }
}

class _CreateRoomSheet extends StatefulWidget {
  final bool friendsMode;
  const _CreateRoomSheet({this.friendsMode = false});

  @override
  State<_CreateRoomSheet> createState() => _CreateRoomSheetState();
}

class _CreateRoomSheetState extends State<_CreateRoomSheet> {
  int _bet = AppConstants.betOptions.first;
  double _max = 8;
  int _interval = 10;
  late bool _public = !widget.friendsMode;

  Widget _chips<T>(List<T> values, T selected, String Function(T) label, ValueChanged<T> onSel) =>
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: values
            .map((v) => ChoiceChip(
                  label: Text(label(v)),
                  selected: v == selected,
                  onSelected: (_) => onSel(v),
                  selectedColor: AppColors.primary,
                  labelStyle: TextStyle(
                      color: v == selected ? Colors.white : AppColors.textDark,
                      fontWeight: FontWeight.w700),
                  showCheckmark: false,
                ))
            .toList(),
      );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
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
            const SizedBox(height: 16),
            Text(widget.friendsMode ? 'Chơi cùng bạn bè' : 'Tạo phòng mới',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
            const SizedBox(height: 18),
            const Text('Mức cược (xu)', style: TextStyle(color: AppColors.textDim)),
            const SizedBox(height: 8),
            _chips<int>(AppConstants.betOptions, _bet, formatCoins, (v) => setState(() => _bet = v)),
            const SizedBox(height: 18),
            Text('Số người tối đa: ${_max.round()}', style: const TextStyle(color: AppColors.textDim)),
            Slider(
              value: _max,
              min: 2,
              max: AppConstants.maxPlayersLimit.toDouble(),
              divisions: AppConstants.maxPlayersLimit - 2,
              activeColor: AppColors.primary,
              onChanged: (v) => setState(() => _max = v),
            ),
            const Text('Tốc độ gọi số', style: TextStyle(color: AppColors.textDim)),
            const SizedBox(height: 8),
            _chips<int>(AppConstants.callIntervals, _interval, (v) => '$v giây',
                (v) => setState(() => _interval = v)),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _public,
              activeThumbColor: AppColors.primary,
              onChanged: (v) => setState(() => _public = v),
              title: const Text('Phòng công khai'),
              subtitle: const Text('Người lạ có thể tìm thấy và vào phòng',
                  style: TextStyle(color: AppColors.textDim, fontSize: 12)),
            ),
            const SizedBox(height: 10),
            GradientButton(
              text: widget.friendsMode ? 'TẠO PHÒNG & MỜI BẠN' : 'TẠO PHÒNG',
              icon: Icons.check_rounded,
              onPressed: () => Navigator.pop(
                  context, _RoomConfig(_bet, _max.round(), _interval, _public)),
            ),
          ],
        ),
      ),
    );
  }
}
