import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Kiểm soát thời gian chơi theo quy định:
/// - Người dưới 18 tuổi: tối đa 60 phút/trò chơi/ngày (và tổng 180 phút/ngày tất cả trò chơi).
/// - Mọi người chơi: khuyến cáo sức khỏe 180 phút/ngày.
class PlaytimeService extends ChangeNotifier {
  PlaytimeService._();
  static final instance = PlaytimeService._();

  static const int under18LimitSeconds = 60 * 60; // 60 phút
  static const int dailyWarningSeconds = 180 * 60; // 180 phút

  Timer? _timer;
  int _playedSecondsToday = 0;
  String _todayKey = '';
  String? _uid;
  bool _isUnder18 = false;

  int get playedSecondsToday => _playedSecondsToday;
  int get playedMinutesToday => _playedSecondsToday ~/ 60;
  bool get isUnder18 => _isUnder18;

  int get remainingSecondsUnder18 =>
      (under18LimitSeconds - _playedSecondsToday).clamp(0, under18LimitSeconds);

  bool get isLockedForUnder18 => _isUnder18 && _playedSecondsToday >= under18LimitSeconds;

  String get remainingFormatted {
    final sec = remainingSecondsUnder18;
    final m = sec ~/ 60;
    final s = sec % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  String _dateStr() => DateTime.now().toIso8601String().substring(0, 10);

  Future<void> startForUser({required String uid, required bool isUnder18}) async {
    if (_uid == uid && _timer != null) {
      _isUnder18 = isUnder18;
      notifyListeners();
      return;
    }
    stop();
    _uid = uid;
    _isUnder18 = isUnder18;
    _todayKey = _dateStr();

    final prefs = await SharedPreferences.getInstance();
    final key = 'playtime_${uid}_$_todayKey';
    _playedSecondsToday = prefs.getInt(key) ?? 0;
    notifyListeners();

    _timer = Timer.periodic(const Duration(seconds: 1), (_) async {
      final nowDay = _dateStr();
      if (nowDay != _todayKey) {
        _todayKey = nowDay;
        _playedSecondsToday = 0;
      }
      _playedSecondsToday++;
      if (_playedSecondsToday % 15 == 0) {
        final p = await SharedPreferences.getInstance();
        await p.setInt('playtime_${uid}_$_todayKey', _playedSecondsToday);
      }
      if (_playedSecondsToday % 60 == 0) {
        try {
          await FirebaseFirestore.instance.collection('users').doc(uid).update({
            'playtimeDate': _todayKey,
            'playtimeMinutesToday': playedMinutesToday,
          });
        } catch (_) {}
      }
      notifyListeners();
    });
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    _uid = null;
  }
}
