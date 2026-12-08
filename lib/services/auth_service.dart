import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../core/constants.dart';
import 'playtime_service.dart';
import 'presence_service.dart';

class AuthService {
  AuthService._();
  static final instance = AuthService._();

  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;

  Stream<User?> get authChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;
  String get uid => _auth.currentUser!.uid;

  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String birthDate,
    required String phoneNumber,
    required bool isUnder18,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(), password: password);
    await cred.user!.updateDisplayName(name.trim());
    final lower = email.trim().toLowerCase();
    await _db.collection('users').doc(cred.user!.uid).set({
      'displayName': name.trim(),
      'displayNameLower': name.trim().toLowerCase(),
      'email': lower,
      'avatar': '',
      'bio': '',
      'birthDate': birthDate,
      'isUnder18': isUnder18,
      'phoneNumber': phoneNumber,
      'phoneVerified': false,
      'emailVerified': false,
      'coins': AppConstants.defaultCoins,
      'role': AppConstants.adminEmails.contains(lower) ? 'admin' : 'user',
      'banned': false,
      'gamesPlayed': 0,
      'gamesWon': 0,
      'totalWinnings': 0,
      'unlockedTemplates': <String>[],
      'createdAt': FieldValue.serverTimestamp(),
    });
    try {
      await _auth.setLanguageCode('vi');
      await cred.user!.sendEmailVerification();
    } catch (_) {}
  }

  Future<void> sendEmailVerification() async {
    final user = _auth.currentUser;
    if (user == null) return;
    await _auth.setLanguageCode('vi');
    await user.sendEmailVerification();
  }

  Future<bool> checkEmailVerified() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    await user.reload();
    final verified = _auth.currentUser?.emailVerified ?? false;
    if (verified) {
      await _db.collection('users').doc(user.uid).update({'emailVerified': true});
    }
    return verified;
  }

  Future<void> saveVerifiedPhone(String phone) async {
    final user = _auth.currentUser;
    if (user == null) return;
    await _db.collection('users').doc(user.uid).update({
      'phoneNumber': phone,
      'phoneVerified': true,
    });
  }

  Future<void> login(String email, String password) async {
    await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
  }

  Future<void> _ensureUserDoc(User user) async {
    final ref = _db.collection('users').doc(user.uid);
    final snap = await ref.get();
    if (snap.exists) return;
    final lower = (user.email ?? '').trim().toLowerCase();
    final name = (user.displayName ?? '').trim().isNotEmpty
        ? user.displayName!.trim()
        : (lower.contains('@') ? lower.split('@').first : 'Người chơi');
    await ref.set({
      'displayName': name,
      'displayNameLower': name.toLowerCase(),
      'email': lower,
      'avatar': user.photoURL ?? '',
      'bio': '',
      'coins': AppConstants.defaultCoins,
      'role': AppConstants.adminEmails.contains(lower) ? 'admin' : 'user',
      'banned': false,
      'gamesPlayed': 0,
      'gamesWon': 0,
      'totalWinnings': 0,
      'unlockedTemplates': <String>[],
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> loginWithGoogle() async {
    final provider = GoogleAuthProvider();
    final cred = kIsWeb
        ? await _auth.signInWithPopup(provider)
        : await _auth.signInWithProvider(provider);
    if (cred.user != null) await _ensureUserDoc(cred.user!);
  }

  Future<void> loginWithFacebook() async {
    final provider = FacebookAuthProvider()..addScope('email');
    final cred = kIsWeb
        ? await _auth.signInWithPopup(provider)
        : await _auth.signInWithProvider(provider);
    if (cred.user != null) await _ensureUserDoc(cred.user!);
  }

  Future<void> sendPasswordReset(String email) async {
    await _auth.setLanguageCode('vi');
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<void> changePassword(String current, String newPass) async {
    final user = _auth.currentUser!;
    final cred = EmailAuthProvider.credential(email: user.email!, password: current);
    await user.reauthenticateWithCredential(cred);
    await user.updatePassword(newPass);
  }

  Future<void> logout() async {
    PlaytimeService.instance.stop();
    await PresenceService.instance.goOffline();
    await _auth.signOut();
  }

  /// Dịch lỗi Firebase sang tiếng Việt.
  static String errorText(Object e) {
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'invalid-email':
          return 'Email không hợp lệ';
        case 'user-disabled':
          return 'Tài khoản đã bị vô hiệu hóa';
        case 'user-not-found':
          return 'Không tìm thấy tài khoản';
        case 'wrong-password':
        case 'invalid-credential':
          return 'Email hoặc mật khẩu không đúng';
        case 'email-already-in-use':
          return 'Email này đã được đăng ký';
        case 'weak-password':
          return 'Mật khẩu quá yếu (tối thiểu 6 ký tự)';
        case 'too-many-requests':
          return 'Thử quá nhiều lần, vui lòng đợi một lát';
        case 'network-request-failed':
          return 'Lỗi kết nối mạng';
        case 'requires-recent-login':
          return 'Vui lòng đăng nhập lại để thực hiện';
        case 'popup-closed-by-user':
          return 'Bạn đã đóng cửa sổ đăng nhập';
        case 'operation-not-allowed':
          return 'Phương thức đăng nhập này chưa được bật trên Firebase Console (Authentication → Sign-in method)';
        case 'account-exists-with-different-credential':
          return 'Email này đã được đăng ký bằng phương thức đăng nhập khác';
        default:
          return e.message ?? 'Đã có lỗi xảy ra';
      }
    }
    if (e is FirebaseException) return e.message ?? e.code;
    var s = e.toString();
    for (final prefix in [
      'Error: Dart exception: ',
      'Dart exception: ',
      'Exception: ',
      'Error: ',
    ]) {
      while (s.startsWith(prefix)) {
        s = s.substring(prefix.length);
      }
    }
    return s.trim();
  }
}
