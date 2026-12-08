import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../models/room.dart';
import '../../services/chat_service.dart';
import '../../services/friend_service.dart';
import '../../services/game_service.dart';
import '../../services/presence_service.dart';
import '../../services/session.dart';
import '../../services/settings_service.dart';
import '../../widgets/ai_assistant.dart';
import '../../widgets/avatar.dart';
import '../../widgets/common.dart';
import '../chat/chat_list_screen.dart';
import '../friends/friends_screen.dart';
import '../game/lobby_screen.dart';
import '../game/room_screen.dart';
import '../moments/moments_screen.dart';
import '../profile/profile_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  int _index = 0;
  StreamSubscription? _inviteSub;
  final Set<String> _shownInvites = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    PresenceService.instance.start();
    WidgetsBinding.instance.addPostFrameCallback((_) => _listenInvites());
  }

  void _listenInvites() {
    final uid = context.read<Session>().user!.uid;
    _inviteSub = GameService.instance.watchMyInvites(uid).listen((list) {
      for (final inv in list) {
        if (_shownInvites.contains(inv.id)) continue;
        _shownInvites.add(inv.id);
        final age = DateTime.now().difference(inv.createdAt ?? DateTime.now());
        if (age.inMinutes > 10) {
          GameService.instance.deleteInvite(inv.id);
          continue;
        }
        _showInvite(inv);
      }
    });
  }

  Future<void> _showInvite(GameInvite inv) async {
    if (!mounted) return;
    TtsService.instance.speak('${inv.fromName} mời bạn vào chơi lô tô');
    final join = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Row(children: [
          UserAvatar(avatar: inv.fromAvatar, name: inv.fromName, size: 40),
          const SizedBox(width: 12),
          Expanded(child: Text(inv.fromName, style: const TextStyle(fontSize: 18))),
        ]),
        content: Text(
            'Mời bạn vào phòng lô tô #${inv.roomCode}\nMức cược: ${formatCoins(inv.bet)} xu'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Từ chối')),
          FilledButton.icon(
            onPressed: () => Navigator.pop(c, true),
            icon: const Icon(Icons.sports_esports),
            label: const Text('Vào chơi'),
          ),
        ],
      ),
    );
    await GameService.instance.deleteInvite(inv.id);
    if (join == true && mounted) {
      final me = context.read<Session>().user!;
      try {
        final id = await GameService.instance
            .joinByCode(inv.roomCode, me, SettingsService.instance.templateId);
        if (mounted) openRoom(context, id);
      } catch (e) {
        if (mounted) showSnack(context, e.toString().replaceFirst('Exception: ', ''), error: true);
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      PresenceService.instance.setOnline(true);
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.detached) {
      PresenceService.instance.setOnline(false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _inviteSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const pages = [
      LobbyScreen(),
      MomentsScreen(),
      ChatListScreen(),
      FriendsScreen(),
      ProfileScreen(),
    ];
    return Scaffold(
      extendBody: true,
      body: GradientBackground(
        child: Stack(children: [
          IndexedStack(index: _index, children: pages),
          const AiAssistantOverlay(),
        ]),
      ),
      bottomNavigationBar: _BottomBar(
        index: _index,
        onTap: (i) => setState(() => _index = i),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  const _BottomBar({required this.index, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        height: 66,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.09),
                blurRadius: 22,
                offset: const Offset(0, 6))
          ],
        ),
        child: Row(children: [
          _item(0, Icons.casino_rounded, 'Lô tô'),
          _item(1, Icons.camera_rounded, 'Khoảnh khắc'),
          StreamBuilder<int>(
            stream: ChatService.instance.watchTotalUnread(),
            builder: (_, s) => _item(2, Icons.chat_bubble_rounded, 'Tin nhắn', badge: s.data ?? 0),
          ),
          StreamBuilder(
            stream: FriendService.instance.watchIncoming(),
            builder: (_, s) => _item(3, Icons.people_alt_rounded, 'Bạn bè', badge: s.data?.length ?? 0),
          ),
          _item(4, Icons.person_rounded, 'Tôi'),
        ].map((w) => Expanded(child: w)).toList()),
      ),
    );
  }

  Widget _item(int i, IconData icon, String label, {int badge = 0}) {
    final selected = index == i;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => onTap(i),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Stack(clipBehavior: Clip.none, children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              gradient: selected ? AppColors.mainGradient : null,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, size: 22, color: selected ? Colors.white : AppColors.textDim),
          ),
          if (badge > 0)
            Positioned(
              right: 4,
              top: -4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                constraints: const BoxConstraints(minWidth: 18),
                decoration: BoxDecoration(
                  color: Colors.redAccent,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: Text(badge > 99 ? '99+' : '$badge',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 10, fontWeight: FontWeight.w800, color: Colors.white)),
              ),
            ),
        ]),
        const SizedBox(height: 3),
        Text(label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontSize: 10.5,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                color: selected ? AppColors.primary : AppColors.textDim)),
      ]),
    );
  }
}

void openRoom(BuildContext context, String roomId, {bool openInvite = false}) {
  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => RoomScreen(roomId: roomId, openInvite: openInvite)),
  );
}
