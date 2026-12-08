import 'dart:async';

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
import '../../services/presence_service.dart';
import '../../services/session.dart';
import '../../services/settings_service.dart';
import '../../services/voice_service.dart';
import '../../widgets/avatar.dart';
import '../../widgets/common.dart';
import '../../widgets/ticket_view.dart';
import '../../widgets/user_tile.dart';
import 'game_widgets.dart';
import 'template_picker_screen.dart';

class RoomScreen extends StatefulWidget {
  final String roomId;
  final bool openInvite;
  const RoomScreen({super.key, required this.roomId, this.openInvite = false});

  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  final Set<int> _marked = {};
  final _chatCtrl = TextEditingController();
  Timer? _callerTimer;
  Timer? _autoStartTimer;
  int _lastSpokenCount = 0;
  int _lastRound = 0;
  int _lastWaitingCount = 0;
  bool _left = false;
  bool _busy = false;
  bool _countedGame = false;
  bool _announcedWinner = false;
  bool _seenInRoom = false;
  bool _didOpenInvite = false;
  bool _chatOpen = false;
  int _unreadChat = 0;
  String? _lastSeenMsgId;
  RoomMessage? _toastMsg;
  Timer? _toastTimer;
  StreamSubscription? _msgSub;

  String get _uid => context.read<Session>().user!.uid;

  @override
  void initState() {
    super.initState();
    final me = context.read<Session>().user;
    if (me != null) {
      VoiceService.instance.watchRoom(widget.roomId, me.uid, me.displayName);
    }
    _msgSub = GameService.instance.watchRoomMessages(widget.roomId).listen((msgs) {
      if (msgs.isEmpty) return;
      final newest = msgs.first;
      if (_lastSeenMsgId == null) {
        _lastSeenMsgId = newest.id;
        return;
      }
      if (newest.id != _lastSeenMsgId) {
        _lastSeenMsgId = newest.id;
        if (newest.senderId != _uid && !_chatOpen && mounted) {
          TtsService.instance.playNotifyBeep();
          _toastTimer?.cancel();
          setState(() {
            _unreadChat++;
            _toastMsg = newest;
          });
          _toastTimer = Timer(const Duration(seconds: 4), () {
            if (mounted) setState(() => _toastMsg = null);
          });
        }
      }
    });
  }

  @override
  void dispose() {
    _callerTimer?.cancel();
    _autoStartTimer?.cancel();
    _toastTimer?.cancel();
    _msgSub?.cancel();
    VoiceService.instance.leaveRoom();
    TtsService.instance.stop();
    TtsService.instance.stopMusic();
    _chatCtrl.dispose();
    if (!_left) {
      GameService.instance.leave(widget.roomId, _uid);
    }
    super.dispose();
  }

