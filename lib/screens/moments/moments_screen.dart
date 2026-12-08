import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../models/app_user.dart';
import '../../models/post.dart';
import '../../services/auth_service.dart';
import '../../services/friend_service.dart';
import '../../services/image_service.dart';
import '../../services/moderation_service.dart';
import '../../services/post_service.dart';
import '../../services/session.dart';
import '../../services/user_service.dart';
import '../../widgets/app_image.dart';
import '../../widgets/avatar.dart';
import '../../widgets/common.dart';
import '../friends/user_profile_screen.dart';

const _statusGradients = <List<Color>>[
  [Color(0xFFFF3D6E), Color(0xFFFF8A3D)],
  [Color(0xFF8E2DE2), Color(0xFF4A00E0)],
  [Color(0xFF00C6FF), Color(0xFF0072FF)],
  [Color(0xFF11998E), Color(0xFF38EF7D)],
  [Color(0xFFF7971E), Color(0xFFFFD200)],
  [Color(0xFF232526), Color(0xFF414345)],
];

/// Khoảnh khắc kiểu Locket: lướt dọc ảnh/trạng thái, thả cảm xúc & bình luận.
class MomentsScreen extends StatefulWidget {
  const MomentsScreen({super.key});

  @override
  State<MomentsScreen> createState() => _MomentsScreenState();
}

class _MomentsScreenState extends State<MomentsScreen> {
  String _filter = 'all'; // all | friends | mine

