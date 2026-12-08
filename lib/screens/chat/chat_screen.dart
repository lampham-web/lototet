import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../models/app_user.dart';
import '../../models/chat.dart';
import '../../services/auth_service.dart';
import '../../services/chat_service.dart';
import '../../services/game_service.dart';
import '../../services/image_service.dart';
import '../../services/session.dart';
import '../../services/settings_service.dart';
import '../../widgets/app_image.dart';
import '../../widgets/avatar.dart';
import '../../widgets/common.dart';
import '../friends/user_profile_screen.dart';
import '../home/main_shell.dart';

class ChatScreen extends StatefulWidget {
  final String chatId;
  final AppUser? other;
  final Chat? groupChat;
  const ChatScreen({super.key, required this.chatId, this.other, this.groupChat})
      : assert(other != null || groupChat != null);

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _ctrl = TextEditingController();
  bool _sendingImg = false;
  bool _showPicker = false;
  int _pickerTab = 0; // 0: Sticker, 1: Icon/Emoji

  static const _emojis = [
    '😀', '😂', '🤣', '😍', '🥰', '😘', '😎', '🤩',
    '🥳', '😭', '😡', '😱', '🤔', '😴', '🤗', '🤭',
    '👍', '👎', '👏', '🙏', '🔥', '❤️', '💖', '💔',
    '🎉', '🎊', '🏆', '💰', '🎲', '🧧', '🌸', '🍀',
    '🐶', '🐱', '🐼', '🦊', '🍓', '🍉', '☕', '🎵',
  ];

  static const _stickers = [
    ('🎉', 'KINH RỒI!', [Color(0xFFF59E0B), Color(0xFFEA580C)]),
    ('🔥', 'CHỜ 4 SỐ!', [Color(0xFFDC2626), Color(0xFFF97316)]),
    ('🎲', 'VÀO PHÒNG ĐI!', [Color(0xFF0F766E), Color(0xFF0284C7)]),
    ('💰', 'XIN ÍT XU!', [Color(0xFFD97706), Color(0xFFFBBF24)]),
    ('😂', 'HAHAHA!', [Color(0xFF2563EB), Color(0xFF38BDF8)]),
    ('❤️', 'YÊU QUÁ!', [Color(0xFFE11D48), Color(0xFFFB7185)]),
    ('👍', 'OK LUÔN!', [Color(0xFF059669), Color(0xFF34D399)]),
    ('😭', 'XUI QUÁ TRỜI!', [Color(0xFF4F46E5), Color(0xFF818CF8)]),
    ('🏆', 'QUÁ ĐỈNH!', [Color(0xFF7C3AED), Color(0xFFC084FC)]),
    ('👋', 'CHÀO BẠN!', [Color(0xFF0EA5E9), Color(0xFF06B6D4)]),
    ('🌙', 'NGỦ NGON!', [Color(0xFF1E3A8A), Color(0xFF3B82F6)]),
    ('💖', 'BẮN TIM!', [Color(0xFFDB2777), Color(0xFFF472B6)]),
  ];

  bool get _isGroup => widget.groupChat?.isGroup ?? false;

  @override
  void initState() {
    super.initState();
    ChatService.instance.markRead(widget.chatId);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _sendText() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    _ctrl.clear();
    final me = context.read<Session>().user!;
    try {
      await ChatService.instance.send(
        chatId: widget.chatId,
        otherId: widget.other?.uid,
        groupMembers: _isGroup ? widget.groupChat!.members : null,
        senderName: me.displayName,
        text: text,
      );
    } catch (e) {
      if (mounted) showSnack(context, AuthService.errorText(e), error: true);
    }
  }

  Future<void> _sendSticker(String emoji, String label) async {
    final me = context.read<Session>().user!;
    setState(() => _showPicker = false);
    try {
      await ChatService.instance.send(
        chatId: widget.chatId,
        otherId: widget.other?.uid,
        groupMembers: _isGroup ? widget.groupChat!.members : null,
        senderName: me.displayName,
        type: 'sticker',
        text: '$emoji|$label',
      );
    } catch (e) {
      if (mounted) showSnack(context, AuthService.errorText(e), error: true);
    }
  }

  Future<void> _sendImage(ImageSource source) async {
    final me = context.read<Session>().user!;
    setState(() => _sendingImg = true);
    try {
      final data = await ImageService.instance.pick(source: source, maxSize: 800, quality: 65);
      if (data != null) {
        await ChatService.instance.send(
          chatId: widget.chatId,
          otherId: widget.other?.uid,
          groupMembers: _isGroup ? widget.groupChat!.members : null,
          senderName: me.displayName,
          type: 'image',
          image: data,
        );
      }
    } catch (e) {
      if (mounted) showSnack(context, AuthService.errorText(e), error: true);
    } finally {
      if (mounted) setState(() => _sendingImg = false);
    }
  }

