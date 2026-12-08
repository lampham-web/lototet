import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';
import '../models/post.dart';
import 'user_service.dart';

class PostService {
  PostService._();
  static final instance = PostService._();

  final _db = FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get posts => _db.collection('posts');
  String get _me => UserService.instance.myId;

  /// Lấy các khoảnh khắc gần đây (lọc theo bạn bè ở client để không cần index).
  Stream<List<Post>> watchRecent({int limit = 150}) => posts
      .orderBy('createdAt', descending: true)
      .limit(limit)
      .snapshots()
      .map((s) => s.docs.map(Post.fromDoc).toList());

  Stream<List<Post>> watchByUser(String uid) => posts
      .where('authorId', isEqualTo: uid)
      .snapshots()
      .map((s) {
        final l = s.docs.map(Post.fromDoc).toList();
        l.sort((a, b) => b.createdAt!.compareTo(a.createdAt!));
        return l;
      });

  Future<void> create(
    AppUser me, {
    String image = '',
    String caption = '',
    int bgIndex = 0,
    String visibility = 'public',
  }) =>
      posts.add({
        'authorId': me.uid,
        'authorName': me.displayName,
        'authorAvatar': me.avatar,
        'image': image,
        'caption': caption.trim(),
        'bgIndex': bgIndex,
        'visibility': visibility,
        'reactions': <String, String>{},
        'commentCount': 0,
        'createdAt': FieldValue.serverTimestamp(),
      });

  Future<void> updateVisibility(String postId, String visibility) =>
      posts.doc(postId).update({'visibility': visibility});

  Future<void> delete(String postId) => posts.doc(postId).delete();

  Future<void> react(Post post, String emoji) async {
    final current = post.reactions[_me];
    if (current == emoji) {
      await posts.doc(post.id).update({'reactions.$_me': FieldValue.delete()});
    } else {
      await posts.doc(post.id).update({'reactions.$_me': emoji});
    }
  }

  Stream<List<Comment>> watchComments(String postId) => posts
      .doc(postId)
      .collection('comments')
      .orderBy('createdAt')
      .snapshots()
      .map((s) => s.docs.map(Comment.fromDoc).toList());

  Future<void> addComment(String postId, AppUser me, String text) async {
    final batch = _db.batch();
    batch.set(posts.doc(postId).collection('comments').doc(), {
      'authorId': me.uid,
      'authorName': me.displayName,
      'authorAvatar': me.avatar,
      'text': text.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.update(posts.doc(postId), {'commentCount': FieldValue.increment(1)});
    await batch.commit();
  }

  Future<void> deleteComment(String postId, String commentId) async {
    final batch = _db.batch();
    batch.delete(posts.doc(postId).collection('comments').doc(commentId));
    batch.update(posts.doc(postId), {'commentCount': FieldValue.increment(-1)});
    await batch.commit();
  }
}
