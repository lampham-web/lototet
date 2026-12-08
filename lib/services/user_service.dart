import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/app_user.dart';

class UserService {
  UserService._();
  static final instance = UserService._();

  final _db = FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get users => _db.collection('users');

  String get myId => FirebaseAuth.instance.currentUser!.uid;

  Stream<AppUser?> watch(String uid) =>
      users.doc(uid).snapshots().map((d) => d.exists ? AppUser.fromDoc(d) : null);

  Future<AppUser?> get(String uid) async {
    final d = await users.doc(uid).get();
    return d.exists ? AppUser.fromDoc(d) : null;
  }

  Stream<List<String>> watchUnlockedTemplates(String uid) => users.doc(uid).snapshots().map(
      (d) => ((d.data()?['unlockedTemplates'] as List?) ?? []).map((e) => e.toString()).toList());

  Future<void> updateProfile({String? name, String? bio, String? avatar}) async {
    final data = <String, dynamic>{};
    if (name != null) {
      data['displayName'] = name.trim();
      data['displayNameLower'] = name.trim().toLowerCase();
      await FirebaseAuth.instance.currentUser?.updateDisplayName(name.trim());
    }
    if (bio != null) data['bio'] = bio.trim();
    if (avatar != null) data['avatar'] = avatar;
    if (data.isNotEmpty) await users.doc(myId).update(data);
  }

  /// Tìm kiếm theo tên (tiền tố) hoặc email chính xác.
  Future<List<AppUser>> search(String query) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return [];
    final results = <String, AppUser>{};
    final byName = await users
        .orderBy('displayNameLower')
        .startAt([q])
        .endAt(['$q\uf8ff'])
        .limit(20)
        .get();
    for (final d in byName.docs) {
      results[d.id] = AppUser.fromDoc(d);
    }
    if (q.contains('@')) {
      final byEmail = await users.where('email', isEqualTo: q).limit(5).get();
      for (final d in byEmail.docs) {
        results[d.id] = AppUser.fromDoc(d);
      }
    }
    results.remove(myId);
    return results.values.toList();
  }

  /// Trừ xu (giao dịch an toàn). Trả về false nếu không đủ xu.
  Future<void> spendCoins(int amount) async {
    final ref = users.doc(myId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      final coins = (snap.data()?['coins'] ?? 0) as int;
      if (coins < amount) throw Exception('Không đủ xu! Hãy nạp thêm xu.');
      tx.update(ref, {'coins': coins - amount});
    });
  }

  Future<void> unlockTemplate(String templateId, int price) async {
    final ref = users.doc(myId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      final coins = (snap.data()?['coins'] ?? 0) as int;
      if (coins < price) throw Exception('Không đủ xu để mở khóa mẫu này');
      tx.update(ref, {
        'coins': coins - price,
        'unlockedTemplates': FieldValue.arrayUnion([templateId]),
      });
    });
  }

  /// Điểm danh nhận xu hằng ngày (+5.000 xu). Trả về số xu nhận được.
  Future<int> dailyCheckIn() async {
    final ref = users.doc(myId);
    final today = DateTime.now().toIso8601String().substring(0, 10);
    return _db.runTransaction<int>((tx) async {
      final snap = await tx.get(ref);
      final data = snap.data() ?? {};
      if (data['lastCheckIn'] == today) {
        throw Exception('Hôm nay bạn đã điểm danh rồi! Quay lại vào ngày mai nhé.');
      }
      final streak = ((data['checkInStreak'] ?? 0) as int) + 1;
      final reward = 5000 + ((streak - 1) % 7) * 1000;
      tx.update(ref, {
        'coins': ((data['coins'] ?? 0) as int) + reward,
        'lastCheckIn': today,
        'checkInStreak': streak,
      });
      return reward;
    });
  }

  /// Vòng quay may mắn miễn phí 1 lần/ngày.
  Future<void> claimLuckySpin(int reward) async {
    final ref = users.doc(myId);
    final today = DateTime.now().toIso8601String().substring(0, 10);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      final data = snap.data() ?? {};
      if (data['lastSpin'] == today) {
        throw Exception('Hôm nay bạn đã hết lượt quay miễn phí!');
      }
      tx.update(ref, {
        'coins': ((data['coins'] ?? 0) as int) + reward,
        'lastSpin': today,
      });
    });
  }

  Stream<List<AppUser>> watchTopByCoins({int limit = 30}) => users
      .orderBy('coins', descending: true)
      .limit(limit)
      .snapshots()
      .map((s) => s.docs.map(AppUser.fromDoc).toList());

  Stream<List<AppUser>> watchTopByWins({int limit = 30}) => users
      .orderBy('gamesWon', descending: true)
      .limit(limit)
      .snapshots()
      .map((s) => s.docs.map(AppUser.fromDoc).toList());
}