  Future<void> _joinInvite(String code) async {
    final me = context.read<Session>().user!;
    try {
      final id = await GameService.instance
          .joinByCode(code, me, SettingsService.instance.templateId);
      if (mounted) openRoom(context, id);
    } catch (e) {
      if (mounted) showSnack(context, AuthService.errorText(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = context.watch<Session>().user!;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: _isGroup
            ? Row(children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration:
                      const BoxDecoration(shape: BoxShape.circle, gradient: AppColors.mainGradient),
                  child: const Icon(Icons.groups_rounded, color: Colors.white, size: 22),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(widget.groupChat!.groupName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    Text('${widget.groupChat!.members.length} thành viên',
                        style: const TextStyle(fontSize: 11.5, color: AppColors.textDim)),
                  ]),
                ),
              ])
            : GestureDetector(
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => UserProfileScreen(uid: widget.other!.uid))),
                child: Row(children: [
                  UserAvatar(
                    avatar: widget.other!.avatar,
                    name: widget.other!.displayName,
                    size: 40,
                    presenceUid: widget.other!.uid,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        Flexible(
                          child: Text(widget.other!.displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                        ),
                        if (widget.other!.isAdmin) const AdminVerifiedBadge(size: 16),
                      ]),
                      PresenceText(widget.other!.uid, style: const TextStyle(fontSize: 11.5)),
                    ]),
                  ),
                ]),
              ),
      ),
      body: GradientBackground(
        child: Column(children: [
          Expanded(
            child: StreamBuilder<List<ChatMessage>>(
              stream: ChatService.instance.watchMessages(widget.chatId),
              builder: (_, s) {
                if (s.hasData) ChatService.instance.markRead(widget.chatId);
                final msgs = s.data ?? [];
                if (msgs.isEmpty) {
                  return const EmptyState(
                    icon: Icons.waving_hand_rounded,
                    title: 'Gửi lời chào đầu tiên!',
                    subtitle: 'Nhắn tin và rủ nhau chơi lô tô nhé.',
                  );
                }
                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                  itemCount: msgs.length,
                  itemBuilder: (_, i) {
                    final m = msgs[i];
                    final mine = m.senderId == me.uid;
                    return _bubble(m, mine);
                  },
                );
              },
            ),
          ),
          if (_sendingImg) const LinearProgressIndicator(color: AppColors.primary),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Row(children: [
                IconButton(
                  tooltip: 'Gửi ảnh',
                  icon: const Icon(Icons.photo_library_rounded, color: AppColors.secondary),
                  onPressed: () => _sendImage(ImageSource.gallery),
                ),
                IconButton(
                  tooltip: 'Chụp ảnh',
                  icon: const Icon(Icons.camera_alt_rounded, color: AppColors.secondary),
                  onPressed: () => _sendImage(ImageSource.camera),
                ),
                IconButton(
                  tooltip: 'Icon & Sticker',
                  icon: Icon(
                    _showPicker ? Icons.keyboard_rounded : Icons.emoji_emotions_outlined,
                    color: _showPicker ? AppColors.primary : AppColors.secondary,
                  ),
                  onPressed: () => setState(() => _showPicker = !_showPicker),
                ),
                Expanded(
                  child: TextField(
                    controller: _ctrl,
                    minLines: 1,
                    maxLines: 4,
                    onTap: () {
                      if (_showPicker) setState(() => _showPicker = false);
                    },
                    decoration: const InputDecoration(
                      hintText: 'Nhập tin nhắn...',
                      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    ),
                    onSubmitted: (_) => _sendText(),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton.filled(
                  style: IconButton.styleFrom(backgroundColor: AppColors.primary),
                  onPressed: _sendText,
                  icon: const Icon(Icons.send_rounded, color: Colors.white),
                ),
              ]),
            ),
          ),
          if (_showPicker) _emojiStickerPicker(),
        ]),
      ),
    );
  }

  Widget _emojiStickerPicker() {
    return Container(
      height: 250,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
          child: Row(children: [
            ChoiceChip(
              label: const Text('Sticker Lô Tô'),
              selected: _pickerTab == 0,
              showCheckmark: false,
              selectedColor: AppColors.primary,
              labelStyle: TextStyle(
                  color: _pickerTab == 0 ? Colors.white : AppColors.textDark,
                  fontWeight: FontWeight.w700),
              onSelected: (_) => setState(() => _pickerTab = 0),
            ),
            const SizedBox(width: 8),
            ChoiceChip(
              label: const Text('Icon / Emoji'),
              selected: _pickerTab == 1,
              showCheckmark: false,
              selectedColor: AppColors.primary,
              labelStyle: TextStyle(
                  color: _pickerTab == 1 ? Colors.white : AppColors.textDark,
                  fontWeight: FontWeight.w700),
              onSelected: (_) => setState(() => _pickerTab = 1),
            ),
          ]),
        ),
        Expanded(
          child: _pickerTab == 0
              ? GridView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 1.05,
                  ),
                  itemCount: _stickers.length,
                  itemBuilder: (_, i) {
                    final st = _stickers[i];
                    return GestureDetector(
                      onTap: () => _sendSticker(st.$1, st.$2),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                              colors: st.$3, begin: Alignment.topLeft, end: Alignment.bottomRight),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        padding: const EdgeInsets.all(6),
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Text(st.$1, style: const TextStyle(fontSize: 28)),
                          const SizedBox(height: 3),
                          Text(
                            st.$2,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900),
                          ),
                        ]),
                      ),
                    );
                  },
                )
              : GridView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 8,
                    mainAxisSpacing: 4,
                    crossAxisSpacing: 4,
                  ),
                  itemCount: _emojis.length,
                  itemBuilder: (_, i) => InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () {
                      _ctrl.text = '${_ctrl.text}${_emojis[i]}';
                      _ctrl.selection = TextSelection.fromPosition(
                          TextPosition(offset: _ctrl.text.length));
                    },
                    child: Center(child: Text(_emojis[i], style: const TextStyle(fontSize: 24))),
                  ),
                ),
        ),
      ]),
    );
  }

  Widget _bubble(ChatMessage m, bool mine) {
    final senderLabel = m.senderName.isNotEmpty
        ? m.senderName
        : (widget.groupChat?.names[m.senderId] ?? '');

    if (m.type == 'sticker') {
      final parts = m.text.split('|');
      final emoji = parts.isNotEmpty ? parts[0] : '🎉';
      final label = parts.length > 1 ? parts[1] : '';
      final match = _stickers.where((s) => s.$1 == emoji && s.$2 == label).firstOrNull;
      final colors = match?.$3 ?? const [Color(0xFF0F766E), Color(0xFF0284C7)];
      return Align(
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Column(
            crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              if (_isGroup && !mine && senderLabel.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 3, left: 4),
                  child: Text(senderLabel,
                      style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary)),
                ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                      colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                        color: colors.first.withValues(alpha: 0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 6)),
                  ],
                ),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(emoji, style: const TextStyle(fontSize: 48)),
                  if (label.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(label,
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14)),
                  ],
                ]),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 3, left: 4, right: 4),
                child: Text(shortTime(m.createdAt),
                    style: const TextStyle(fontSize: 10, color: AppColors.textDim)),
              ),
            ],
          ),
        ),
      );
    }

    Widget content;
    if (m.type == 'image') {
      content = ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 240, maxHeight: 280),
          child: AppImage(m.image, fit: BoxFit.cover),
        ),
      );
    } else if (m.type == 'invite') {
      content = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.casino_rounded, color: AppColors.gold, size: 20),
          const SizedBox(width: 6),
          Text('Mời vào phòng #${m.roomCode}',
              style: TextStyle(
                  fontWeight: FontWeight.w900,
                  color: mine ? Colors.white : AppColors.textDark)),
        ]),
        if (m.text.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(m.text, style: TextStyle(color: mine ? Colors.white : AppColors.textDark)),
        ],
        const SizedBox(height: 8),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: AppColors.gold),
          onPressed: () => _joinInvite(m.roomCode),
          icon: const Icon(Icons.play_arrow, color: Colors.white),
          label: const Text('Vào chơi ngay',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
        ),
      ]);
    } else {
      content = Text(m.text,
          style: TextStyle(fontSize: 15, color: mine ? Colors.white : AppColors.textDark));
    }

    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: mine
            ? () async {
                final ok = await confirmDialog(context, 'Xóa tin nhắn?', 'Thu hồi tin nhắn này?',
                    ok: 'Xóa', danger: true);
                if (ok) await ChatService.instance.deleteMessage(widget.chatId, m.id);
              }
            : null,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: m.type == 'image'
              ? const EdgeInsets.all(4)
              : const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.76),
          decoration: BoxDecoration(
            gradient: mine ? AppColors.mainGradient : null,
            color: mine ? null : Colors.white,
            border: mine ? null : Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 3)),
            ],
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: Radius.circular(mine ? 18 : 4),
              bottomRight: Radius.circular(mine ? 4 : 18),
            ),
          ),
          child: Column(
            crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              if (_isGroup && !mine && senderLabel.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text(senderLabel,
                      style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary)),
                ),
              content,
              const SizedBox(height: 3),
              Text(shortTime(m.createdAt),
                  style: TextStyle(fontSize: 10, color: mine ? Colors.white70 : AppColors.textDim)),
            ],
          ),
        ),
      ),
    );
  }
}
