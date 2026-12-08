import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';
import 'user_service.dart';

class AppNotification {
  final String id;
  final String title;
  final String body;
  final String type; // coin | friend | invite | system
  final bool read;
  final DateTime? createdAt;

  AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.read,
    required this.createdAt,
  });

  factory AppNotification.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return AppNotification(
      id: d.id,
      title: (m['title'] ?? 'Thông báo') as String,
      body: (m['body'] ?? '') as String,
      type: (m['type'] ?? 'system') as String,
      read: (m['read'] ?? false) as bool,
      createdAt: tsToDate(m['createdAt']) ?? DateTime.now(),
    );
  }
}

class NotificationService {
  NotificationService._();
  static final instance = NotificationService._();

  final _db = FirebaseFirestore.instance;
  String get _me => UserService.instance.myId;

  CollectionReference<Map<String, dynamic>> _col(String uid) =>
      _db.collection('users').doc(uid).collection('notifications');

  Stream<List<AppNotification>> watchMine() => _col(_me)
      .orderBy('createdAt', descending: true)
      .limit(50)
      .snapshots()
      .map((s) => s.docs.map(AppNotification.fromDoc).toList());

  Stream<int> watchUnreadCount() => _col(_me)
      .where('read', isEqualTo: false)
      .snapshots()
      .map((s) => s.docs.length);

  Future<void> send({
    required String toUid,
    required String title,
    required String body,
    String type = 'system',
  }) async {
    try {
      await _col(toUid).add({
        'title': title,
        'body': body,
        'type': type,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }

  Future<void> markRead(String id) => _col(_me).doc(id).update({'read': true});

  Future<void> markAllRead() async {
    final snap = await _col(_me).where('read', isEqualTo: false).get();
    if (snap.docs.isEmpty) return;
    final batch = _db.batch();
    for (final d in snap.docs) {
      batch.update(d.reference, {'read': true});
    }
    await batch.commit();
  }

  Future<void> delete(String id) => _col(_me).doc(id).delete();
}
