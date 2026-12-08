import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import '../core/utils.dart';
import '../models/app_user.dart';
import '../models/post.dart';
import 'user_service.dart';

class BankConfig {
  final String bankId; // mã ngân hàng VietQR, vd: MB, VCB, TCB, ACB
  final String accountNo;
  final String accountName;
  final String note;
  const BankConfig(this.bankId, this.accountNo, this.accountName, this.note);

  factory BankConfig.fromMap(Map<String, dynamic>? m) => BankConfig(
        (m?['bankId'] ?? 'MB') as String,
        (m?['accountNo'] ?? '0000000000') as String,
        (m?['accountName'] ?? 'ADMIN LOTO') as String,
        (m?['note'] ?? 'Chuyển khoản đúng nội dung, xu sẽ được cộng sau khi admin duyệt.') as String,
      );

  String qrUrl(int amount, String content) =>
      'https://img.vietqr.io/image/$bankId-$accountNo-compact2.png'
      '?amount=$amount&addInfo=${Uri.encodeComponent(content)}'
      '&accountName=${Uri.encodeComponent(accountName)}';
}

class ShopService {
  ShopService._();
  static final instance = ShopService._();

  final _db = FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get orders => _db.collection('coin_orders');
  DocumentReference<Map<String, dynamic>> get configRef => _db.collection('config').doc('app');

  Stream<BankConfig> watchBank() =>
      configRef.snapshots().map((d) => BankConfig.fromMap(d.data()));

  Future<CoinOrder> createOrder(AppUser me, CoinPackage pkg) async {
    final code = 'LOTO${randomCode(6)}';
    final ref = await orders.add({
      'userId': me.uid,
      'userName': me.displayName,
      'userEmail': me.email,
      'coins': pkg.coins,
      'price': pkg.price,
      'code': code,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
    return CoinOrder(
      id: ref.id,
      userId: me.uid,
      userName: me.displayName,
      userEmail: me.email,
      coins: pkg.coins,
      price: pkg.price,
      code: code,
      status: 'pending',
      createdAt: DateTime.now(),
    );
  }

  Stream<List<CoinOrder>> watchMyOrders() => orders
      .where('userId', isEqualTo: UserService.instance.myId)
      .snapshots()
      .map((s) {
        final l = s.docs.map(CoinOrder.fromDoc).toList();
        l.sort((a, b) => b.createdAt!.compareTo(a.createdAt!));
        return l;
      });

  Future<void> cancelOrder(String id) => orders.doc(id).delete();
}
