import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/app_user.dart';
import '../../services/session.dart';
import '../../services/settings_service.dart';
import '../../services/voice_service.dart';
import '../../widgets/common.dart';
import 'cinema_view_stub.dart' if (dart.library.js_interop) 'cinema_view_web.dart';

class _SongItem {
  final String title;
  final String artist;
  final String synthId;
  final String query;
  final String lyrics;
  final List<Color> coverColors;
  final int bpm;
  final String mediaUrl;
  final String mediaType; // 'video' | 'audio' | ''
  final String coverUrl;
  final String youtubeUrl;
  const _SongItem(
    this.title,
    this.artist,
    this.synthId,
    this.query,
    this.lyrics,
    this.coverColors, {
    this.bpm = 128,
    this.mediaUrl = '',
    this.mediaType = '',
    this.coverUrl = '',
    this.youtubeUrl = '',
  });
}

class _FloatingReaction {
  final String emoji;
  final double leftFrac;
  final int id;
  _FloatingReaction(this.emoji, this.leftFrac, this.id);
}

/// Rạp Chiếu Nhạc 3D WebGL (Three.js) phong cách Wetube Ciné + Sân khấu DJ + 48 ghế 3D
/// + Nhân vật người 3D ngồi nhún nhảy theo nhạc + Hỗ trợ đẩy file MP3/MP4 & link YouTube!
class MusicTheaterScreen extends StatefulWidget {
  const MusicTheaterScreen({super.key});

  @override
  State<MusicTheaterScreen> createState() => _MusicTheaterScreenState();
}

class _MusicTheaterScreenState extends State<MusicTheaterScreen> {
  static const _presets = [
    _SongItem(
      'YÊU EM NHƯNG KHÔNG VỚI TỚI x VỞ KỊCH CỦA EM',
      'DC Tâm x SS x AM Remix',
      'disco128',
      'Yêu Em Nhưng Không Với Tới remix',
      'Đợi anh là điều duy nhất... Giữa ánh đèn sân khấu rực rỡ đêm nay ♪',
      [Color(0xFF1E3A8A), Color(0xFF7C3AED)],
    ),
    _SongItem(
      'BẮC BLING (CLUB REMIX)',
      'Hòa Minzy ft. NSƯT Xuân Hinh',
      'xuan',
      'Bắc Bling Hòa Minzy official',
      'Mời trầu mời cau thắm duyên quê mình... Rộn ràng nhịp trống hội xuân ♪',
      [Color(0xFFBE123C), Color(0xFFF59E0B)],
      bpm: 130,
    ),
    _SongItem(
      'TÁI SINH (VINAHOUSE MIX)',
      'Tùng Dương',
      'disco128',
      'Tái Sinh Tùng Dương remix',
      'Cơn mưa xóa sạch hết những ngày buồn... Tái sinh trong ánh sáng rực rỡ ♪',
      [Color(0xFF0F766E), Color(0xFF0284C7)],
      bpm: 132,
    ),
    _SongItem(
      'CẮT ĐÔI NỖI SẦU (DJ MIX)',
      'Tăng Duy Tân',
      'disco128',
      'Cắt Đôi Nỗi Sầu Tăng Duy Tân remix',
      'Cắt đôi nỗi sầu, anh buông tay cắt đôi nỗi sầu... Quẩy hết mình đêm nay ♪',
      [Color(0xFF4C1D95), Color(0xFFEC4899)],
    ),
    _SongItem(
      'SEE TÌNH (DISCO REMIX)',
      'Hoàng Thùy Linh',
      'xuan',
      'See Tình Hoàng Thùy Linh remix',
      'Tình tình tình tang tang tính... Giây phút em gặp anh là biết em see tình ♪',
      [Color(0xFFDB2777), Color(0xFFF97316)],
    ),
    _SongItem(
      'APT. (PARTY MIX)',
      'ROSÉ & Bruno Mars',
      'disco128',
      'APT ROSE Bruno Mars official',
      'Apateu, apateu, uh-huh uh-huh... Đêm tiệc âm nhạc không ngủ ♪',
      [Color(0xFF991B1B), Color(0xFFEC4899)],
      bpm: 149,
    ),
    _SongItem(
      'NHẠC XỔ SỐ KIẾN THIẾT (REMIX)',
      'Gánh Lô Tô DJ',
      'xoso',
      'Nhạc xổ số kiến thiết remix',
      'Cờ ra con mấy, con mấy gì ra... Chúc bà con cả rạp phát tài phát lộc ♪',
      [Color(0xFFD97706), Color(0xFFEA580C)],
      bpm: 130,
    ),
  ];

  final _db = FirebaseFirestore.instance;
  final _chatCtrl = TextEditingController();
  final _rnd = Random();
  final List<_FloatingReaction> _floating = [];
  int _rxCounter = 0;

  bool _playing = true;
  bool _laserOn = true;
  bool _showDjPanel = false;
  int _mySeat = -1;
  String? _activeSynth;

  // Lưu cache URL cục bộ (blob:) cho các file người dùng tải từ máy lên hoặc tải từ Firestore về
  final Map<String, PickedTheaterMedia> _localMediaCache = {};
  final Set<String> _loadingSharedIds = {};
  String? _downloadingLabel;
  Map<String, dynamic> _latestRoomData = const {};

  DocumentReference<Map<String, dynamic>> get _roomRef => _db.collection('theater').doc('main');
  CollectionReference<Map<String, dynamic>> get _seatsRef => _roomRef.collection('seats');
  CollectionReference<Map<String, dynamic>> get _chatRef => _roomRef.collection('chat');
  CollectionReference<Map<String, dynamic>> get _mediaRef => _roomRef.collection('media');

  /// Đẩy file Video/Nhạc (<= 18MB) lên Firestore theo từng mảnh ~500KB để cả rạp cùng xem!
  Future<({String mediaId, int chunks})?> _uploadSharedMedia(
    PickedTheaterMedia picked,
    void Function(double progress) onProgress,
  ) async {
    final bytes = picked.bytes;
    if (bytes == null || bytes.isEmpty) return null;
    const chunkSize = 500 * 1024; // 500KB raw -> ~667KB base64 (< 1MB limit Firestore)
    final totalChunks = (bytes.length / chunkSize).ceil();
    final mediaId = 'med_${DateTime.now().millisecondsSinceEpoch}_${_rnd.nextInt(9999)}';
    final chunksCol = _mediaRef.doc(mediaId).collection('chunks');

    // Gửi song song từng nhóm 3 mảnh để tải lên nhanh & ổn định trên mạng điện thoại
    var done = 0;
    for (var i = 0; i < totalChunks; i += 3) {
      final futures = <Future<void>>[];
      for (var j = i; j < min(i + 3, totalChunks); j++) {
        final start = j * chunkSize;
        final end = min(start + chunkSize, bytes.length);
        final b64 = base64Encode(bytes.sublist(start, end));
        futures.add(
          chunksCol.doc('$j').set({'i': j, 'd': b64}).then((_) {
            done++;
            onProgress(done / totalChunks);
          }),
        );
      }
      await Future.wait(futures);
    }
    _localMediaCache[mediaId] = picked;
    return (mediaId: mediaId, chunks: totalChunks);
  }

