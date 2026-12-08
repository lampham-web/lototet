import 'dart:js_interop';

@JS('speakVi')
external void _speakVi(String text, double rate, double pitch, String gender, bool withDrum);

@JS('stopVi')
external void _stopVi();

@JS('startLotteryMusic')
external void _startLotteryMusic();

@JS('stopLotteryMusic')
external void _stopLotteryMusic();

@JS('playWinFanfare')
external void _playWinFanfare();

@JS('playNotifyBeep')
external void _playNotifyBeep();

@JS('startTheaterTrack')
external void _startTheaterTrack(String trackId);

@JS('stopTheaterTrack')
external void _stopTheaterTrack();

@JS('openExternalUrl')
external void _openExternalUrl(String url);

@JS('playDjSfx')
external void _playDjSfx(String kind);

void webSpeakVi(String text, double rate, double pitch, String gender, bool withDrum) =>
    _speakVi(text, rate, pitch, gender, withDrum);

void webStopVi() => _stopVi();

void webStartLotteryMusic() => _startLotteryMusic();

void webStopLotteryMusic() => _stopLotteryMusic();

void webPlayWinFanfare() => _playWinFanfare();

void webPlayNotifyBeep() => _playNotifyBeep();

void webStartTheaterTrack(String trackId) => _startTheaterTrack(trackId);

void webStopTheaterTrack() => _stopTheaterTrack();

void webOpenExternalUrl(String url) => _openExternalUrl(url);

void webPlayDjSfx(String kind) => _playDjSfx(kind);
