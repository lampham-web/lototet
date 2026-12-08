import 'dart:js_interop';

@JS('lotoVoice')
external _LotoVoiceJS get _lotoVoice;

extension type _LotoVoiceJS._(JSObject _) implements JSObject {
  external void setSignalHandler(JSFunction cb);
  external JSPromise<JSBoolean> startMic();
  external void setMuted(bool muted);
  external JSPromise<JSAny?> connectPeer(String peerUid, bool isInitiator);
  external JSPromise<JSAny?> handleSignal(String fromUid, String type, String payloadStr);
  external void disconnectPeer(String peerUid);
  external void leaveAll();
}

bool get voicePlatformSupported => true;

void webVoiceSetSignalHandler(void Function(String toUid, String type, String payload) onSignal) {
  _lotoVoice.setSignalHandler(
    ((JSString toUid, JSString type, JSString payload) {
      onSignal(toUid.toDart, type.toDart, payload.toDart);
    }).toJS,
  );
}

Future<bool> webVoiceStartMic() async {
  try {
    final res = await _lotoVoice.startMic().toDart;
    return res.toDart;
  } catch (_) {
    return false;
  }
}

void webVoiceSetMuted(bool muted) => _lotoVoice.setMuted(muted);

Future<void> webVoiceConnectPeer(String peerUid, bool isInitiator) async {
  try {
    await _lotoVoice.connectPeer(peerUid, isInitiator).toDart;
  } catch (_) {}
}

Future<void> webVoiceHandleSignal(String fromUid, String type, String payload) async {
  try {
    await _lotoVoice.handleSignal(fromUid, type, payload).toDart;
  } catch (_) {}
}

void webVoiceDisconnectPeer(String peerUid) => _lotoVoice.disconnectPeer(peerUid);

void webVoiceLeaveAll() => _lotoVoice.leaveAll();
