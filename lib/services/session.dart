import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../core/constants.dart';
import '../models/app_user.dart';
import 'playtime_service.dart';
import 'presence_service.dart';

/// Phiên đăng nhập hiện tại + hồ sơ người dùng realtime.
class Session extends ChangeNotifier {
  User? firebaseUser;
  AppUser? user;
  bool loading = true;

  StreamSubscription? _authSub;
  StreamSubscription? _userSub;

  bool get loggedIn => firebaseUser != null;

  void start() {
    _authSub = FirebaseAuth.instance.authStateChanges().listen((u) {
      firebaseUser = u;
      _userSub?.cancel();
      user = null;
      if (u == null) {
        PlaytimeService.instance.stop();
        loading = false;
        notifyListeners();
        return;
      }
      loading = true;
      notifyListeners();
      PresenceService.instance.start();
      _userSub = FirebaseFirestore.instance
          .collection('users')
          .doc(u.uid)
          .snapshots()
          .listen((d) async {
        if (!d.exists) {
          // Tạo hồ sơ nếu chưa có (vd: đăng ký bị gián đoạn)
          await Future.delayed(const Duration(seconds: 2));
          final again = await d.reference.get();
          if (!again.exists && FirebaseAuth.instance.currentUser?.uid == u.uid) {
            final email = (u.email ?? '').toLowerCase();
            final name = u.displayName ?? email.split('@').first;
            await d.reference.set({
              'displayName': name,
              'displayNameLower': name.toLowerCase(),
              'email': email,
              'avatar': '',
              'bio': '',
              'coins': AppConstants.defaultCoins,
              'role': AppConstants.adminEmails.contains(email) ? 'admin' : 'user',
              'banned': false,
              'gamesPlayed': 0,
              'gamesWon': 0,
              'totalWinnings': 0,
              'unlockedTemplates': <String>[],
              'createdAt': FieldValue.serverTimestamp(),
            });
          }
          return;
        }
        user = AppUser.fromDoc(d);
        PlaytimeService.instance.startForUser(uid: user!.uid, isUnder18: user!.isUnder18);
        loading = false;
        notifyListeners();
      }, onError: (e) {
        debugPrint('user stream error $e');
        loading = false;
        notifyListeners();
      });
    });
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _userSub?.cancel();
    super.dispose();
  }
}