  Future<void> _leave() async {
    if (_left) return;
    _left = true;
    _callerTimer?.cancel();
    VoiceService.instance.leaveRoom();
    await GameService.instance.leave(widget.roomId, _uid);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _toggleMic() async {
    final err = await VoiceService.instance.toggleMic();
    if (err != null && mounted) {
      showSnack(context, err, error: true);
    }
  }

  void _syncCaller(Room room) {
    final isHost = room.hostId == _uid;
    if (!isHost || !room.isPlaying || room.winnerId != null) {
      _callerTimer?.cancel();
      _callerTimer = null;
      return;
    }
    if (_callerTimer != null) return;
    // Host tự động gọi số định kỳ
    _callerTimer = Timer.periodic(Duration(seconds: room.callInterval), (_) {
      GameService.instance.callNext(room.id, _lastSpokenCount);
    });
    if (room.calledNumbers.isEmpty) {
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) GameService.instance.callNext(room.id, 0);
      });
    }
  }

  void _handleRoomEvents(Room room, RoomPlayer? mePlayer) {
    if (_lastRound != room.round) {
      _lastRound = room.round;
      _lastSpokenCount = 0;
      _lastWaitingCount = 0;
      _countedGame = false;
      _announcedWinner = false;
      _marked.clear();
      _callerTimer?.cancel();
      _callerTimer = null;
    }
    if (room.isPlaying && room.waitingIds.length > _lastWaitingCount) {
      _lastWaitingCount = room.waitingIds.length;
      final who = room.lastWaitingName ?? 'Một người chơi';
      TtsService.instance.playNotifyBeep();
      TtsService.instance.speak('Chú ý! $who đã báo chờ 4 số rồi nha bà con!');
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) showSnack(context, '🔔 $who đã BÁO CHỜ (4 số)! Cả phòng cẩn thận!');
      });
    }
    if (room.isPlaying && !_countedGame && room.participantIds.contains(_uid)) {
      _countedGame = true;
      GameService.instance.incrementGamesPlayed(_uid);
      TtsService.instance.startMusic();
      TtsService.instance.speak('Bắt đầu ván mới! Chúc các bạn may mắn!');
    }
    if (room.isPlaying) {
      TtsService.instance.startMusic();
    } else {
      TtsService.instance.stopMusic();
    }
    if (room.calledNumbers.length > _lastSpokenCount) {
      _lastSpokenCount = room.calledNumbers.length;
      final latest = room.calledNumbers.last;
      TtsService.instance.callNumber(latest);
      if (SettingsService.instance.autoMark &&
          mePlayer != null &&
          mePlayer.ticket.contains(latest)) {
        _marked.add(latest);
      }
    }
    if (room.isFinished && room.winnerName != null) {
      _callerTimer?.cancel();
      _callerTimer = null;
      TtsService.instance.stopMusic();
      if (!_announcedWinner) {
        _announcedWinner = true;
        TtsService.instance.playWinFanfare();
        TtsService.instance.speak('Kinh rồi! Chúc mừng ${room.winnerName} đã chiến thắng!');
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _showWinnerDialog(room);
        });
      }
    }
    // Phòng ghép nhanh: khi có >= 2 người sẵn sàng, chủ phòng tự bắt đầu sau 5 giây
    if (room.isQuickMatch &&
        room.isWaiting &&
        room.hostId == _uid &&
        room.readyIds.length >= AppConstants.minPlayersToStart) {
      _autoStartTimer ??= Timer(const Duration(seconds: 5), () {
        _autoStartTimer = null;
        if (mounted) GameService.instance.start(room.id);
      });
    } else {
      _autoStartTimer?.cancel();
      _autoStartTimer = null;
    }
    _syncCaller(room);
  }

  void _showWinnerDialog(Room room) {
    final iWon = room.winnerId == _uid;
    final isHost = room.hostId == _uid;
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (c) => AlertDialog(
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 76,
            height: 76,
            decoration: const BoxDecoration(shape: BoxShape.circle, gradient: AppColors.goldGradient),
            child: const Icon(Icons.emoji_events_rounded, size: 42, color: Colors.white),
          ),
          const SizedBox(height: 14),
          Text(
            iWon ? '🎉 BẠN ĐÃ KINH! 🎉' : '🎉 ${room.winnerName} ĐÃ KINH! 🎉',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.primary),
          ),
          const SizedBox(height: 8),
          const Text('Ván chơi đã dừng lại.', style: TextStyle(color: AppColors.textDim)),
          if (room.winningNumbers.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              children: room.winningNumbers
                  .map((n) => CircleAvatar(
                        radius: 18,
                        backgroundColor: AppColors.primary,
                        child: Text('$n',
                            style: const TextStyle(
                                color: Colors.white, fontWeight: FontWeight.w900)),
                      ))
                  .toList(),
            ),
          ],
          if (room.pot > 0) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFFCD34D)),
              ),
              child: Text('Thưởng: +${formatCoins(room.pot)} xu',
                  style: const TextStyle(
                      color: Color(0xFFB45309), fontWeight: FontWeight.w900, fontSize: 16)),
            ),
          ],
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Xem lại vé')),
          if (isHost)
            FilledButton.icon(
              onPressed: () {
                Navigator.pop(c);
                GameService.instance.newRound(room.id);
              },
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Ván mới'),
            ),
        ],
      ),
    );
  }

  Future<void> _toggleReady(Room room) async {
    setState(() => _busy = true);
    try {
      final isReady = room.readyIds.contains(_uid);
      await GameService.instance.setReady(room.id, _uid, !isReady);
    } catch (e) {
      if (mounted) showSnack(context, AuthService.errorText(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _startGame(Room room) async {
    setState(() => _busy = true);
    try {
      await GameService.instance.start(room.id);
    } catch (e) {
      if (mounted) showSnack(context, AuthService.errorText(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _claimWin(Room room, int row) async {
    final me = context.read<Session>().user!;
    setState(() => _busy = true);
    try {
      await GameService.instance.claimWin(room.id, me, row);
      TtsService.instance.speak('Kinh rồi! Chúc mừng ${me.displayName} đã chiến thắng!');
    } catch (e) {
      if (mounted) showSnack(context, AuthService.errorText(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickTemplate() async {
    final id = await Navigator.push<String>(
        context, MaterialPageRoute(builder: (_) => const TemplatePickerScreen(pickMode: true)));
    if (id != null) {
      await GameService.instance.changeTicket(widget.roomId, _uid, templateId: id, regenerate: false);
    }
  }

  void _openInviteSheet(Room room) {
    final me = context.read<Session>().user!;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => _InviteFriendsSheet(me: me, room: room),
    );
  }

  Future<void> _openChatSheet(Room room) async {
    final me = context.read<Session>().user!;
    setState(() {
      _chatOpen = true;
      _unreadChat = 0;
      _toastMsg = null;
    });
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (c) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(c).viewInsets.bottom),
        child: SizedBox(
          height: MediaQuery.of(c).size.height * 0.65,
          child: Column(children: [
            const SizedBox(height: 10),
            Container(
                width: 40,
                height: 4,
                decoration:
                    BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(4))),
            const Padding(
              padding: EdgeInsets.all(14),
              child: Text('Trò chuyện trong phòng',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            ),
            Expanded(
              child: StreamBuilder<List<RoomMessage>>(
                stream: GameService.instance.watchRoomMessages(room.id),
                builder: (_, s) {
                  final msgs = s.data ?? [];
                  if (msgs.isEmpty) {
                    return const Center(
                        child: Text('Chưa có tin nhắn nào',
                            style: TextStyle(color: AppColors.textDim)));
                  }
                  return ListView.builder(
                    reverse: true,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    itemCount: msgs.length,
                    itemBuilder: (_, i) {
                      final m = msgs[i];
                      final mine = m.senderId == me.uid;
                      return Align(
                        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            gradient: mine ? AppColors.mainGradient : null,
                            color: mine ? null : AppColors.cardLight,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            if (!mine)
                              Text(m.senderName,
                                  style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w800)),
                            Text(m.text,
                                style: TextStyle(
                                    color: mine ? Colors.white : AppColors.textDark)),
                          ]),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Row(children: [
                  Expanded(
                    child: TextField(
                      controller: _chatCtrl,
                      decoration: const InputDecoration(hintText: 'Nhắn gì đó...'),
                      onSubmitted: (_) => _sendRoomMsg(room, me),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    style: IconButton.styleFrom(backgroundColor: AppColors.primary),
                    onPressed: () => _sendRoomMsg(room, me),
                    icon: const Icon(Icons.send_rounded, color: Colors.white),
                  ),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
    if (mounted) setState(() => _chatOpen = false);
  }

  void _sendRoomMsg(Room room, AppUser me) {
    final t = _chatCtrl.text.trim();
    if (t.isEmpty) return;
    _chatCtrl.clear();
    GameService.instance.sendRoomMessage(room.id, me, t);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final ok = await confirmDialog(
            context, 'Rời phòng?', 'Bạn chắc chắn muốn rời phòng chơi này?',
            ok: 'Rời phòng', danger: true);
        if (ok) await _leave();
      },
      child: StreamBuilder<Room?>(
        stream: GameService.instance.watchRoom(widget.roomId),
        builder: (context, rs) {
          if (rs.connectionState == ConnectionState.waiting) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          final room = rs.data;
          if (room == null) {
            return Scaffold(
              body: GradientBackground(
                child: EmptyState(
                  icon: Icons.meeting_room_outlined,
                  title: 'Phòng đã đóng',
                  action: GradientButton(text: 'Quay lại', onPressed: () => Navigator.pop(context)),
                ),
              ),
            );
          }
          if (room.playerIds.contains(_uid)) {
            _seenInRoom = true;
          } else if (_seenInRoom && !_left) {
            _left = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                showSnack(context, 'Bạn đã rời hoặc bị mời ra khỏi phòng', error: true);
                Navigator.pop(context);
              }
            });
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          if (widget.openInvite && !_didOpenInvite) {
            _didOpenInvite = true;
            WidgetsBinding.instance.addPostFrameCallback((_) => _openInviteSheet(room));
          }
          return StreamBuilder<List<RoomPlayer>>(
            stream: GameService.instance.watchPlayers(room.id),
            builder: (context, ps) {
              final players = ps.data ?? [];
              final mePlayer = players.where((p) => p.uid == _uid).firstOrNull;
              _handleRoomEvents(room, mePlayer);
              return _scaffold(room, players, mePlayer);
            },
          );
        },
      ),
    );
  }

  Widget _scaffold(Room room, List<RoomPlayer> players, RoomPlayer? mePlayer) {
    final isHost = room.hostId == _uid;
    final isReady = room.readyIds.contains(_uid);
    final isParticipant = room.participantIds.contains(_uid);
    final calledSet = room.calledNumbers.toSet();
    final ticket =
        mePlayer != null && mePlayer.ticket.length == 81 ? LotoTicket(mePlayer.ticket) : null;
    final template = TicketTemplate.byId(mePlayer?.templateId ?? SettingsService.instance.templateId);
    final validRow =
        ticket != null && room.isPlaying && isParticipant ? ticket.completedRow(_marked.intersection(calledSet)) : -1;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () async {
            final ok = await confirmDialog(
                context, 'Rời phòng?', 'Bạn chắc chắn muốn rời phòng chơi này?',
                ok: 'Rời phòng', danger: true);
            if (ok) await _leave();
          },
        ),
        title: GestureDetector(
          onTap: () {
            Clipboard.setData(ClipboardData(text: room.code));
            showSnack(context, 'Đã sao chép mã phòng #${room.code}');
          },
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text('Phòng #${room.code}'),
            const SizedBox(width: 6),
            const Icon(Icons.copy_rounded, size: 16, color: AppColors.secondary),
          ]),
        ),
        actions: [
          Consumer<SettingsService>(
            builder: (_, s, _) => IconButton(
              tooltip: s.musicEnabled ? 'Tắt nhạc xổ số' : 'Bật nhạc xổ số',
              onPressed: () {
                s.setMusic(!s.musicEnabled);
                if (s.musicEnabled && room.isPlaying) TtsService.instance.startMusic();
              },
              icon: Icon(
                s.musicEnabled ? Icons.music_note_rounded : Icons.music_off_rounded,
                color: s.musicEnabled ? AppColors.primary : AppColors.textDim,
              ),
            ),
          ),
          ListenableBuilder(
            listenable: VoiceService.instance,
            builder: (_, _) {
              final v = VoiceService.instance;
              return IconButton(
                tooltip: v.micOn ? 'Tắt Mic thoại' : 'Bật Mic nói chuyện với cả phòng',
                onPressed: v.busy ? null : _toggleMic,
                icon: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: v.micOn ? const Color(0xFF10B981) : Colors.black.withValues(alpha: 0.06),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    v.micOn ? Icons.mic_rounded : Icons.mic_off_rounded,
                    size: 19,
                    color: v.micOn ? Colors.white : AppColors.textDim,
                  ),
                ),
              );
            },
          ),
          IconButton(
              tooltip: 'Mời bạn bè',
              onPressed: () => _openInviteSheet(room),
              icon: const Icon(Icons.person_add_alt_1_rounded)),
          Stack(clipBehavior: Clip.none, children: [
            IconButton(
                tooltip: 'Trò chuyện nhóm',
                onPressed: () => _openChatSheet(room),
                icon: const Icon(Icons.chat_bubble_outline_rounded)),
            if (_unreadChat > 0)
              Positioned(
                right: 6,
                top: 6,
                child: IgnorePointer(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                        color: Colors.redAccent, borderRadius: BorderRadius.circular(10)),
                    child: Text(_unreadChat > 9 ? '9+' : '$_unreadChat',
                        style: const TextStyle(
                            color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900)),
                  ),
                ),
              ),
          ]),
          IconButton(
              tooltip: 'Cài đặt giọng đọc',
              onPressed: () => showGameSettings(context),
              icon: const Icon(Icons.tune_rounded)),
        ],
      ),
      body: GradientBackground(
        child: SafeArea(
          child: Stack(children: [
            ListView(
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
            children: [
              // Thanh thông tin cược & hũ thưởng
              GlassCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(children: [
                  const CoinIcon(size: 20),
                  const SizedBox(width: 6),
                  Text('Cược: ${formatCoins(room.bet)}',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  const Spacer(),
                  if (room.pot > 0) ...[
                    const Icon(Icons.emoji_events_rounded, color: AppColors.gold, size: 18),
                    const SizedBox(width: 4),
                    Text('Thưởng: ${formatCoins(room.pot)}',
                        style: const TextStyle(
                            color: AppColors.gold, fontWeight: FontWeight.w900)),
                  ] else
                    Text('${players.length}/${room.maxPlayers} người • ${room.callInterval}s/số',
                        style: const TextStyle(color: AppColors.textDim, fontSize: 12.5)),
                ]),
              ),
              // Thanh Mic thoại trực tiếp trong phòng Lô Tô
              ListenableBuilder(
                listenable: VoiceService.instance,
                builder: (_, _) {
                  final v = VoiceService.instance;
                  final speakers = v.activeSpeakers;
                  if (speakers.isEmpty && !v.joined) return const SizedBox.shrink();
                  final names = speakers.map((s) => s.name).join(', ');
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFECFDF5),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFF34D399)),
                      ),
                      child: Row(children: [
                        Icon(
                          v.micOn ? Icons.mic_rounded : Icons.headset_mic_rounded,
                          color: const Color(0xFF059669),
                          size: 19,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            speakers.isNotEmpty
                                ? '🎙️ Đang mở mic: $names'
                                : '🎧 Đã kết nối kênh thoại phòng',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF065F46),
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                        if (!v.joined)
                          TextButton(
                            onPressed: v.busy ? null : () => v.joinListenOnly(),
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                            ),
                            child: const Text('🔊 Nghe',
                                style: TextStyle(fontWeight: FontWeight.w800)),
                          ),
                        FilledButton.tonal(
                          onPressed: v.busy ? null : _toggleMic,
                          style: FilledButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            backgroundColor:
                                v.micOn ? const Color(0xFFEF4444) : const Color(0xFF059669),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                          ),
                          child: Text(v.micOn ? 'Tắt mic' : 'Bật mic',
                              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
                        ),
                      ]),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),

              // Trạng thái ván
              if (room.isFinished) _winnerBanner(room, isHost),
              if (room.isPlaying)
                CallerPanel(
                  called: room.calledNumbers,
                  onShowBoard: () => showCalledBoard(context, calledSet, room.currentNumber),
                  trailing: isHost
                      ? InkWell(
                          onTap: () => GameService.instance.callNext(room.id, room.calledNumbers.length),
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                                gradient: AppColors.mainGradient,
                                borderRadius: BorderRadius.circular(10)),
                            child: const Text('Gọi ngay',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                          ),
                        )
                      : null,
                ),
              if (room.isWaiting) _playersStrip(room, players, isHost),

              // Danh sách người đang báo chờ (4 số) hiển thị cho cả phòng
              if (room.isPlaying && room.waitingIds.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF7ED),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFFB923C)),
                    ),
                    child: Row(children: [
                      const Icon(Icons.notifications_active_rounded,
                          color: Color(0xFFEA580C), size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '🔥 Đang báo chờ (4 số): ${players.where((p) => room.waitingIds.contains(p.uid)).map((p) => p.name).join(', ')}',
                          style: const TextStyle(
                              color: Color(0xFF9A3412),
                              fontWeight: FontWeight.w800,
                              fontSize: 13),
                        ),
                      ),
                    ]),
                  ),
                ),

              const SizedBox(height: 12),

              // Tờ vé của tôi
              if (ticket != null)
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: TicketView(
                      ticket: ticket,
                      template: template,
                      marked: _marked,
                      called: calledSet,
                      showHints: room.isPlaying && isParticipant,
                      highlightRow: validRow,
                      onTapNumber: room.isPlaying && isParticipant
                          ? (n) => setState(() {
                                if (_marked.contains(n)) {
                                  _marked.remove(n);
                                } else {
                                  _marked.add(n);
                                }
                              })
                          : null,
                    ),
                  ),
                ),

              const SizedBox(height: 14),

              // Nút hành động theo trạng thái: Báo chờ 4 số cho cả phòng
              if (room.isPlaying &&
                  isParticipant &&
                  ticket != null &&
                  validRow < 0 &&
                  ticket.minRemaining(calledSet) == 1)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: room.waitingIds.contains(_uid)
                      ? Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFECFDF5),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFF34D399)),
                          ),
                          child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                            Icon(Icons.check_circle_rounded, color: Color(0xFF059669)),
                            SizedBox(width: 8),
                            Text('Đã báo chờ 4 số cho cả phòng! Chờ 1 số nữa là KINH!',
                                style: TextStyle(
                                    color: Color(0xFF065F46), fontWeight: FontWeight.w800)),
                          ]),
                        )
                      : GradientButton(
                          text: '🔔 BÁO CHỜ (4 SỐ) CHO CẢ PHÒNG!',
                          gradient: const LinearGradient(
                              colors: [Color(0xFFEA580C), Color(0xFFF59E0B)]),
                          height: 54,
                          loading: _busy,
                          onPressed: () async {
                            final me = context.read<Session>().user!;
                            setState(() => _busy = true);
                            try {
                              await GameService.instance.reportWaiting(room.id, me);
                            } catch (e) {
                              if (mounted) {
                                showSnack(context, AuthService.errorText(e), error: true);
                              }
                            } finally {
                              if (mounted) setState(() => _busy = false);
                            }
                          },
                        ),
                ),

              if (room.isPlaying && validRow >= 0)
                KinhButton(loading: _busy, onPressed: () => _claimWin(room, validRow)),

              if (room.isPlaying && isParticipant && validRow < 0)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: ['😂', '🔥', '👏', '😱', '🎉']
                        .map((e) => IconButton(
                              onPressed: () {
                                final me = context.read<Session>().user!;
                                GameService.instance.sendRoomMessage(room.id, me, e);
                                showSnack(context, 'Đã thả $e vào phòng');
                              },
                              icon: Text(e, style: const TextStyle(fontSize: 22)),
                            ))
                        .toList(),
                  ),
                ),

              if (room.isPlaying && !isParticipant)
                const GlassCard(
                  child: Text('Bạn đang xem ván này. Hãy chờ ván sau để đặt cược và tham gia!',
                      textAlign: TextAlign.center, style: TextStyle(color: AppColors.textDim)),
                ),

              if (room.isWaiting) ...[
                Row(children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        _marked.clear();
                        GameService.instance.changeTicket(room.id, _uid, regenerate: true);
                      },
                      icon: const Icon(Icons.shuffle),
                      label: const Text('Đổi tờ số'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickTemplate,
                      icon: const Icon(Icons.palette_outlined),
                      label: const Text('Đổi mẫu giấy'),
                    ),
                  ),
                ]),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(
                    child: GradientButton(
                      text: isReady ? 'HỦY SẴN SÀNG' : 'SẴN SÀNG (${formatCoins(room.bet)})',
                      gradient: isReady ? AppColors.purpleGradient : AppColors.greenGradient,
                      loading: _busy,
                      onPressed: () => _toggleReady(room),
                    ),
                  ),
                  if (isHost) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: GradientButton(
                        text: 'BẮT ĐẦU (${room.readyIds.length})',
                        icon: Icons.play_arrow_rounded,
                        loading: _busy,
                        onPressed: room.readyIds.length >= AppConstants.minPlayersToStart
                            ? () => _startGame(room)
                            : null,
                      ),
                    ),
                  ],
                ]),
                if (room.readyIds.length < AppConstants.minPlayersToStart)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text('Cần ít nhất 2 người bấm Sẵn sàng để bắt đầu ván.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textDim, fontSize: 12.5)),
                  ),
              ],

              if (room.isPlaying) ...[
                const SizedBox(height: 14),
                _playersStrip(room, players, false),
              ],
            ],
          ),
          if (_toastMsg != null)
            Positioned(
              left: 14,
              right: 14,
              top: 8,
              child: GestureDetector(
                onTap: () => _openChatSheet(room),
                child: Material(
                  elevation: 8,
                  borderRadius: BorderRadius.circular(16),
                  color: AppColors.textDark,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Row(children: [
                      const Icon(Icons.chat_bubble_rounded, color: AppColors.secondary, size: 18),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '${_toastMsg!.senderName}: ${_toastMsg!.text}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                        ),
                      ),
                      const Text('Xem',
                          style: TextStyle(
                              color: AppColors.secondary, fontWeight: FontWeight.w800)),
                    ]),
                  ),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _winnerBanner(Room room, bool isHost) {
    final iWon = room.winnerId == _uid;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        gradient: iWon ? AppColors.goldGradient : AppColors.purpleGradient,
        child: Column(children: [
          Text(iWon ? '🏆 BẠN ĐÃ KINH! 🏆' : '🎉 ${room.winnerName ?? "Kết thúc"} ĐÃ KINH!',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: iWon ? const Color(0xFF6A3B00) : Colors.white)),
          const SizedBox(height: 6),
          if (room.winningNumbers.isNotEmpty)
            Text('Dãy số thắng: ${room.winningNumbers.join(' - ')}',
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: iWon ? const Color(0xFF6A3B00) : Colors.white70)),
          if (room.pot > 0)
            Text('Phần thưởng: +${formatCoins(room.pot)} xu',
                style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                    color: iWon ? const Color(0xFF6A3B00) : AppColors.gold)),
          if (isHost) ...[
            const SizedBox(height: 12),
            GradientButton(
              text: 'CHƠI VÁN MỚI',
              icon: Icons.refresh_rounded,
              gradient: AppColors.mainGradient,
              height: 46,
              onPressed: () => GameService.instance.newRound(room.id),
            ),
          ],
        ]),
      ),
    );
  }

  Widget _playersStrip(Room room, List<RoomPlayer> players, bool canKick) {
    return GlassCard(
      padding: const EdgeInsets.all(12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text('Người chơi (${players.length}/${room.maxPlayers})',
              style: const TextStyle(fontWeight: FontWeight.w800)),
          const Spacer(),
          TextButton.icon(
            onPressed: () => _openInviteSheet(room),
            icon: const Icon(Icons.person_add_rounded, size: 16),
            label: const Text('Mời bạn'),
          ),
        ]),
        SizedBox(
          height: 88,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: players.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (_, i) {
              final p = players[i];
              final host = p.uid == room.hostId;
              final ready = room.readyIds.contains(p.uid);
              return GestureDetector(
                onLongPress: canKick && p.uid != _uid
                    ? () async {
                        final ok = await confirmDialog(
                            context, 'Mời ra khỏi phòng?', 'Mời ${p.name} ra khỏi phòng?',
                            ok: 'Mời ra', danger: true);
                        if (ok) {
                          try {
                            await GameService.instance.kick(room.id, p.uid);
                          } catch (e) {
                            if (mounted) showSnack(context, AuthService.errorText(e), error: true);
                          }
                        }
                      }
                    : null,
                child: SizedBox(
                  width: 68,
                  child: Column(children: [
                    Stack(children: [
                      UserAvatar(
                          avatar: p.avatar,
                          name: p.name,
                          size: 50,
                          ring: host,
                          presenceUid: p.uid),
                      if (ready && room.isWaiting)
                        const Positioned(
                            right: 0,
                            top: 0,
                            child: Icon(Icons.check_circle, color: AppColors.online, size: 18)),
                      if (room.isPlaying && room.waitingIds.contains(p.uid))
                        Positioned(
                          right: -2,
                          top: -2,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                            decoration: BoxDecoration(
                                color: const Color(0xFFEA580C),
                                borderRadius: BorderRadius.circular(8)),
                            child: const Text('CHỜ',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w900)),
                          ),
                        ),
                    ]),
                    const SizedBox(height: 4),
                    Text(host ? '👑 ${p.name}' : p.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11.5)),
                  ]),
                ),
              );
            },
          ),
        ),
      ]),
    );
  }
}

