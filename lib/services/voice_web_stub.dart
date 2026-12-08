bool get voicePlatformSupported => false;

void webVoiceSetSignalHandler(void Function(String toUid, String type, String payload) onSignal) {}

Future<bool> webVoiceStartMic() async => false;

void webVoiceSetMuted(bool muted) {}

Future<void> webVoiceConnectPeer(String peerUid, bool isInitiator) async {}

Future<void> webVoiceHandleSignal(String fromUid, String type, String payload) async {}

void webVoiceDisconnectPeer(String peerUid) {}

void webVoiceLeaveAll() {}