  /// Tự động tải video/nhạc mà người khác vừa đẩy lên rạp về máy mình để cùng xem!
  Future<void> _ensureSharedMediaLoaded(
    String mediaId,
    String mimeType,
    String mediaType,
    int totalChunks,
  ) async {
    if (mediaId.isEmpty ||
        totalChunks <= 0 ||
        _localMediaCache.containsKey(mediaId) ||
        _loadingSharedIds.contains(mediaId)) {
      return;
    }
    _loadingSharedIds.add(mediaId);
    if (mounted) setState(() => _downloadingLabel = 'Đang tải video của rạp...');
    try {
      final snap = await _mediaRef.doc(mediaId).collection('chunks').orderBy('i').get();
      if (snap.docs.isEmpty) return;
      final builder = BytesBuilder(copy: false);
      for (final d in snap.docs) {
        final b64 = (d.data()['d'] ?? '') as String;
        if (b64.isNotEmpty) builder.add(base64Decode(b64));
      }
      final allBytes = builder.toBytes();
      final blobUrl = createBlobUrlFromBytes(
        allBytes,
        mimeType.isNotEmpty ? mimeType : (mediaType == 'video' ? 'video/mp4' : 'audio/mpeg'),
      );
      if (blobUrl.isNotEmpty) {
        _localMediaCache[mediaId] = PickedTheaterMedia(
          url: blobUrl,
          name: mediaId,
          type: mediaType.isNotEmpty ? mediaType : 'video',
          mimeType: mimeType,
        );
      }
    } catch (_) {
    } finally {
      _loadingSharedIds.remove(mediaId);
      if (mounted) setState(() => _downloadingLabel = null);
    }
  }

  @override
  void initState() {
    super.initState();
    final me = context.read<Session>().user;
    if (me != null) {
      VoiceService.instance.watchRoom('main', me.uid, me.displayName, collection: 'theater');
    }
    _initRoom();
  }

