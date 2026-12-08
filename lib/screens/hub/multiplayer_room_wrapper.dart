import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../services/session.dart';
import '../../services/voice_service.dart';
import '../../widgets/common.dart';

/// Màn hình chọn chế độ Chơi cùng bạn bè (Tạo phòng 4 số / Vào phòng bạn bè / Chơi ngay)
/// áp dụng cho TẤT CẢ các trò chơi trong Kho Game!
class MultiplayerGameLauncher extends StatefulWidget {
  final String gameId;
  final String gameTitle;
  final String coverUrl;
  final Widget Function() gameBuilder;
  const MultiplayerGameLauncher({
    super.key,
    required this.gameId,
    required this.gameTitle,
    required this.coverUrl,
    required this.gameBuilder,
  });

  @override
  State<MultiplayerGameLauncher> createState() => _MultiplayerGameLauncherState();
}

class _MultiplayerGameLauncherState extends State<MultiplayerGameLauncher> {
  final _db = FirebaseFirestore.instance;
  final _codeCtrl = TextEditingController();
  bool _busy = false;
  String? _activeRoomId;

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _createFriendsRoom(AppUser me) async {
    setState(() => _busy = true);
    try {
      final code = (1000 + Random().nextInt(9000)).toString();
      await _db.collection('game_rooms').doc(code).set({
        'code': code,
        'gameId': widget.gameId,
        'gameTitle': widget.gameTitle,
        'hostId': me.uid,
        'players': {
          me.uid: {
            'uid': me.uid,
            'name': me.displayName,
            'score': 0,
            'emoji': '🎮',
          },
        },
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (mounted) setState(() => _activeRoomId = code);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _joinFriendsRoom(AppUser me, String rawCode) async {
    final code = rawCode.trim();
    if (code.length != 4) {
      showSnack(context, 'Vui lòng nhập mã phòng 4 chữ số!', error: true);
      return;
    }
    setState(() => _busy = true);
    try {
      final ref = _db.collection('game_rooms').doc(code);
      final snap = await ref.get();
      if (!snap.exists) {
        if (mounted) showSnack(context, 'Không tìm thấy phòng $code!', error: true);
        return;
      }
      await ref.update({
        'players.${me.uid}': {
          'uid': me.uid,
          'name': me.displayName,
          'score': 0,
          'emoji': '🎮',
        },
      });
      if (mounted) setState(() => _activeRoomId = code);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = context.watch<Session>().user!;
    if (_activeRoomId != null) {
      return _LiveFriendsGameShell(
        roomId: _activeRoomId!,
        me: me,
        gameTitle: widget.gameTitle,
        gameChild: widget.gameBuilder(),
        onLeaveRoom: () => setState(() => _activeRoomId = null),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 190,
            pinned: true,
            backgroundColor: const Color(0xFF0F172A),
            foregroundColor: Colors.white,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(widget.gameTitle,
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
              background: Stack(fit: StackFit.expand, children: [
                Image.network(
                  widget.coverUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(color: const Color(0xFF1E293B)),
                ),
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.black.withValues(alpha: 0.2),
                        const Color(0xFF0F172A),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
              ]),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Khối Chơi cùng bạn bè Online
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E293B),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFF38BDF8).withValues(alpha: 0.4)),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Row(children: [
                      Icon(Icons.groups_rounded, color: Color(0xFF38BDF8), size: 22),
                      SizedBox(width: 8),
                      Text('Chơi Cùng Bạn Bè (Phòng Online)',
                          style: TextStyle(
                              color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900)),
                    ]),
                    const SizedBox(height: 6),
                    const Text(
                      'Tạo phòng lấy mã 4 số rủ bạn bè vào thi đấu điểm trực tiếp và thả cảm xúc cùng nhau!',
                      style: TextStyle(color: Colors.white70, fontSize: 12.5),
                    ),
                    const SizedBox(height: 14),
                    Row(children: [
                      Expanded(
                        child: TextField(
                          controller: _codeCtrl,
                          keyboardType: TextInputType.number,
                          maxLength: 4,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                          decoration: InputDecoration(
                            counterText: '',
                            hintText: 'Nhập mã phòng 4 số...',
                            hintStyle: const TextStyle(color: Colors.white54),
                            filled: true,
                            fillColor: Colors.black26,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: _busy ? null : () => _joinFriendsRoom(me, _codeCtrl.text),
                        style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0EA5E9)),
                        child: const Text('Vào phòng'),
                      ),
                    ]),
                    const SizedBox(height: 10),
                    Row(children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _busy ? null : () => _createFriendsRoom(me),
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF10B981),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                          ),
                          icon: const Icon(Icons.add_circle_outline_rounded),
                          label: const Text('Tạo phòng bạn bè',
                              style: TextStyle(fontWeight: FontWeight.w900)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => widget.gameBuilder()),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white24),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                          ),
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: const Text('Chơi solo ngay',
                              style: TextStyle(fontWeight: FontWeight.w800)),
                        ),
                      ),
                    ]),
                  ]),
                ),
                const SizedBox(height: 18),
                const Text('Phòng bạn bè đang mở',
                    style: TextStyle(
                        color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900)),
                const SizedBox(height: 8),
                StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: _db
                      .collection('game_rooms')
                      .where('gameId', isEqualTo: widget.gameId)
                      .limit(8)
                      .snapshots(),
                  builder: (_, snap) {
                    final docs = snap.data?.docs ?? [];
                    if (docs.isEmpty) {
                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E293B),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Text(
                          'Chưa có phòng nào đang mở — Bấm "Tạo phòng bạn bè" ở trên để mời bạn vào chơi!',
                          style: TextStyle(color: Colors.white60, fontSize: 12.5),
                        ),
                      );
                    }
                    return Column(
                      children: docs.map((d) {
                        final m = d.data();
                        final players = Map<String, dynamic>.from(m['players'] ?? {});
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E293B),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.white12),
                          ),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: const Color(0xFF0EA5E9),
                              child: Text('#${m['code']}',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w900)),
                            ),
                            title: Text('Phòng #${m['code']} • ${widget.gameTitle}',
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13.5)),
                            subtitle: Text('${players.length} bạn đang chơi cùng',
                                style: const TextStyle(color: Colors.white60, fontSize: 12)),
                            trailing: FilledButton(
                              onPressed: () => _joinFriendsRoom(me, d.id),
                              child: const Text('Vào'),
                            ),
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