class _InviteFriendsSheet extends StatefulWidget {
  final AppUser me;
  final Room room;
  const _InviteFriendsSheet({required this.me, required this.room});

  @override
  State<_InviteFriendsSheet> createState() => _InviteFriendsSheetState();
}

class _InviteFriendsSheetState extends State<_InviteFriendsSheet> {
  final Set<String> _invited = {};

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.65,
        child: Column(children: [
          const SizedBox(height: 10),
          Container(
              width: 40,
              height: 4,
              decoration:
                  BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(4))),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Mời bạn bè vào phòng',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                  Text('Mã phòng: #${widget.room.code}',
                      style: const TextStyle(color: AppColors.secondary)),
                ]),
              ),
              OutlinedButton.icon(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: widget.room.code));
                  showSnack(context, 'Đã sao chép mã #${widget.room.code}');
                },
                icon: const Icon(Icons.copy, size: 16),
                label: const Text('Copy mã'),
              ),
            ]),
          ),
          Expanded(
            child: StreamBuilder<List<String>>(
              stream: FriendService.instance.watchFriendIds(),
              builder: (_, fs) {
                final ids = fs.data ?? [];
                if (ids.isEmpty) {
                  return const EmptyState(
                      icon: Icons.people_outline,
                      title: 'Chưa có bạn bè',
                      subtitle: 'Kết bạn trước hoặc gửi mã phòng cho bạn bè!');
                }
                return StreamBuilder<Set<String>>(
                  stream: PresenceService.instance.watchOnlineUsers(),
                  builder: (_, os) {
                    final online = os.data ?? {};
                    final sorted = [...ids]..sort((a, b) =>
                        (online.contains(b) ? 1 : 0).compareTo(online.contains(a) ? 1 : 0));
                    return ListView.builder(
                      itemCount: sorted.length,
                      itemBuilder: (_, i) => UserLoader(
                        uid: sorted[i],
                        builder: (_, u) {
                          final inRoom = widget.room.playerIds.contains(u.uid);
                          final sent = _invited.contains(u.uid);
                          return UserListTile(
                            user: u,
                            trailing: inRoom
                                ? const Chip(label: Text('Trong phòng'))
                                : FilledButton(
                                    onPressed: sent
                                        ? null
                                        : () async {
                                            setState(() => _invited.add(u.uid));
                                            try {
                                              await GameService.instance
                                                  .invite(widget.me, u, widget.room);
                                              if (context.mounted) {
                                                showSnack(context, 'Đã mời ${u.displayName}!');
                                              }
                                            } catch (e) {
                                              if (mounted) {
                                                setState(() => _invited.remove(u.uid));
                                              }
                                              if (context.mounted) {
                                                showSnack(context, AuthService.errorText(e),
                                                    error: true);
                                              }
                                            }
                                          },
                                    child: Text(sent ? 'Đã mời' : 'Mời'),
                                  ),
                          );
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ]),
      ),
    );
  }
}
