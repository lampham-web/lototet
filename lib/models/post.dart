import 'package:cloud_firestore/cloud_firestore.dart';

import 'app_user.dart';

class Post {
  final String id;
  final String authorId;
  final String authorName;
  final String authorAvatar;
  final String image; // có thể rỗng nếu là trạng thái chữ
  final String caption;
  final int bgIndex; // nền gradient cho trạng thái chữ
  final String visibility; // public | friends | private
  final Map<String, String> reactions; // uid -> emoji
  final int commentCount;
  final DateTime? createdAt;

  Post({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.authorAvatar,
    required this.image,
    required this.caption,
    required this.bgIndex,
    this.visibility = 'public',
    required this.reactions,
    required this.commentCount,
    required this.createdAt,
  });

  bool get isTextOnly => image.isEmpty;

  Map<String, int> get reactionCounts {
    final map = <String, int>{};
    for (final e in reactions.values) {
      map[e] = (map[e] ?? 0) + 1;
    }
    return map;
  }

  factory Post.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return Post(
      id: d.id,
      authorId: (m['authorId'] ?? '') as String,
      authorName: (m['authorName'] ?? '') as String,
      authorAvatar: (m['authorAvatar'] ?? '') as String,
      image: (m['image'] ?? '') as String,
      caption: (m['caption'] ?? '') as String,
      bgIndex: (m['bgIndex'] ?? 0) as int,
      visibility: (m['visibility'] ?? 'public') as String,
      reactions: Map<String, String>.from(m['reactions'] ?? {}),
      commentCount: (m['commentCount'] ?? 0) as int,
      createdAt: tsToDate(m['createdAt']) ?? DateTime.now(),
    );
  }
}

class Comment {
  final String id;
  final String authorId;
  final String authorName;
  final String authorAvatar;
  final String text;
  final DateTime? createdAt;

  Comment(this.id, this.authorId, this.authorName, this.authorAvatar, this.text, this.createdAt);

  factory Comment.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return Comment(
      d.id,
      (m['authorId'] ?? '') as String,
      (m['authorName'] ?? '') as String,
      (m['authorAvatar'] ?? '') as String,
      (m['text'] ?? '') as String,
      tsToDate(m['createdAt']) ?? DateTime.now(),
    );
  }
}

class CoinOrder {
  final String id;
  final String userId;
  final String userName;
  final String userEmail;
  final int coins;
  final int price;
  final String code;
  final String status; // pending | approved | rejected
  final DateTime? createdAt;

  CoinOrder({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userEmail,
    required this.coins,
    required this.price,
    required this.code,
    required this.status,
    required this.createdAt,
  });

  factory CoinOrder.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return CoinOrder(
      id: d.id,
      userId: (m['userId'] ?? '') as String,
      userName: (m['userName'] ?? '') as String,
      userEmail: (m['userEmail'] ?? '') as String,
      coins: (m['coins'] ?? 0) as int,
      price: (m['price'] ?? 0) as int,
      code: (m['code'] ?? '') as String,
      status: (m['status'] ?? 'pending') as String,
      createdAt: tsToDate(m['createdAt']) ?? DateTime.now(),
    );
  }
}

class FriendRequest {
  final String id;
  final String fromId;
  final String fromName;
  final String fromAvatar;
  final String toId;
  final String toName;
  final String toAvatar;
  final DateTime? createdAt;

  FriendRequest({
    required this.id,
    required this.fromId,
    required this.fromName,
    required this.fromAvatar,
    required this.toId,
    required this.toName,
    required this.toAvatar,
    required this.createdAt,
  });

  factory FriendRequest.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return FriendRequest(
      id: d.id,
      fromId: (m['fromId'] ?? '') as String,
      fromName: (m['fromName'] ?? '') as String,
      fromAvatar: (m['fromAvatar'] ?? '') as String,
      toId: (m['toId'] ?? '') as String,
      toName: (m['toName'] ?? '') as String,
      toAvatar: (m['toAvatar'] ?? '') as String,
      createdAt: tsToDate(m['createdAt']),
    );
  }
}
