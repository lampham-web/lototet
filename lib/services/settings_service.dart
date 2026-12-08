import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/utils.dart';
import 'tts_web_stub.dart' if (dart.library.js_interop) 'tts_web.dart';

/// Cài đặt cục bộ: giọng đọc Nam/Nữ, nhạc xổ số, tự dò số, mẫu vé.
class SettingsService extends ChangeNotifier {
  SettingsService._();
  static final instance = SettingsService._();

  late SharedPreferences _prefs;

  bool voiceEnabled = true;
  bool musicEnabled = true;
  bool fancyCall = true;
  bool autoMark = false;
  String voiceGender = 'female'; // 'female' | 'male'
  double speechRate = 0.5;
  double pitch = 1.0;
  String templateId = 'classic_red';

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    voiceEnabled = _prefs.getBool('voiceEnabled') ?? true;
    musicEnabled = _prefs.getBool('musicEnabled') ?? true;
    fancyCall = _prefs.getBool('fancyCall') ?? true;
    autoMark = _prefs.getBool('autoMark') ?? false;
    voiceGender = _prefs.getString('voiceGender') ?? 'female';
    speechRate = _prefs.getDouble('speechRate') ?? 0.5;
    pitch = _prefs.getDouble('pitch') ?? 1.0;
    templateId = _prefs.getString('templateId') ?? 'classic_red';
    await TtsService.instance.init();
  }

  void setVoice(bool v) {
    voiceEnabled = v;
    _prefs.setBool('voiceEnabled', v);
    if (!v) TtsService.instance.stop();
    notifyListeners();
  }

  void setMusic(bool v) {
    musicEnabled = v;
    _prefs.setBool('musicEnabled', v);
    if (!v) {
      TtsService.instance.stopMusic();
    }
    notifyListeners();
  }

  void setGender(String g) {
    voiceGender = g;
    _prefs.setString('voiceGender', g);
    TtsService.instance.applySettings();
    notifyListeners();
  }

  void setFancy(bool v) {
    fancyCall = v;
    _prefs.setBool('fancyCall', v);
    notifyListeners();
  }

  void setAutoMark(bool v) {
    autoMark = v;
    _prefs.setBool('autoMark', v);
    notifyListeners();
  }

  void setRate(double v) {
    speechRate = v;
    _prefs.setDouble('speechRate', v);
    TtsService.instance.applySettings();
    notifyListeners();
  }

  void setPitch(double v) {
    pitch = v;
    _prefs.setDouble('pitch', v);
    TtsService.instance.applySettings();
    notifyListeners();
  }

  void setTemplate(String id) {
    templateId = id;
    _prefs.setString('templateId', id);
    notifyListeners();
  }
}

/// Giọng đọc tiếng Việt Nam/Nữ + nhạc xổ số + hiệu ứng âm thanh.
class TtsService {
  TtsService._();
  static final instance = TtsService._();

  final FlutterTts _tts = FlutterTts();
  bool _ready = false;

  Future<void> init() async {
    if (kIsWeb) {
      _ready = true;
      return;
    }
    try {
      await _tts.setLanguage('vi-VN');
      await _selectMobileVoice();
      await _tts.awaitSpeakCompletion(false);
      await applySettings();
      _ready = true;
    } catch (e) {
      debugPrint('TTS init error: $e');
    }
  }

  Future<void> _selectMobileVoice() async {
    try {
      final voices = await _tts.getVoices;
      if (voices is List) {
        final viVoices = voices.whereType<Map>().where((v) {
          final locale = (v['locale'] ?? '').toString().toLowerCase();
          return locale.startsWith('vi');
        }).toList();
        if (viVoices.isNotEmpty) {
          final isMale = SettingsService.instance.voiceGender == 'male';
          final picked = viVoices.firstWhere(
            (v) {
              final name = (v['name'] ?? '').toString().toLowerCase();
              return isMale
                  ? (name.contains('male') || name.contains('nam') || name.contains('vnb'))
                  : (name.contains('female') || name.contains('nu') || name.contains('vna'));
            },
            orElse: () => viVoices.first,
          );
          await _tts.setVoice({
            'name': picked['name'].toString(),
            'locale': picked['locale'].toString(),
          });
        }
      }
    } catch (_) {}
  }

  Future<void> applySettings() async {
    if (kIsWeb) return;
    try {
      await _selectMobileVoice();
      await _tts.setSpeechRate(SettingsService.instance.speechRate);
      final isMale = SettingsService.instance.voiceGender == 'male';
      final p = (SettingsService.instance.pitch * (isMale ? 0.82 : 1.12)).clamp(0.5, 2.0);
      await _tts.setPitch(p);
      await _tts.setVolume(1.0);
    } catch (_) {}
  }

  Future<void> speak(String text, {bool withDrum = false}) async {
    if (!SettingsService.instance.voiceEnabled) return;
    if (kIsWeb) {
      try {
        webSpeakVi(
          text,
          SettingsService.instance.speechRate,
          SettingsService.instance.pitch,
          SettingsService.instance.voiceGender,
          withDrum,
        );
      } catch (e) {
        debugPrint('Web TTS speak error: $e');
      }
      return;
    }
    if (!_ready) await init();
    try {
      await _tts.stop();
      await _tts.speak(text);
    } catch (e) {
      debugPrint('TTS speak error: $e');
    }
  }

  Future<void> callNumber(int n) =>
      speak(buildCallPhrase(n, fancy: SettingsService.instance.fancyCall), withDrum: true);

  Future<void> stop() async {
    if (kIsWeb) {
      try {
        webStopVi();
      } catch (_) {}
      return;
    }
    try {
      await _tts.stop();
    } catch (_) {}
  }

  void startMusic() {
    if (!SettingsService.instance.musicEnabled) return;
    if (kIsWeb) {
      try {
        webStartLotteryMusic();
      } catch (_) {}
    }
  }

  void stopMusic() {
    if (kIsWeb) {
      try {
        webStopLotteryMusic();
      } catch (_) {}
    }
  }

  void playWinFanfare() {
    if (kIsWeb) {
      try {
        webPlayWinFanfare();
      } catch (_) {}
    }
  }

  void playNotifyBeep() {
    if (kIsWeb) {
      try {
        webPlayNotifyBeep();
      } catch (_) {}
    }
  }

  void startTheaterTrack(String trackId) {
    if (kIsWeb) {
      try {
        webStartTheaterTrack(trackId);
      } catch (_) {}
    }
  }

  void stopTheaterTrack() {
    if (kIsWeb) {
      try {
        webStopTheaterTrack();
      } catch (_) {}
    }
  }

  void openUrl(String url) {
    if (kIsWeb) {
      try {
        webOpenExternalUrl(url);
      } catch (_) {}
    }
  }

  void playDjSfx(String kind) {
    if (kIsWeb) {
      try {
        webPlayDjSfx(kind);
      } catch (_) {}
    }
  }
}