/// Khung phòng chơi realtime hiển thị mã phòng, bạn bè đang chơi cùng, Mic thoại & cảm xúc!
class _LiveFriendsGameShell extends StatefulWidget {
  final String roomId;
  final AppUser me;
  final String gameTitle;
  final Widget gameChild;
  final VoidCallback onLeaveRoom;
  const _LiveFriendsGameShell({
    required this.roomId,
    required this.me,
    required this.gameTitle,
    required this.gameChild,
    required this.onLeaveRoom,
  });

  @override
  State<_LiveFriendsGameShell> createState() => _LiveFriendsGameShellState();
}

class _LiveFriendsGameShellState extends State<_LiveFriendsGameShell> {
  @override
  void initState() {
    super.initState();
    VoiceService.instance.watchRoom(
      widget.roomId,
      widget.me.uid,
      widget.me.displayName,
      collection: 'game_rooms',
    );
  }

  @override
  void dispose() {
    VoiceService.instance.leaveRoom();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ref = FirebaseFirestore.instance.collection('game_rooms').doc(widget.roomId);
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: SafeArea(
        child: Column(children: [
          // Thanh bạn bè realtime + Mic thoại gắn ngay đỉnh trò chơi
          StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: ref.snapshots(),
            builder: (_, snap) {
              final players = Map<String, dynamic>.from(snap.data?.data()?['players'] ?? {});
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                color: const Color(0xFF0F172A),
                child: Row(children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text('👥 #${widget.roomId}',
                        style: const TextStyle(
                            color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w900)),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: players.values.map((p) {
                          return Container(
                            margin: const EdgeInsets.only(right: 5),
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.white12,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text('${p['emoji'] ?? '🎮'} ${p['name']}',
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700)),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                  // Nút Mic thoại trực tiếp trong mọi game!
                  ListenableBuilder(
                    listenable: VoiceService.instance,
                    builder: (_, _) {
                      final v = VoiceService.instance;
                      return Row(mainAxisSize: MainAxisSize.min, children: [
                        if (v.activeSpeakers.isNotEmpty && !v.joined)
                          InkWell(
                            onTap: v.busy ? null : () => v.joinListenOnly(),
                            child: Container(
                              margin: const EdgeInsets.only(right: 4),
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0284C7),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text('🔊 Nghe',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800)),
                            ),
                          ),
                        InkWell(
                          onTap: v.busy
                              ? null
                              : () async {
                                  final err = await v.toggleMic();
                                  if (err != null && context.mounted) {
                                    showSnack(context, err, error: true);
                                  }
                                },
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                            decoration: BoxDecoration(
                              color: v.micOn ? const Color(0xFF10B981) : Colors.white12,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              Icon(
                                v.micOn ? Icons.mic_rounded : Icons.mic_off_rounded,
                                color: Colors.white,
                                size: 15,
                              ),
                              const SizedBox(width: 3),
                              Text(v.micOn ? 'Mic' : 'Mic',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800)),
                            ]),
                          ),
                        ),
                      ]);
                    },
                  ),
                  const SizedBox(width: 4),
                  for (final em in const ['🔥', '😂'])
                    InkWell(
                      onTap: () => ref.update({'players.${widget.me.uid}.emoji': em}),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: Text(em, style: const TextStyle(fontSize: 15)),
                      ),
                    ),
                  IconButton(
                    tooltip: 'Rời phòng bạn bè',
                    visualDensity: VisualDensity.compact,
                    onPressed: widget.onLeaveRoom,
                    icon: const Icon(Icons.close_rounded, color: Colors.white70, size: 18),
                  ),
                ]),
              );
            },
          ),
          Expanded(child: widget.gameChild),
        ]),
      ),
    );
  }
}