  void _openCreate(AppUser me) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => _CreateMomentSheet(me: me),
    );
  }

  void _openComments(Post post, AppUser me) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => _CommentsSheet(post: post, me: me),
    );
  }

  bool _canView(Post p, String myId, Set<String> friendIds) {
    if (p.authorId == myId) return true;
    if (p.visibility == 'private') return false;
    if (p.visibility == 'friends') return friendIds.contains(p.authorId);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final me = context.watch<Session>().user!;
    return SafeArea(
      bottom: false,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: Row(children: [
            const Text('Khoảnh khắc',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
            const Spacer(),
            IconButton.filled(
              style: IconButton.styleFrom(backgroundColor: AppColors.primary),
              onPressed: () => _openCreate(me),
              icon: const Icon(Icons.add_a_photo_rounded, color: Colors.white),
              tooltip: 'Đăng khoảnh khắc',
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: SegmentedButton<String>(
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(
              visualDensity: VisualDensity.compact,
              selectedBackgroundColor: AppColors.primary,
              selectedForegroundColor: Colors.white,
            ),
            segments: const [
              ButtonSegment(value: 'all', label: Text('Mọi người')),
              ButtonSegment(value: 'friends', label: Text('Bạn bè')),
              ButtonSegment(value: 'mine', label: Text('Của tôi')),
            ],
            selected: {_filter},
            onSelectionChanged: (v) => setState(() => _filter = v.first),
          ),
        ),
        Expanded(
          child: StreamBuilder<List<String>>(
            stream: FriendService.instance.watchFriendIds(),
            builder: (_, fs) {
              final friendIds = (fs.data ?? []).toSet();
              return StreamBuilder<List<Post>>(
                stream: PostService.instance.watchRecent(),
                builder: (_, ps) {
                  if (ps.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  var posts = (ps.data ?? []).where((p) => _canView(p, me.uid, friendIds)).toList();
                  if (_filter == 'friends') {
                    posts = posts
                        .where((p) => p.authorId == me.uid || friendIds.contains(p.authorId))
                        .toList();
                  } else if (_filter == 'mine') {
                    posts = posts.where((p) => p.authorId == me.uid).toList();
                  }
                  if (posts.isEmpty) {
                    return EmptyState(
                      icon: Icons.camera_rounded,
                      title: 'Chưa có khoảnh khắc nào',
                      subtitle: 'Chụp một bức ảnh hoặc chia sẻ trạng thái đầu tiên kiểu Locket!',
                      action: GradientButton(
                        text: 'Đăng khoảnh khắc',
                        icon: Icons.add_a_photo_rounded,
                        onPressed: () => _openCreate(me),
                      ),
                    );
                  }
                  return PageView.builder(
                    scrollDirection: Axis.vertical,
                    itemCount: posts.length,
                    itemBuilder: (_, i) => _MomentCard(
                      post: posts[i],
                      me: me,
                      onComment: () => _openComments(posts[i], me),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ]),
    );
  }
}

class _MomentCard extends StatelessWidget {
  final Post post;
  final AppUser me;
  final VoidCallback onComment;

  const _MomentCard({required this.post, required this.me, required this.onComment});

  @override
  Widget build(BuildContext context) {
    final myReaction = post.reactions[me.uid];
    final canDelete = post.authorId == me.uid || me.isAdmin;
    final grad = _statusGradients[post.bgIndex % _statusGradients.length];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
      child: Column(children: [
        // Thông tin người đăng
        Row(children: [
          GestureDetector(
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => UserProfileScreen(uid: post.authorId))),
            child: UserAvatar(
              avatar: post.authorAvatar,
              name: post.authorName,
              size: 40,
              presenceUid: post.authorId,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              StreamBuilder<AppUser?>(
                stream: UserService.instance.watch(post.authorId),
                builder: (_, us) => Row(mainAxisSize: MainAxisSize.min, children: [
                  Flexible(
                    child: Text(post.authorName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                  ),
                  if (us.data?.isAdmin ?? false) const AdminVerifiedBadge(size: 16),
                ]),
              ),
              Row(children: [
                Text(timeAgo(post.createdAt),
                    style: const TextStyle(color: AppColors.textDim, fontSize: 12)),
                const Text(' • ', style: TextStyle(color: AppColors.textDim, fontSize: 12)),
                _visibilityBadge(context, post, post.authorId == me.uid),
              ]),
            ]),
          ),
          if (canDelete)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: AppColors.textDim),
              onPressed: () async {
                final ok = await confirmDialog(
                    context, 'Xóa khoảnh khắc?', 'Bạn chắc chắn muốn xóa bài đăng này?',
                    ok: 'Xóa', danger: true);
                if (ok) await PostService.instance.delete(post.id);
              },
            )
          else
            IconButton(
              tooltip: 'Báo cáo nội dung vi phạm',
              icon: const Icon(Icons.flag_outlined, color: AppColors.textDim),
              onPressed: () async {
                final reason = await showDialog<String>(
                  context: context,
                  builder: (c) => SimpleDialog(
                    title: const Text('Báo cáo vi phạm'),
                    children: [
                      for (final r in [
                        'Nội dung đồi trụy / phản cảm',
                        'Cờ bạc / casino / lừa đảo',
                        'Vi phạm pháp luật / bạo lực',
                        'Spam / quấy rối',
                      ])
                        SimpleDialogOption(
                          onPressed: () => Navigator.pop(c, r),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Text(r),
                          ),
                        ),
                    ],
                  ),
                );
                if (reason != null) {
                  await ModerationService.instance.reportPost(
                    postId: post.id,
                    postAuthorName: post.authorName,
                    postCaption: post.caption,
                    reporterId: me.uid,
                    reporterName: me.displayName,
                    reason: reason,
                  );
                  if (context.mounted) {
                    showSnack(context, 'Đã gửi báo cáo vi phạm cho Admin xử lý!');
                  }
                }
              },
            ),
        ]),
        const SizedBox(height: 10),

        // Khung ảnh / trạng thái vuông kiểu Locket
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: 0.9,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(32),
                  gradient: post.isTextOnly
                      ? LinearGradient(
                          colors: grad, begin: Alignment.topLeft, end: Alignment.bottomRight)
                      : null,
                  border: Border.all(color: Colors.white.withValues(alpha: 0.15), width: 2),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withValues(alpha: 0.45),
                        blurRadius: 24,
                        offset: const Offset(0, 12)),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(fit: StackFit.expand, children: [
                  if (post.isTextOnly)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          post.caption,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                              height: 1.3),
                        ),
                      ),
                    )
                  else ...[
                    AppImage(post.image, fit: BoxFit.cover),
                    if (post.caption.isNotEmpty)
                      Positioned(
                        left: 14,
                        right: 14,
                        bottom: 14,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.62),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Text(post.caption,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15)),
                        ),
                      ),
                  ],
                  // Hiển thị tổng cảm xúc góc trên phải
                  if (post.reactions.isNotEmpty)
                    Positioned(
                      top: 12,
                      right: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          ...post.reactionCounts.entries
                              .take(3)
                              .map((e) => Text('${e.key} ', style: const TextStyle(fontSize: 14))),
                          Text('${post.reactions.length}',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13)),
                        ]),
                      ),
                    ),
                ]),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Thanh thả cảm xúc nhanh & bình luận
        GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          radius: 28,
          child: Row(children: [
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: AppConstants.reactions.map((emoji) {
                    final active = myReaction == emoji;
                    return GestureDetector(
                      onTap: () => PostService.instance.react(post, emoji),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: active ? AppColors.primary.withValues(alpha: 0.4) : null,
                          border: active ? Border.all(color: AppColors.primary, width: 1.5) : null,
                        ),
                        child: Text(emoji, style: const TextStyle(fontSize: 21)),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
            const SizedBox(width: 6),
            TextButton.icon(
              onPressed: onComment,
              icon: const Icon(Icons.mode_comment_outlined, size: 18),
              label: Text('${post.commentCount}'),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _visibilityBadge(BuildContext context, Post post, bool editable) {
    final (icon, label) = switch (post.visibility) {
      'private' => (Icons.lock_rounded, 'Riêng tư'),
      'friends' => (Icons.people_rounded, 'Bạn bè'),
      _ => (Icons.public_rounded, 'Công khai'),
    };
    final row = Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 13, color: AppColors.textDim),
      const SizedBox(width: 3),
      Text(label, style: const TextStyle(color: AppColors.textDim, fontSize: 12)),
    ]);
    if (!editable) return row;
    return PopupMenuButton<String>(
      tooltip: 'Đổi quyền riêng tư',
      onSelected: (v) => PostService.instance.updateVisibility(post.id, v),
      itemBuilder: (_) => const [
        PopupMenuItem(value: 'public', child: Text('🌍 Công khai')),
        PopupMenuItem(value: 'friends', child: Text('👥 Bạn bè')),
        PopupMenuItem(value: 'private', child: Text('🔒 Chỉ mình tôi')),
      ],
      child: row,
    );
  }
}

class _CreateMomentSheet extends StatefulWidget {
  final AppUser me;
  const _CreateMomentSheet({required this.me});

  @override
  State<_CreateMomentSheet> createState() => _CreateMomentSheetState();
}

class _CreateMomentSheetState extends State<_CreateMomentSheet> {
  final _caption = TextEditingController();
  String _image = '';
  int _bgIndex = 0;
  String _visibility = 'public';
  bool _busy = false;

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource src) async {
    try {
      final data = await ImageService.instance.pick(source: src, maxSize: 900, quality: 65);
      if (data != null && mounted) setState(() => _image = data);
    } catch (e) {
      if (mounted) showSnack(context, AuthService.errorText(e), error: true);
    }
  }

  Future<void> _submit() async {
    if (_image.isEmpty && _caption.text.trim().isEmpty) {
      showSnack(context, 'Hãy chọn ảnh hoặc nhập nội dung trạng thái', error: true);
      return;
    }
    final err = ModerationService.validateText(_caption.text);
    if (err != null) {
      showSnack(context, err, error: true);
      return;
    }
    setState(() => _busy = true);
    try {
      await PostService.instance.create(
        widget.me,
        image: _image,
        caption: _caption.text,
        bgIndex: _bgIndex,
        visibility: _visibility,
      );
      if (mounted) {
        Navigator.pop(context);
        showSnack(context, 'Đã đăng khoảnh khắc! ✨');
      }
    } catch (e) {
      if (mounted) showSnack(context, AuthService.errorText(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
                width: 40,
                height: 4,
                decoration:
                    BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(4))),
            const SizedBox(height: 14),
            const Text('Đăng khoảnh khắc',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            const SizedBox(height: 12),
            SegmentedButton<String>(
              showSelectedIcon: false,
              style: SegmentedButton.styleFrom(
                visualDensity: VisualDensity.compact,
                selectedBackgroundColor: AppColors.primary,
                selectedForegroundColor: Colors.white,
              ),
              segments: const [
                ButtonSegment(
                    value: 'public',
                    icon: Icon(Icons.public, size: 16),
                    label: Text('Công khai')),
                ButtonSegment(
                    value: 'friends',
                    icon: Icon(Icons.people, size: 16),
                    label: Text('Bạn bè')),
                ButtonSegment(
                    value: 'private',
                    icon: Icon(Icons.lock, size: 16),
                    label: Text('Riêng tư')),
              ],
              selected: {_visibility},
              onSelectionChanged: (v) => setState(() => _visibility = v.first),
            ),
            const SizedBox(height: 14),
            if (_image.isNotEmpty)
              Stack(children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: SizedBox(
                      height: 220, width: double.infinity, child: AppImage(_image, fit: BoxFit.cover)),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: IconButton.filled(
                    style: IconButton.styleFrom(backgroundColor: Colors.black54),
                    onPressed: () => setState(() => _image = ''),
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                ),
              ])
            else ...[
              Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pick(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt_rounded),
                    label: const Text('Chụp ảnh'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pick(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_rounded),
                    label: const Text('Thư viện'),
                  ),
                ),
              ]),
              const SizedBox(height: 12),
              const Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Hoặc chọn màu nền cho trạng thái chữ:',
                      style: TextStyle(color: AppColors.textDim, fontSize: 12.5))),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(_statusGradients.length, (i) {
                  final sel = i == _bgIndex;
                  return GestureDetector(
                    onTap: () => setState(() => _bgIndex = i),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(colors: _statusGradients[i]),
                        border: Border.all(
                            color: sel ? Colors.white : Colors.transparent, width: 3),
                      ),
                    ),
                  );
                }),
              ),
            ],
            const SizedBox(height: 14),
            TextField(
              controller: _caption,
              maxLines: 3,
              maxLength: 200,
              decoration: InputDecoration(
                hintText: _image.isEmpty ? 'Bạn đang nghĩ gì thế?...' : 'Thêm chú thích cho ảnh...',
              ),
            ),
            const SizedBox(height: 10),
            GradientButton(
              text: 'ĐĂNG NGAY',
              icon: Icons.send_rounded,
              loading: _busy,
              onPressed: _submit,
            ),
          ]),
        ),
      ),
    );
  }
}