  Future<void> _initRoom() async {
    try {
      final snap = await _roomRef.get();
      if (!snap.exists) {
        final first = _presets.first;
        await _roomRef.set({
          'songIndex': 0,
          'title': first.title,
          'artist': first.artist,
          'synthId': first.synthId,
          'query': first.query,
          'lyrics': first.lyrics,
          'bpm': first.bpm,
          'mediaUrl': '',
          'mediaType': '',
          'coverUrl': '',
          'youtubeUrl': '',
          'localKey': '',
          'requestedBy': 'Admin đề xuất',
          'queue': <Map<String, dynamic>>[],
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    VoiceService.instance.leaveRoom();
    _chatCtrl.dispose();
    TtsService.instance.stopTheaterTrack();
    if (_mySeat >= 0) {
      _seatsRef.doc('seat_$_mySeat').delete().catchError((_) {});
    }
    super.dispose();
  }

  String _extractYoutubeId(String url) {
    final reg = RegExp(
      r'(?:youtube\.com\/(?:watch\?v=|shorts\/|embed\/)|youtu\.be\/)([A-Za-z0-9_-]{11})',
    );
    return reg.firstMatch(url)?.group(1) ?? '';
  }

  Future<void> _sitAt(int seatIdx, AppUser me, Map<String, dynamic>? currentOccupant) async {
    if (seatIdx < 0 || seatIdx >= 48) return;
    if (currentOccupant != null && currentOccupant['uid'] != me.uid) {
      if (mounted) {
        showSnack(context, 'Ghế #${seatIdx + 1} đã có ${currentOccupant['name']} ngồi rồi!',
            error: true);
      }
      return;
    }
    if (_mySeat == seatIdx) {
      await _seatsRef.doc('seat_$seatIdx').delete();
      if (mounted) setState(() => _mySeat = -1);
      return;
    }
    final oldSeat = _mySeat;
    if (mounted) setState(() => _mySeat = seatIdx);
    if (oldSeat >= 0) {
      await _seatsRef.doc('seat_$oldSeat').delete().catchError((_) {});
    }
    await _seatsRef.doc('seat_$seatIdx').set({
      'uid': me.uid,
      'name': me.displayName,
      'avatar': me.avatar,
      'isAdmin': me.isAdmin,
      'seat': seatIdx,
      'shirtIdx': me.uid.hashCode.abs() % 6,
      'joinedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> _standUp() async {
    if (_mySeat < 0) return;
    final seat = _mySeat;
    setState(() => _mySeat = -1);
    await _seatsRef.doc('seat_$seat').delete().catchError((_) {});
  }

  Future<void> _playNow(
    AppUser me,
    _SongItem song, {
    String localKey = '',
    String sharedMediaId = '',
    String sharedMime = '',
    int sharedChunks = 0,
  }) async {
    setState(() => _playing = true);
    await _roomRef.set({
      'title': song.title,
      'artist': song.artist,
      'synthId': song.synthId,
      'query': song.query,
      'lyrics': song.lyrics,
      'bpm': song.bpm,
      'mediaUrl': (localKey.isEmpty && sharedMediaId.isEmpty) ? song.mediaUrl : '',
      'mediaType': song.mediaType,
      'coverUrl': song.coverUrl,
      'youtubeUrl': song.youtubeUrl,
      'localKey': localKey,
      'sharedMediaId': sharedMediaId,
      'sharedMime': sharedMime,
      'sharedChunks': sharedChunks,
      'requestedBy': me.displayName,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    if (mounted) {
      showSnack(context, 'Đang chiếu "${song.title}" lên màn ảnh 3D!');
    }
  }

  Future<void> _nextSong(Map<String, dynamic> data) async {
    final queue = List<Map<String, dynamic>>.from(data['queue'] ?? []);
    if (queue.isNotEmpty) {
      final next = queue.removeAt(0);
      await _roomRef.set({
        'title': next['title'] ?? '',
        'artist': next['artist'] ?? '',
        'synthId': next['synthId'] ?? 'disco128',
        'query': next['query'] ?? next['title'] ?? '',
        'lyrics': next['lyrics'] ?? 'Đang phát trực tiếp trong rạp chiếu nhạc ♪',
        'bpm': next['bpm'] ?? 128,
        'mediaUrl': next['mediaUrl'] ?? '',
        'mediaType': next['mediaType'] ?? '',
        'coverUrl': next['coverUrl'] ?? '',
        'youtubeUrl': next['youtubeUrl'] ?? '',
        'localKey': next['localKey'] ?? '',
        'sharedMediaId': next['sharedMediaId'] ?? '',
        'sharedMime': next['sharedMime'] ?? '',
        'sharedChunks': next['sharedChunks'] ?? 0,
        'requestedBy': next['requestedBy'] ?? 'Khán giả',
        'queue': queue,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } else {
      final idx = (((data['songIndex'] ?? 0) as int) + 1) % _presets.length;
      final s = _presets[idx];
      await _roomRef.set({
        'songIndex': idx,
        'title': s.title,
        'artist': s.artist,
        'synthId': s.synthId,
        'query': s.query,
        'lyrics': s.lyrics,
        'bpm': s.bpm,
        'mediaUrl': '',
        'mediaType': '',
        'coverUrl': '',
        'youtubeUrl': '',
        'localKey': '',
        'sharedMediaId': '',
        'sharedMime': '',
        'sharedChunks': 0,
        'requestedBy': 'Admin đề xuất',
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
  }

  Future<void> _addToQueue(
    AppUser me,
    _SongItem song, {
    String localKey = '',
    String sharedMediaId = '',
    String sharedMime = '',
    int sharedChunks = 0,
  }) async {
    await _roomRef.set({
      'queue': FieldValue.arrayUnion([
        {
          'title': song.title,
          'artist': song.artist,
          'synthId': song.synthId,
          'query': song.query,
          'lyrics': song.lyrics,
          'bpm': song.bpm,
          'mediaUrl': (localKey.isEmpty && sharedMediaId.isEmpty) ? song.mediaUrl : '',
          'mediaType': song.mediaType,
          'coverUrl': song.coverUrl,
          'youtubeUrl': song.youtubeUrl,
          'localKey': localKey,
          'sharedMediaId': sharedMediaId,
          'sharedMime': sharedMime,
          'sharedChunks': sharedChunks,
          'requestedBy': me.displayName,
          'ts': DateTime.now().millisecondsSinceEpoch,
        }
      ]),
    }, SetOptions(merge: true));
    if (mounted) showSnack(context, 'Đã thêm "${song.title}" vào hàng chờ rạp!');
  }

  Future<void> _sendTheaterChat(AppUser me) async {
    final text = _chatCtrl.text.trim();
    if (text.isEmpty) return;
    _chatCtrl.clear();
    await _chatRef.add({
      'uid': me.uid,
      'name': me.displayName,
      'isAdmin': me.isAdmin,
      'text': text,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  void _spawnReaction(String emoji) {
    final id = _rxCounter++;
    setState(() {
      _floating.add(_FloatingReaction(emoji, 0.18 + _rnd.nextDouble() * 0.64, id));
    });
    Future.delayed(const Duration(milliseconds: 1700), () {
      if (mounted) setState(() => _floating.removeWhere((r) => r.id == id));
    });
  }

  void _togglePlay(Map<String, dynamic> data, String resolvedMediaUrl) {
    final ytId = _extractYoutubeId((data['youtubeUrl'] ?? '') as String);
    setState(() => _playing = !_playing);
    if (_playing && resolvedMediaUrl.isEmpty && ytId.isEmpty) {
      final s = (data['synthId'] ?? 'disco128') as String;
      _activeSynth = s;
      TtsService.instance.startTheaterTrack(s);
    } else {
      _activeSynth = null;
      TtsService.instance.stopTheaterTrack();
    }
  }

  void _openAddSongSheet(AppUser me) {
    final fileTitleCtrl = TextEditingController();
    final fileArtistCtrl = TextEditingController(text: me.displayName);
    final linkUrlCtrl = TextEditingController();
    final linkTitleCtrl = TextEditingController();
    PickedTheaterMedia? picked;
    var uploading = false;
    var uploadProgress = 0.0;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (c) => PointerInterceptor(
        child: StatefulBuilder(
          builder: (ctx, setModalState) {
            Future<void> handlePickFile() async {
              final res = await pickTheaterMediaFile();
              if (res == null) return;
              setModalState(() {
                picked = res;
                fileTitleCtrl.text = res.name;
              });
            }

            _SongItem? buildLinkSong() {
              final raw = linkUrlCtrl.text.trim();
              if (raw.isEmpty) return null;
              final lower = raw.toLowerCase();
              final ytId = _extractYoutubeId(raw);
              final customTitle = linkTitleCtrl.text.trim();

              if (ytId.isNotEmpty) {
                return _SongItem(
                  customTitle.isNotEmpty ? customTitle : 'Video YouTube ($ytId)',
                  'YouTube • ${me.displayName}',
                  'disco128',
                  raw,
                  'Bấm nút "MV ▶" góc trái để mở video YouTube ♪',
                  const [Color(0xFFDC2626), Color(0xFF991B1B)],
                  coverUrl: 'https://img.youtube.com/vi/$ytId/hqdefault.jpg',
                  youtubeUrl: raw,
                );
              }
              final isVideo = lower.contains('.mp4') ||
                  lower.contains('.webm') ||
                  lower.contains('.mov');
              final isAudio = lower.contains('.mp3') ||
                  lower.contains('.wav') ||
                  lower.contains('.m4a') ||
                  lower.contains('.ogg');
              return _SongItem(
                customTitle.isNotEmpty
                    ? customTitle
                    : (isVideo ? 'Video trực tuyến' : 'Nhạc trực tuyến'),
                me.displayName,
                'disco128',
                customTitle.isNotEmpty ? customTitle : raw,
                isVideo
                    ? 'Đang chiếu Video trực tiếp lên màn ảnh 3D 🎬'
                    : 'Đang phát Nhạc trực tiếp trong rạp 🎵',
                const [Color(0xFF0F766E), Color(0xFF0284C7)],
                mediaUrl: (isVideo || isAudio) ? raw : '',
                mediaType: isVideo ? 'video' : (isAudio ? 'audio' : ''),
              );
            }

            return Container(
              height: MediaQuery.of(ctx).size.height * 0.78,
              padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: DefaultTabController(
                length: 3,
                child: Column(children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.black12,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: Text(
                      'Đẩy Nhạc / Video lên Rạp Chiếu 3D',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                    ),
                  ),
                  const TabBar(
                    labelColor: AppColors.primary,
                    unselectedLabelColor: AppColors.textDim,
                    indicatorColor: AppColors.primary,
                    labelStyle: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                    tabs: [
                      Tab(icon: Icon(Icons.upload_file_rounded, size: 18), text: 'Tải từ máy'),
                      Tab(icon: Icon(Icons.link_rounded, size: 18), text: 'Dán Link'),
                      Tab(icon: Icon(Icons.local_fire_department_rounded, size: 18), text: 'Nhạc Hot'),
                    ],
                  ),
                  Expanded(
                    child: TabBarView(children: [
                      // TAB 1: ĐẨY FILE MP3 / MP4 TỪ MÁY
                      SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            InkWell(
                              onTap: handlePickFile,
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF0FDFA),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: AppColors.primary,
                                    width: 1.8,
                                  ),
                                ),
                                child: Column(children: [
                                  Icon(
                                    picked == null
                                        ? Icons.cloud_upload_rounded
                                        : (picked!.type == 'video'
                                            ? Icons.movie_rounded
                                            : Icons.audio_file_rounded),
                                    color: AppColors.primary,
                                    size: 42,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    picked == null
                                        ? 'Bấm để chọn file Nhạc (MP3, WAV) hoặc Video (MP4, WebM)'
                                        : 'Đã chọn (${picked!.type == 'video' ? '🎬 VIDEO' : '🎵 NHẠC'}): ${picked!.name}',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                    'Video MP4 sẽ chiếu trực tiếp lên màn hình TV 3D có tiếng!',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: AppColors.textDim, fontSize: 11.5),
                                  ),
                                ]),
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextField(
                              controller: fileTitleCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Tên bài hát / Video',
                                prefixIcon: Icon(Icons.title_rounded),
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: fileArtistCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Ca sĩ / Người đăng',
                                prefixIcon: Icon(Icons.person_rounded),
                              ),
                            ),
                            const SizedBox(height: 16),
                            if (uploading) ...[
                              LinearProgressIndicator(
                                value: uploadProgress > 0 ? uploadProgress : null,
                                minHeight: 8,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Đang đẩy lên cho cả rạp cùng xem... ${(uploadProgress * 100).round()}%',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12),
                              ),
                              const SizedBox(height: 10),
                            ],
                            Row(children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: (picked == null || uploading)
                                      ? null
                                      : () async {
                                          final p = picked!;
                                          final item = _SongItem(
                                            fileTitleCtrl.text.trim().isEmpty
                                                ? p.name
                                                : fileTitleCtrl.text.trim(),
                                            fileArtistCtrl.text.trim().isEmpty
                                                ? me.displayName
                                                : fileArtistCtrl.text.trim(),
                                            'disco128',
                                            p.name,
                                            p.type == 'video'
                                                ? 'Đang chiếu Video tải lên cho cả rạp 🎬'
                                                : 'Đang phát Nhạc tải lên cho cả rạp 🎵',
                                            const [Color(0xFF0F766E), Color(0xFF0284C7)],
                                            mediaType: p.type,
                                          );
                                          if (p.bytes != null) {
                                            setModalState(() {
                                              uploading = true;
                                              uploadProgress = 0.05;
                                            });
                                            final up = await _uploadSharedMedia(
                                              p,
                                              (prog) => setModalState(() => uploadProgress = prog),
                                            );
                                            if (up != null) {
                                              await _addToQueue(
                                                me,
                                                item,
                                                sharedMediaId: up.mediaId,
                                                sharedMime: p.mimeType,
                                                sharedChunks: up.chunks,
                                              );
                                            }
                                          } else {
                                            final key =
                                                'local_${DateTime.now().millisecondsSinceEpoch}';
                                            _localMediaCache[key] = p;
                                            await _addToQueue(me, item, localKey: key);
                                          }
                                          if (ctx.mounted) Navigator.pop(ctx);
                                        },
                                  icon: const Icon(Icons.queue_music_rounded),
                                  label: const Text('+ Hàng chờ'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: FilledButton.icon(
                                  onPressed: (picked == null || uploading)
                                      ? null
                                      : () async {
                                          final p = picked!;
                                          final item = _SongItem(
                                            fileTitleCtrl.text.trim().isEmpty
                                                ? p.name
                                                : fileTitleCtrl.text.trim(),
                                            fileArtistCtrl.text.trim().isEmpty
                                                ? me.displayName
                                                : fileArtistCtrl.text.trim(),
                                            'disco128',
                                            p.name,
                                            p.type == 'video'
                                                ? 'Đang chiếu Video tải lên cho cả rạp 🎬'
                                                : 'Đang phát Nhạc tải lên cho cả rạp 🎵',
                                            const [Color(0xFF0F766E), Color(0xFF0284C7)],
                                            mediaType: p.type,
                                          );
                                          if (p.bytes != null) {
                                            setModalState(() {
                                              uploading = true;
                                              uploadProgress = 0.05;
                                            });
                                            final up = await _uploadSharedMedia(
                                              p,
                                              (prog) => setModalState(() => uploadProgress = prog),
                                            );
                                            if (up != null) {
                                              await _playNow(
                                                me,
                                                item,
                                                sharedMediaId: up.mediaId,
                                                sharedMime: p.mimeType,
                                                sharedChunks: up.chunks,
                                              );
                                            }
                                          } else {
                                            final key =
                                                'local_${DateTime.now().millisecondsSinceEpoch}';
                                            _localMediaCache[key] = p;
                                            await _playNow(me, item, localKey: key);
                                          }
                                          if (ctx.mounted) Navigator.pop(ctx);
                                        },
                                  icon: const Icon(Icons.play_arrow_rounded),
                                  label: const Text('Phát cả rạp'),
                                ),
                              ),
                            ]),
                          ],
                        ),
                      ),

                      // TAB 2: DÁN LINK MP4 / MP3 / YOUTUBE
                      SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextField(
                              controller: linkUrlCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Link Video (.mp4/.webm), Nhạc (.mp3) hoặc YouTube',
                                hintText: 'https://...mp4 hoặc https://youtu.be/...',
                                prefixIcon: Icon(Icons.link_rounded),
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: linkTitleCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Tên hiển thị trên màn ảnh (tuỳ chọn)',
                                prefixIcon: Icon(Icons.music_note_rounded),
                              ),
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              '• Link .mp4 / .webm / .mp3: Chiếu & phát trực tiếp trên TV 3D cho cả phòng!\n'
                              '• Link YouTube: Hiện ảnh bìa MV lên TV 3D và mở nhanh bằng nút MV ▶.',
                              style: TextStyle(color: AppColors.textDim, fontSize: 12, height: 1.45),
                            ),
                            const SizedBox(height: 16),
                            Row(children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () {
                                    final song = buildLinkSong();
                                    if (song == null) {
                                      showSnack(context, 'Vui lòng dán đường link nhạc/video!',
                                          error: true);
                                      return;
                                    }
                                    _addToQueue(me, song);
                                    Navigator.pop(ctx);
                                  },
                                  icon: const Icon(Icons.queue_music_rounded),
                                  label: const Text('+ Hàng chờ'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: FilledButton.icon(
                                  onPressed: () {
                                    final song = buildLinkSong();
                                    if (song == null) {
                                      showSnack(context, 'Vui lòng dán đường link nhạc/video!',
                                          error: true);
                                      return;
                                    }
                                    _playNow(me, song);
                                    Navigator.pop(ctx);
                                  },
                                  icon: const Icon(Icons.play_arrow_rounded),
                                  label: const Text('Phát ngay'),
                                ),
                              ),
                            ]),
                          ],
                        ),
                      ),

                      // TAB 3: KHO NHẠC HOT TIKTOK & REMIX
                      ListView.builder(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        itemCount: _presets.length,
                        itemBuilder: (_, i) {
                          final s = _presets[i];
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: s.coverColors.first,
                              child: const Icon(Icons.music_note, color: Colors.white),
                            ),
                            title: Text(s.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                            subtitle: Text('${s.artist} • ${s.bpm} BPM',
                                style: const TextStyle(fontSize: 12)),
                            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                              IconButton(
                                tooltip: 'Phát ngay',
                                icon: const Icon(Icons.play_circle_fill_rounded,
                                    color: AppColors.primary),
                                onPressed: () {
                                  _playNow(me, s);
                                  Navigator.pop(ctx);
                                },
                              ),
                              IconButton(
                                tooltip: 'Thêm vào hàng chờ',
                                icon: const Icon(Icons.add_circle_outline_rounded),
                                onPressed: () {
                                  _addToQueue(me, s);
                                  Navigator.pop(ctx);
                                },
                              ),
                            ]),
                          );
                        },
                      ),
                    ]),
                  ),
                ]),
              ),
            );
          },
        ),
      ),
    );
  }

  void _openQueueSheet(Map<String, dynamic> data) {
    final queue = List<Map<String, dynamic>>.from(data['queue'] ?? []);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (c) => PointerInterceptor(
        child: Container(
          height: 380,
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SafeArea(
            child: Column(children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.black12,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(children: [
                  Text('Hàng chờ bài hát (${queue.length})',
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.pop(c);
                      _nextSong(data);
                    },
                    icon: const Icon(Icons.skip_next_rounded),
                    label: const Text('Chuyển bài'),
                  ),
                ]),
              ),
              Expanded(
                child: queue.isEmpty
                    ? const EmptyState(
                        icon: Icons.queue_music_rounded,
                        title: 'Hàng chờ đang trống',
                        subtitle: 'Bấm "Gửi bài" ở thanh bên phải để đẩy nhạc/video vào rạp!',
                      )
                    : ListView.builder(
                        itemCount: queue.length,
                        itemBuilder: (_, i) {
                          final q = queue[i];
                          final isVid = q['mediaType'] == 'video';
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: isVid ? Colors.deepPurple : AppColors.primary,
                              child: Icon(
                                isVid ? Icons.movie_rounded : Icons.music_note_rounded,
                                color: Colors.white,
                                size: 18,
                              ),
                            ),
                            title: Text(q['title'] ?? '',
                                style: const TextStyle(fontWeight: FontWeight.w800)),
                            subtitle: Text('Đề xuất: ${q['requestedBy'] ?? 'Khán giả'}'),
                          );
                        },
                      ),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final me = context.watch<Session>().user!;
    return Scaffold(
      backgroundColor: const Color(0xFF141519),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _roomRef.snapshots(),
        builder: (context, rs) {
          final data = rs.data?.data() ??
              {
                'songIndex': 0,
                'title': _presets.first.title,
                'artist': _presets.first.artist,
                'synthId': 'disco128',
                'query': _presets.first.query,
                'lyrics': _presets.first.lyrics,
                'bpm': 128,
                'mediaUrl': '',
                'mediaType': '',
                'coverUrl': '',
                'youtubeUrl': '',
                'localKey': '',
                'requestedBy': 'Admin đề xuất',
                'queue': <Map<String, dynamic>>[],
              };
          _latestRoomData = data;

          final localKey = (data['localKey'] ?? '') as String;
          final sharedMediaId = (data['sharedMediaId'] ?? '') as String;
          final sharedMime = (data['sharedMime'] ?? '') as String;
          final sharedChunks = ((data['sharedChunks'] ?? 0) as num).toInt();
          if (sharedMediaId.isNotEmpty && !_localMediaCache.containsKey(sharedMediaId)) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _ensureSharedMediaLoaded(
                sharedMediaId,
                sharedMime,
                (data['mediaType'] ?? 'video') as String,
                sharedChunks,
              );
            });
          }
          final cachedMedia = sharedMediaId.isNotEmpty
              ? _localMediaCache[sharedMediaId]
              : (localKey.isNotEmpty ? _localMediaCache[localKey] : null);
          final resolvedMediaUrl =
              cachedMedia != null ? cachedMedia.url : ((data['mediaUrl'] ?? '') as String);
          final resolvedMediaType =
              cachedMedia != null ? cachedMedia.type : ((data['mediaType'] ?? '') as String);
          final youtubeUrl = (data['youtubeUrl'] ?? '') as String;
          final youtubeId = _extractYoutubeId(youtubeUrl);
          final hasExternalMedia = resolvedMediaUrl.isNotEmpty || youtubeId.isNotEmpty;

          // Nếu đang phát file/link MP3/MP4 hoặc YouTube thật thì tắt nhạc synth nền
          final synthId = (data['synthId'] ?? 'disco128') as String;
          if (hasExternalMedia) {
            if (_activeSynth != null) {
              _activeSynth = null;
              TtsService.instance.stopTheaterTrack();
            }
          } else if (_playing && _activeSynth != synthId) {
            _activeSynth = synthId;
            TtsService.instance.startTheaterTrack(synthId);
          }

          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _seatsRef.snapshots(),
            builder: (context, ss) {
              final seatsMap = <int, Map<String, dynamic>>{};
              final seatsPayload = <String, dynamic>{};
              for (final d in ss.data?.docs ?? []) {
                final m = d.data();
                final s = (m['seat'] ?? -1) as int;
                if (s >= 0 && s < 48) {
                  seatsMap[s] = m;
                  seatsPayload['$s'] = {
                    'uid': m['uid'] ?? '',
                    'name': m['name'] ?? 'Khán giả',
                    'shirtIdx': m['shirtIdx'] ?? s,
                    'isAdmin': m['isAdmin'] ?? false,
                  };
                }
              }

              final cinemaState = <String, dynamic>{
                'title': (data['title'] ?? _presets.first.title) as String,
                'artist': (data['artist'] ?? _presets.first.artist) as String,
                'lyrics': (data['lyrics'] ?? 'Đang phát trực tiếp trong rạp chiếu nhạc ♪') as String,
                'playing': _playing,
                'laserOn': _laserOn,
                'myUid': me.uid,
                'mediaUrl': resolvedMediaUrl,
                'mediaType': resolvedMediaType,
                'coverUrl': (data['coverUrl'] ?? '') as String,
                'youtubeId': youtubeId,
                'seats': seatsPayload,
              };

              final isPhone = MediaQuery.of(context).size.width < 700;

              return SafeArea(
                child: Stack(children: [
                  // 1. Nền Rạp Chiếu 3D WebGL (Web) hoặc Rạp Chiếu Tương Tác (Android/iOS)
                  Positioned.fill(
                    child: Cinema3DView(
                      state: cinemaState,
                      onSeatClick: (idx) => _sitAt(idx, me, seatsMap[idx]),
                      onMediaEnded: () => _nextSong(_latestRoomData),
                    ),
                  ),

                  // 2. Thanh điều khiển trên cùng: Tách riêng layout gọn gàng cho Điện thoại (không đè nhau!)
                  if (isPhone)
                    Positioned(
                      left: 8,
                      right: 8,
                      top: 6,
                      child: PointerInterceptor(
                        child: _phoneTopHud(data, resolvedMediaUrl, seatsMap.length),
                      ),
                    )
                  else ...[
                    Positioned(
                      left: 14,
                      top: 12,
                      child: PointerInterceptor(
                        child: _topLeftHud(data, resolvedMediaUrl, isPhone: false),
                      ),
                    ),
                    Positioned(
                      top: 12,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: PointerInterceptor(
                          child: _topStatusPill(seatsMap.length),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 14,
                      top: 12,
                      child: PointerInterceptor(
                        child: _topRightHud(me, data, resolvedMediaUrl, seatsMap.length,
                            isPhone: false),
                      ),
                    ),
                  ],

                  // Thông báo đang tải video chung của rạp (nếu có người vừa đẩy video lên)
                  if (_downloadingLabel != null)
                    Positioned(
                      top: isPhone ? 96 : 62,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: IgnorePointer(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0F766E).withValues(alpha: 0.92),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              const SizedBox(
                                width: 13,
                                height: 13,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white),
                              ),
                              const SizedBox(width: 8),
                              Text(_downloadingLabel!,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800)),
                            ]),
                          ),
                        ),
                      ),
                    ),

                  // 5. Thanh công cụ nổi dọc bên phải
                  Positioned(
                    right: isPhone ? 6 : 14,
                    top: isPhone ? 94 : 72,
                    child: PointerInterceptor(
                      child: _rightDock(me, data, isPhone: isPhone),
                    ),
                  ),

                  // 6. Tin nhắn nổi góc dưới-trái (không chặn bấm ghế 3D)
                  Positioned(
                    left: isPhone ? 8 : 14,
                    bottom: 70,
                    width: isPhone ? 210 : 260,
                    child: IgnorePointer(child: _recentTheaterChat()),
                  ),

                  // 7. Bảng DJ SFX nổi khi bấm nút "Bàn DJ"
                  if (_showDjPanel)
                    Positioned(
                      left: 12,
                      right: 12,
                      bottom: 68,
                      child: Center(
                        child: PointerInterceptor(
                          child: _floatingDjBar(data),
                        ),
                      ),
                    ),

                  // 8. Thanh chat nổi giữa dưới cùng
                  Positioned(
                    left: isPhone ? 10 : 16,
                    right: isPhone ? 10 : 16,
                    bottom: isPhone ? 10 : 14,
                    child: Center(
                      child: PointerInterceptor(
                        child: _bottomChatBar(me),
                      ),
                    ),
                  ),

                  // 9. Hiệu ứng thả tim / quẩy bay lên
                  ..._floating.map((r) => _AnimatedFloatEmoji(key: ValueKey(r.id), item: r)),
                ]),
              );
            },
          );
        },
      ),
    );
  }

  /// Thanh HUD trên cùng dành riêng cho điện thoại: 2 hàng siêu gọn, KHÔNG BAO GIỜ đè lên nhau!
  Widget _phoneTopHud(Map<String, dynamic> data, String resolvedMediaUrl, int occupied) {
    final title = (data['title'] ?? '') as String;
    final query = (data['query'] ?? title) as String;
    final youtubeUrl = (data['youtubeUrl'] ?? '') as String;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Hàng 1: Back + Logo + Spacer + Ghế đang ngồi + Số ghế + Laser + Âm thanh
        Row(children: [
          Material(
            color: Colors.black.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              onTap: () => Navigator.pop(context),
              borderRadius: BorderRadius.circular(10),
              child: const Padding(
                padding: EdgeInsets.all(6),
                child: Icon(Icons.arrow_back_rounded, color: Colors.white, size: 16),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white12),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: const Color(0xFFE11D48),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 10),
              ),
              const SizedBox(width: 5),
              const Text('lô tô ciné',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 11)),
            ]),
          ),
          const Spacer(),
          if (_mySeat >= 0) ...[
            Material(
              color: const Color(0xFF0F766E),
              borderRadius: BorderRadius.circular(9),
              child: InkWell(
                onTap: _standUp,
                borderRadius: BorderRadius.circular(9),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
                  child: Text('#${_mySeat + 1} ✕',
                      style: const TextStyle(
                          color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800)),
                ),
              ),
            ),
            const SizedBox(width: 4),
          ],
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: Colors.white12),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.circle, size: 6, color: _playing ? const Color(0xFF4ADE80) : Colors.amber),
              const SizedBox(width: 4),
              Text('$occupied/48',
                  style: const TextStyle(
                      color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800)),
            ]),
          ),
          const SizedBox(width: 4),
          Material(
            color: Colors.black.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(9),
            child: InkWell(
              onTap: () => setState(() => _laserOn = !_laserOn),
              borderRadius: BorderRadius.circular(9),
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Icon(Icons.auto_awesome_rounded,
                    color: _laserOn ? const Color(0xFFFDE047) : Colors.white54, size: 15),
              ),
            ),
          ),
          const SizedBox(width: 4),
          Material(
            color: Colors.black.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(9),
            child: InkWell(
              onTap: () => _togglePlay(data, resolvedMediaUrl),
              borderRadius: BorderRadius.circular(9),
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Icon(_playing ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                    color: _playing ? const Color(0xFF4ADE80) : Colors.redAccent, size: 15),
              ),
            ),
          ),
        ]),
        const SizedBox(height: 5),
        // Hàng 2: Tên bài đang chiếu + Phát/Dừng + Chuyển bài + MV
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: Colors.white12),
          ),
          child: Row(children: [
            const Icon(Icons.music_note_rounded, color: Color(0xFF38BDF8), size: 14),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(width: 6),
            InkWell(
              onTap: () => _togglePlay(data, resolvedMediaUrl),
              child: Icon(
                _playing ? Icons.pause_circle_filled_rounded : Icons.play_circle_fill_rounded,
                color: const Color(0xFF5EEAD4),
                size: 20,
              ),
            ),
            const SizedBox(width: 6),
            InkWell(
              onTap: () => _nextSong(data),
              child: const Icon(Icons.skip_next_rounded, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 6),
            InkWell(
              onTap: () => TtsService.instance.openUrl(
                youtubeUrl.isNotEmpty
                    ? youtubeUrl
                    : 'https://www.youtube.com/results?search_query=${Uri.encodeComponent(query)}',
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFDC2626),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text('MV ▶',
                    style: TextStyle(
                        color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w900)),
              ),
            ),
          ]),
        ),
      ],
    );
  }

  Widget _topLeftHud(Map<String, dynamic> data, String resolvedMediaUrl,
      {required bool isPhone}) {
    final title = (data['title'] ?? '') as String;
    final artist = (data['artist'] ?? '') as String;
    final requestedBy = (data['requestedBy'] ?? 'Admin đề xuất') as String;
    final bpm = data['bpm'] ?? 128;
    final query = (data['query'] ?? title) as String;
    final youtubeUrl = (data['youtubeUrl'] ?? '') as String;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(mainAxisSize: MainAxisSize.min, children: [
          Material(
            color: Colors.black.withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              onTap: () => Navigator.pop(context),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: EdgeInsets.all(isPhone ? 6 : 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white12),
                ),
                child: Icon(Icons.arrow_back_rounded,
                    color: Colors.white, size: isPhone ? 16 : 18),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: EdgeInsets.symmetric(horizontal: isPhone ? 8 : 11, vertical: isPhone ? 5 : 7),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white12),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE11D48),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 12),
              ),
              const SizedBox(width: 6),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  'lô tô ciné',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: isPhone ? 11.5 : 13.5,
                    height: 1.05,
                  ),
                ),
                if (!isPhone)
                  const Text(
                    'PHÒNG CHIẾU CHUNG / 01',
                    style: TextStyle(color: Colors.white54, fontSize: 8.5, letterSpacing: 0.6),
                  ),
              ]),
            ]),
          ),
        ]),
        if (isPhone) ...[
          const SizedBox(height: 6),
          // Thanh điều khiển gọn cho điện thoại: Tên bài + Phát/Dừng + Chuyển bài + MV
          Container(
            constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width - 20),
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.62),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white12),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              InkWell(
                onTap: () => _togglePlay(data, resolvedMediaUrl),
                child: Icon(
                  _playing ? Icons.pause_circle_filled_rounded : Icons.play_circle_fill_rounded,
                  color: const Color(0xFF5EEAD4),
                  size: 20,
                ),
              ),
              const SizedBox(width: 6),
              InkWell(
                onTap: () => _nextSong(data),
                child: const Icon(Icons.skip_next_rounded, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 6),
              InkWell(
                onTap: () => TtsService.instance.openUrl(
                  youtubeUrl.isNotEmpty
                      ? youtubeUrl
                      : 'https://www.youtube.com/results?search_query=${Uri.encodeComponent(query)}',
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDC2626),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text('MV ▶',
                      style: TextStyle(
                          color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w900)),
                ),
              ),
            ]),
          ),
        ] else ...[
          const SizedBox(height: 12),
          Container(
            width: 248,
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'TRÊN MÀN ẢNH',
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '$requestedBy • $artist',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white60, fontSize: 10.5),
                ),
                const SizedBox(height: 9),
                Material(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(9),
                  child: InkWell(
                    onTap: () => _nextSong(data),
                    borderRadius: BorderRadius.circular(9),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: const Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.skip_next_rounded, color: Colors.white, size: 15),
                        SizedBox(width: 5),
                        Text(
                          'Chuyển bài tiếp theo',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ]),
                    ),
                  ),
                ),
                const SizedBox(height: 7),
                Row(mainAxisSize: MainAxisSize.min, children: [
                  Material(
                    color: const Color(0xFF0F766E).withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(8),
                    child: InkWell(
                      onTap: () => _togglePlay(data, resolvedMediaUrl),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFF2DD4BF).withValues(alpha: 0.45)),
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(
                            _playing
                                ? Icons.pause_circle_filled_rounded
                                : Icons.play_circle_fill_rounded,
                            color: const Color(0xFF5EEAD4),
                            size: 14,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            resolvedMediaUrl.isNotEmpty
                                ? (_playing ? 'Đang phát' : 'Tạm dừng')
                                : 'Disco $bpm BPM',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ]),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Material(
                    color: const Color(0xFFDC2626),
                    borderRadius: BorderRadius.circular(8),
                    child: InkWell(
                      onTap: () => TtsService.instance.openUrl(
                        youtubeUrl.isNotEmpty
                            ? youtubeUrl
                            : 'https://www.youtube.com/results?search_query=${Uri.encodeComponent(query)}',
                      ),
                      borderRadius: BorderRadius.circular(8),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                        child: Text(
                          'MV ▶',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  ),
                ]),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _topStatusPill(int occupied) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(
          Icons.circle,
          size: 8,
          color: _playing ? const Color(0xFF4ADE80) : Colors.amber,
        ),
        const SizedBox(width: 6),
        Text(
          _playing ? 'Đang chiếu' : 'Tạm dừng',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(width: 10),
        const Text('|', style: TextStyle(color: Colors.white24, fontSize: 12)),
        const SizedBox(width: 10),
        const Icon(Icons.people_alt_rounded, color: Colors.white70, size: 14),
        const SizedBox(width: 5),
        Text(
          '$occupied / 48 ghế',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ]),
    );
  }

  Widget _topRightHud(
      AppUser me, Map<String, dynamic> data, String resolvedMediaUrl, int occupied,
      {required bool isPhone}) {
    Widget iconBtn(IconData icon, String tooltip, VoidCallback onTap, {Color? activeColor}) =>
        Tooltip(
          message: tooltip,
          child: Material(
            color: Colors.black.withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(11),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(11),
              child: Container(
                padding: EdgeInsets.all(isPhone ? 6 : 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: Colors.white12),
                ),
                child: Icon(icon, color: activeColor ?? Colors.white, size: isPhone ? 15 : 17),
              ),
            ),
          ),
        );

    return Row(mainAxisSize: MainAxisSize.min, children: [
      if (_mySeat >= 0) ...[
        Material(
          color: const Color(0xFF0F766E).withValues(alpha: 0.88),
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: _standUp,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: isPhone ? 7 : 10, vertical: isPhone ? 5 : 7),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF5EEAD4).withValues(alpha: 0.5)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.event_seat_rounded, color: Colors.white, size: 13),
                const SizedBox(width: 4),
                Text(
                  '#${_mySeat + 1} ✕',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ]),
            ),
          ),
        ),
        const SizedBox(width: 5),
      ],
      if (isPhone) ...[
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: Colors.white12),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.circle, size: 7, color: _playing ? const Color(0xFF4ADE80) : Colors.amber),
            const SizedBox(width: 4),
            Text('$occupied/48',
                style: const TextStyle(
                    color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w800)),
          ]),
        ),
        const SizedBox(width: 5),
      ] else ...[
        CoinBadge(coins: me.coins),
        const SizedBox(width: 7),
      ],
      iconBtn(
        Icons.auto_awesome_rounded,
        _laserOn ? 'Tắt đèn Laser' : 'Bật đèn Laser',
        () => setState(() => _laserOn = !_laserOn),
        activeColor: _laserOn ? const Color(0xFFFDE047) : Colors.white54,
      ),
      const SizedBox(width: 5),
      iconBtn(
        _playing ? Icons.volume_up_rounded : Icons.volume_off_rounded,
        _playing ? 'Tắt nhạc' : 'Bật nhạc',
        () => _togglePlay(data, resolvedMediaUrl),
        activeColor: _playing ? const Color(0xFF4ADE80) : Colors.redAccent,
      ),
    ]);
  }

  Widget _rightDock(AppUser me, Map<String, dynamic> data, {required bool isPhone}) {
    Widget btn(IconData icon, String label, VoidCallback onTap, {Color? color}) => Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: isPhone ? 6 : 8, horizontal: 4),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(icon, color: color ?? Colors.white, size: isPhone ? 17 : 19),
                const SizedBox(height: 2),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: isPhone ? 8 : 9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ]),
            ),
          ),
        );

    final qLen = (data['queue'] as List? ?? []).length;
    return Container(
      width: isPhone ? 48 : 60,
      padding: const EdgeInsets.symmetric(vertical: 5),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        btn(Icons.add_rounded, 'Gửi bài', () => _openAddSongSheet(me),
            color: const Color(0xFF38BDF8)),
        const Divider(height: 1, color: Colors.white10, indent: 8, endIndent: 8),
        btn(Icons.queue_music_rounded, 'Chờ ($qLen)', () => _openQueueSheet(data)),
        const Divider(height: 1, color: Colors.white10, indent: 8, endIndent: 8),
        btn(
          Icons.headphones_rounded,
          'Bàn DJ',
          () => setState(() => _showDjPanel = !_showDjPanel),
          color: _showDjPanel ? const Color(0xFFF472B6) : Colors.white,
        ),
        const Divider(height: 1, color: Colors.white10, indent: 8, endIndent: 8),
        ListenableBuilder(
          listenable: VoiceService.instance,
          builder: (_, _) {
            final v = VoiceService.instance;
            return btn(
              v.micOn ? Icons.mic_rounded : Icons.mic_off_rounded,
              v.micOn ? 'Đang nói' : 'Bật Mic',
              () async {
                final err = await v.toggleMic();
                if (err != null && mounted) {
                  showSnack(context, err, error: true);
                }
              },
              color: v.micOn ? const Color(0xFF4ADE80) : Colors.white70,
            );
          },
        ),
        const Divider(height: 1, color: Colors.white10, indent: 8, endIndent: 8),
        btn(Icons.favorite_rounded, 'Thả tim', () => _spawnReaction('❤️'),
            color: Colors.redAccent),
        const Divider(height: 1, color: Colors.white10, indent: 8, endIndent: 8),
        btn(Icons.local_fire_department_rounded, 'Quẩy!', () => _spawnReaction('🔥'),
            color: const Color(0xFFF59E0B)),
      ]),
    );
  }

  Widget _floatingDjBar(Map<String, dynamic> data) {
    Widget pad(String label, Color color, VoidCallback onTap) => Material(
          color: color.withValues(alpha: 0.28),
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: color),
              ),
              child: Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        alignment: WrapAlignment.center,
        children: [
          pad('📣 AIRHORN', const Color(0xFFEA580C), () {
            TtsService.instance.playDjSfx('airhorn');
            _spawnReaction('📣');
          }),
          pad('💥 BASS DROP', const Color(0xFF7C3AED), () {
            TtsService.instance.playDjSfx('drop');
            _spawnReaction('🔥');
          }),
          pad('✨ LASER', _laserOn ? const Color(0xFF10B981) : Colors.grey, () {
            setState(() => _laserOn = !_laserOn);
          }),
          pad('⏭ ĐỔI BÀI', const Color(0xFF0284C7), () => _nextSong(data)),
        ],
      ),
    );
  }

  Widget _recentTheaterChat() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _chatRef.orderBy('createdAt', descending: true).limit(3).snapshots(),
      builder: (_, s) {
        final docs = s.data?.docs ?? [];
        if (docs.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: docs.reversed.map((d) {
            final m = d.data();
            return Container(
              margin: const EdgeInsets.only(bottom: 5),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.58),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white10),
              ),
              child: RichText(
                text: TextSpan(children: [
                  TextSpan(
                    text: '${m['name'] ?? 'Khán giả'}: ',
                    style: const TextStyle(
                      color: Color(0xFF38BDF8),
                      fontWeight: FontWeight.w800,
                      fontSize: 11.5,
                    ),
                  ),
                  TextSpan(
                    text: (m['text'] ?? '') as String,
                    style: const TextStyle(color: Colors.white, fontSize: 11.5),
                  ),
                ]),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _bottomChatBar(AppUser me) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 460),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.76),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: Colors.white12),
        ),
        child: Row(children: [
          IconButton(
            onPressed: () => _spawnReaction('🎉'),
            icon: const Icon(Icons.sentiment_satisfied_alt_rounded,
                color: Colors.white70, size: 20),
            visualDensity: VisualDensity.compact,
            tooltip: 'Thả biểu cảm',
          ),
          Expanded(
            child: TextField(
              controller: _chatCtrl,
              style: const TextStyle(color: Colors.white, fontSize: 13),
              decoration: const InputDecoration(
                hintText: 'Nói gì với cả rạp đi...',
                hintStyle: TextStyle(color: Colors.white54, fontSize: 13),
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              ),
              onSubmitted: (_) => _sendTheaterChat(me),
            ),
          ),
          IconButton(
            onPressed: () => _sendTheaterChat(me),
            icon: const Icon(Icons.send_rounded, color: Color(0xFF38BDF8), size: 19),
            visualDensity: VisualDensity.compact,
            tooltip: 'Gửi',
          ),
        ]),
      ),
    );
  }
}

class _AnimatedFloatEmoji extends StatefulWidget {
  final _FloatingReaction item;
  const _AnimatedFloatEmoji({super.key, required this.item});

  @override
  State<_AnimatedFloatEmoji> createState() => _AnimatedFloatEmojiState();
}

class _AnimatedFloatEmojiState extends State<_AnimatedFloatEmoji>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    return AnimatedBuilder(
      animation: _c,
      builder: (_, _) => Positioned(
        left: w * widget.item.leftFrac,
        bottom: 80 + 260 * _c.value,
        child: IgnorePointer(
          child: Opacity(
            opacity: (1 - _c.value).clamp(0.0, 1.0),
            child: Text(widget.item.emoji, style: const TextStyle(fontSize: 32)),
          ),
        ),
      ),
    );
  }
}
