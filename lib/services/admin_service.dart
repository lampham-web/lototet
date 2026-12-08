import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';
import '../models/post.dart';
import '../models/room.dart';
import 'notification_service.dart';

class AdminStats {
  final int users, rooms, posts, pendingOrders, openReports, openTickets;
  AdminStats(
      this.users, this.rooms, this.posts, this.pendingOrders, this.openReports, this.openTickets);
}

class SupportTicket {
  final String id;
  final String userId;
  final String userName;
  final String userEmail;
  final String title;
  final String message;
  final String status; // open | resolved
  final DateTime? createdAt;

  SupportTicket({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userEmail,
    required this.title,
    required this.message,
    required this.status,
    required this.createdAt,
  });

  factory SupportTicket.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return SupportTicket(
      id: d.id,
      userId: (m['userId'] ?? '') as String,
      userName: (m['userName'] ?? '') as String,
      userEmail: (m['userEmail'] ?? '') as String,
      title: (m['title'] ?? 'Yêu cầu hỗ trợ') as String,
      message: (m['message'] ?? '') as String,
      status: (m['status'] ?? 'open') as String,
      createdAt: tsToDate(m['createdAt']) ?? DateTime.now(),
    );
  }
}

class ContentReport {
  final String id;
  final String postId;
  final String postAuthorName;
  final String postCaption;
  final String reporterId;
  final String reporterName;
  final String reason;
  final String status; // open | resolved
  final DateTime? createdAt;

  ContentReport({
    required this.id,
    required this.postId,
    required this.postAuthorName,
    required this.postCaption,
    required this.reporterId,
    required this.reporterName,
    required this.reason,
    required this.status,
    required this.createdAt,
  });

  factory ContentReport.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return ContentReport(
      id: d.id,
      postId: (m['postId'] ?? '') as String,
      postAuthorName: (m['postAuthorName'] ?? '') as String,
      postCaption: (m['postCaption'] ?? '') as String,
      reporterId: (m['reporterId'] ?? '') as String,
      reporterName: (m['reporterName'] ?? '') as String,
      reason: (m['reason'] ?? '') as String,
      status: (m['status'] ?? 'open') as String,
      createdAt: tsToDate(m['createdAt']) ?? DateTime.now(),
    );
  }
}

class AdminService {
  AdminService._();
  static final instance = AdminService._();

  final _db = FirebaseFirestore.instance;

  Future<AdminStats> stats() async {
    Future<int> count(Query q) async => (await q.count().get()).count ?? 0;
    final r = await Future.wait([
      count(_db.collection('users')),
      count(_db.collection('rooms')),
      count(_db.collection('posts')),
      count(_db.collection('coin_orders').where('status', isEqualTo: 'pending')),
      count(_db.collection('reports').where('status', isEqualTo: 'open')),
      count(_db.collection('support_tickets').where('status', isEqualTo: 'open')),
    ]);
    return AdminStats(r[0], r[1], r[2], r[3], r[4], r[5]);
  }

  Stream<List<AppUser>> watchUsers({int limit = 300}) => _db
      .collection('users')
      .orderBy('createdAt', descending: true)
      .limit(limit)
      .snapshots()
      .map((s) => s.docs.map(AppUser.fromDoc).toList());

  Future<void> setCoins(String uid, int coins) =>
      _db.collection('users').doc(uid).update({'coins': coins});

  Future<void> addCoins(String uid, int amount) =>
      _db.collection('users').doc(uid).update({'coins': FieldValue.increment(amount)});

  Future<void> setBanned(String uid, bool banned) =>
      _db.collection('users').doc(uid).update({'banned': banned});

  Future<void> setRole(String uid, String role) =>
      _db.collection('users').doc(uid).update({'role': role});

  Future<void> deleteUserData(String uid) => _db.collection('users').doc(uid).delete();

  Stream<List<CoinOrder>> watchOrders(String status) => _db
      .collection('coin_orders')
      .where('status', isEqualTo: status)
      .snapshots()
      .map((s) {
        final l = s.docs.map(CoinOrder.fromDoc).toList();
        l.sort((a, b) => b.createdAt!.compareTo(a.createdAt!));
        return l;
      });

  Future<void> approveOrder(CoinOrder o) async {
    final orderRef = _db.collection('coin_orders').doc(o.id);
    final userRef = _db.collection('users').doc(o.userId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(orderRef);
      if (snap.data()?['status'] != 'pending') throw Exception('Đơn đã được xử lý');
      tx.update(orderRef, {'status': 'approved', 'processedAt': FieldValue.serverTimestamp()});
      tx.update(userRef, {'coins': FieldValue.increment(o.coins)});
    });
    await NotificationService.instance.send(
      toUid: o.userId,
      title: 'Nạp xu thành công!',
      body: 'Đơn nạp ${o.code} (+${o.coins} xu) đã được Admin duyệt và cộng vào tài khoản.',
      type: 'coin',
    );
  }

  Future<void> rejectOrder(CoinOrder o) => _db
      .collection('coin_orders')
      .doc(o.id)
      .update({'status': 'rejected', 'processedAt': FieldValue.serverTimestamp()});

  Stream<List<Room>> watchRooms() => _db
      .collection('rooms')
      .orderBy('createdAt', descending: true)
      .limit(100)
      .snapshots()
      .map((s) => s.docs.map(Room.fromDoc).toList());

  Future<void> deleteRoom(String id) => _db.collection('rooms').doc(id).delete();

  Stream<List<Post>> watchPosts() => _db
      .collection('posts')
      .orderBy('createdAt', descending: true)
      .limit(100)
      .snapshots()
      .map((s) => s.docs.map(Post.fromDoc).toList());

  Future<void> deletePost(String id) => _db.collection('posts').doc(id).delete();

  Stream<List<ContentReport>> watchReports({String status = 'open'}) => _db
      .collection('reports')
      .where('status', isEqualTo: status)
      .snapshots()
      .map((s) {
        final l = s.docs.map(ContentReport.fromDoc).toList();
        l.sort((a, b) => b.createdAt!.compareTo(a.createdAt!));
        return l;
      });

  Future<void> resolveReport(String reportId) => _db
      .collection('reports')
      .doc(reportId)
      .update({'status': 'resolved', 'resolvedAt': FieldValue.serverTimestamp()});

  Future<void> deleteReportedPost(ContentReport r) async {
    final batch = _db.batch();
    if (r.postId.isNotEmpty) {
      batch.delete(_db.collection('posts').doc(r.postId));
    }
    batch.update(_db.collection('reports').doc(r.id), {
      'status': 'resolved',
      'action': 'post_deleted',
      'resolvedAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  Stream<List<SupportTicket>> watchTickets({String status = 'open'}) => _db
      .collection('support_tickets')
      .where('status', isEqualTo: status)
      .snapshots()
      .map((s) {
        final l = s.docs.map(SupportTicket.fromDoc).toList();
        l.sort((a, b) => b.createdAt!.compareTo(a.createdAt!));
        return l;
      });

  Future<void> resolveTicket(String id) => _db
      .collection('support_tickets')
      .doc(id)
      .update({'status': 'resolved', 'resolvedAt': FieldValue.serverTimestamp()});

  Future<void> saveBank(Map<String, dynamic> data) =>
      _db.collection('config').doc('app').set(data, SetOptions(merge: true));
}