class _CommentsSheet extends StatefulWidget {
  final Post post;
  final AppUser me;
  const _CommentsSheet({required this.post, required this.me});

  @override
  State<_CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<_CommentsSheet> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final t = _ctrl.text.trim();
    if (t.isEmpty) return;
    final err = ModerationService.validateText(t);
    if (err != null) {
      showSnack(context, err, error: true);
      return;
    }
    _ctrl.clear();
    await PostService.instance.addComment(widget.post.id, widget.me, t);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.65,
        child: Column(children: [
          const SizedBox(height: 10),
          Container(
              width: 40,
              height: 4,
              decoration:
                  BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(4))),
          const Padding(
            padding: EdgeInsets.all(14),
            child: Text('Bình luận', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
          ),
          Expanded(
            child: StreamBuilder<List<Comment>>(
              stream: PostService.instance.watchComments(widget.post.id),
              builder: (_, s) {
                final list = s.data ?? [];
                if (list.isEmpty) {
                  return const Center(
                      child: Text('Hãy là người đầu tiên bình luận!',
                          style: TextStyle(color: AppColors.textDim)));
                }
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  itemCount: list.length,
                  itemBuilder: (_, i) {
                    final c = list[i];
                    final canDel = c.authorId == widget.me.uid ||
                        widget.post.authorId == widget.me.uid ||
                        widget.me.isAdmin;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: UserAvatar(avatar: c.authorAvatar, name: c.authorName, size: 36),
                      title: Row(children: [
                        Text(c.authorName,
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                        const SizedBox(width: 8),
                        Text(timeAgo(c.createdAt),
                            style: const TextStyle(color: AppColors.textDim, fontSize: 11)),
                      ]),
                      subtitle: Text(c.text),
                      trailing: canDel
                          ? IconButton(
                              icon: const Icon(Icons.delete_outline,
                                  size: 18, color: AppColors.textDim),
                              onPressed: () =>
                                  PostService.instance.deleteComment(widget.post.id, c.id),
                            )
                          : null,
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
                    controller: _ctrl,
                    decoration: const InputDecoration(hintText: 'Viết bình luận...'),
                    onSubmitted: (_) => _send(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  style: IconButton.styleFrom(backgroundColor: AppColors.primary),
                  onPressed: _send,
                  icon: const Icon(Icons.send_rounded, color: Colors.white),
                ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}
