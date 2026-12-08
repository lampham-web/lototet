import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';
import '../models/post.dart';
import 'notification_service.dart';
import 'user_service.dart';

enum FriendStatus { none, friends, requestSent, requestReceived }

class FriendService {
  FriendService._();
  static final instance = FriendService._();

  final _db = FirebaseFirestore.instance;
  String get _me => UserService.instance.myId;

  CollectionReference<Map<String, dynamic>> get _requests => _db.collection('friend_requests');
  CollectionReference<Map<String, dynamic>> _friendsOf(String uid) =>
      _db.collection('users').doc(uid).collection('friends');

  Stream<List<String>> watchFriendIds([String? uid]) =>
      _friendsOf(uid ?? _me).snapshots().map((s) => s.docs.map((d) => d.id).toList());

  Stream<List<FriendRequest>> watchIncoming() => _requests
      .where('toId', isEqualTo: _me)
      .snapshots()
      .map((s) => s.docs.map(FriendRequest.fromDoc).toList());

  Stream<List<FriendRequest>> watchOutgoing() => _requests
      .where('fromId', isEqualTo: _me)
      .snapshots()
      .map((s) => s.docs.map(FriendRequest.fromDoc).toList());

  /// Kết hợp 3 nguồn (bạn bè / đã gửi / đã nhận) thành 1 stream trạng thái.
  Stream<FriendStatus> watchStatus(String other) {
    late StreamController<FriendStatus> ctrl;
    final subs = <StreamSubscription>[];
    bool isFriend = false, sent = false, recv = false;
    void emit() {
      if (ctrl.isClosed) return;
      ctrl.add(isFriend
          ? FriendStatus.friends
          : sent
              ? FriendStatus.requestSent
              : recv
                  ? FriendStatus.requestReceived
                  : FriendStatus.none);
    }

    ctrl = StreamController<FriendStatus>(
      onListen: () {
        subs.add(_friendsOf(_me).doc(other).snapshots().listen((d) {
          isFriend = d.exists;
          emit();
        }));
        subs.add(_requests.doc('${_me}_$other').snapshots().listen((d) {
          sent = d.exists;
          emit();
        }));
        subs.add(_requests.doc('${other}_$_me').snapshots().listen((d) {
          recv = d.exists;
          emit();
        }));
      },
      onCancel: () {
        for (final s in subs) {
          s.cancel();
        }
      },
    );
    return ctrl.stream;
  }

  Future<FriendStatus> statusWith(String other) async {
    final f = await _friendsOf(_me).doc(other).get();
    if (f.exists) return FriendStatus.friends;
    final sent = await _requests.doc('${_me}_$other').get();
    if (sent.exists) return FriendStatus.requestSent;
    final recv = await _requests.doc('${other}_$_me').get();
    if (recv.exists) return FriendStatus.requestReceived;
    return FriendStatus.none;
  }

  Future<void> sendRequest(AppUser me, AppUser to) async {
    // Nếu người kia đã gửi lời mời -> chấp nhận luôn
    final reverse = await _requests.doc('${to.uid}_${me.uid}').get();
    if (reverse.exists) {
      await accept(FriendRequest.fromDoc(reverse));
      return;
    }
    await _requests.doc('${me.uid}_${to.uid}').set({
      'fromId': me.uid,
      'fromName': me.displayName,
      'fromAvatar': me.avatar,
      'toId': to.uid,
      'toName': to.displayName,
      'toAvatar': to.avatar,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await NotificationService.instance.send(
      toUid: to.uid,
      title: 'Lời mời kết bạn mới',
      body: '${me.displayName} đã gửi lời mời kết bạn cho bạn.',
      type: 'friend',
    );
  }

  Future<void> cancelRequest(String to) => _requests.doc('${_me}_$to').delete();

  Future<void> decline(FriendRequest r) => _requests.doc(r.id).delete();

  Future<void> accept(FriendRequest r) async {
    final batch = _db.batch();
    batch.set(_friendsOf(r.fromId).doc(r.toId), {'since': FieldValue.serverTimestamp()});
    batch.set(_friendsOf(r.toId).doc(r.fromId), {'since': FieldValue.serverTimestamp()});
    batch.delete(_requests.doc(r.id));
    await batch.commit();
  }

  Future<void> unfriend(String other) async {
    final batch = _db.batch();
    batch.delete(_friendsOf(_me).doc(other));
    batch.delete(_friendsOf(other).doc(_me));
    await batch.commit();
  }
}
