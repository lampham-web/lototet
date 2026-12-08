import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class PickedTheaterMedia {
  final String url;
  final String name;
  final String type; // 'video' | 'audio'
  final String mimeType;
  final Uint8List? bytes;
  const PickedTheaterMedia({
    required this.url,
    required this.name,
    required this.type,
    this.mimeType = 'video/mp4',
    this.bytes,
  });
}

String createBlobUrlFromBytes(Uint8List bytes, String mimeType) => '';

/// Trên Android / iOS: chọn Video trực tiếp từ thư viện điện thoại và đọc bytes để chia sẻ cho cả rạp.
Future<PickedTheaterMedia?> pickTheaterMediaFile() async {
  try {
    final picker = ImagePicker();
    final xfile = await picker.pickVideo(source: ImageSource.gallery);
    if (xfile == null) return null;
    final cleanName = xfile.name.replaceAll(RegExp(r'\.[^.]+$'), '');
    final len = await xfile.length();
    final bytes = len <= 18 * 1024 * 1024 ? await xfile.readAsBytes() : null;
    return PickedTheaterMedia(
      url: xfile.path,
      name: cleanName.isEmpty ? xfile.name : cleanName,
      type: 'video',
      mimeType: 'video/mp4',
      bytes: bytes,
    );
  } catch (_) {
    return null;
  }
}

/// Giao diện Rạp Chiếu Nhạc 3D tương tác đầy đủ cho Android & iOS (khi không dùng WebGL iframe).
class Cinema3DView extends StatefulWidget {
  final Map<String, dynamic> state;
  final ValueChanged<int> onSeatClick;
  final VoidCallback? onMediaEnded;
  const Cinema3DView({
    super.key,
    required this.state,
    required this.onSeatClick,
    this.onMediaEnded,
  });

  @override
  State<Cinema3DView> createState() => _Cinema3DViewState();
}

class _Cinema3DViewState extends State<Cinema3DView> with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat();

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;
    final title = (st['title'] ?? '') as String;
    final artist = (st['artist'] ?? '') as String;
    final lyrics = (st['lyrics'] ?? '') as String;
    final coverUrl = (st['coverUrl'] ?? '') as String;
    final playing = (st['playing'] ?? true) as bool;
    final laserOn = (st['laserOn'] ?? true) as bool;
    final myUid = (st['myUid'] ?? '') as String;
    final rawSeats = (st['seats'] as Map?) ?? const {};

    return Stack(children: [
      // 1. Nền kiến trúc tường rạp + đèn LED vàng ấm
      Positioned.fill(
        child: CustomPaint(painter: _MobileWallsPainter()),
      ),

      // 2. Sân khấu TV + 2 loa + DJ + 3 cụm ghế 48 chỗ
      Positioned.fill(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(10, 108, 62, 86),
          child: Column(children: [
            _tvAndSpeakers(title, artist, lyrics, coverUrl, playing),
            const SizedBox(height: 8),
            _djBadge(playing),
            const SizedBox(height: 12),
            _seatingGrid(rawSeats, myUid, playing),
          ]),
        ),
      ),

      // 3. Tia Laser Disco đa sắc
      if (laserOn && playing)
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _anim,
              builder: (_, _) => CustomPaint(painter: _MobileLaserPainter(_anim.value)),
            ),
          ),
        ),
    ]);
  }

  Widget _tvAndSpeakers(
      String title, String artist, String lyrics, String coverUrl, bool playing) {
    return Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
      _speaker(playing),
      const SizedBox(width: 6),
      Expanded(
        child: Column(children: [
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: const Color(0xFF1F242D),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF475569), width: 2),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF38BDF8).withValues(alpha: 0.25),
                  blurRadius: 24,
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF0F172A), Color(0xFF1E3A5F), Color(0xFF090D16)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(children: [
                  Row(children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: coverUrl.isNotEmpty
                          ? Image.network(
                              coverUrl,
                              width: 64,
                              height: 64,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => _vinylCover(playing),
                            )
                          : _vinylCover(playing),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF38BDF8),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          lyrics,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 10,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ]),
                    ),
                  ]),
                  const SizedBox(height: 8),
                  AnimatedBuilder(
                    animation: _anim,
                    builder: (_, _) => Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(18, (i) {
                        final h = playing
                            ? 4.0 + 14.0 * (0.5 + 0.5 * sin(_anim.value * 12 * pi + i * 0.6))
                            : 4.0;
                        return Container(
                          width: 4,
                          height: h,
                          decoration: BoxDecoration(
                            color: i.isEven ? const Color(0xFF38BDF8) : const Color(0xFFF472B6),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        );
                      }),
                    ),
                  ),
                ]),
              ),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'L Ô  T Ô  C I N É',
            style: TextStyle(color: Colors.white54, fontSize: 8.5, fontWeight: FontWeight.w900),
          ),
        ]),
      ),
      const SizedBox(width: 6),
      _speaker(playing),
    ]);
  }

  Widget _vinylCover(bool playing) => Container(
        width: 64,
        height: 64,
        decoration: const BoxDecoration(
          gradient: LinearGradient(colors: [Color(0xFF0F766E), Color(0xFF7C3AED)]),
        ),
        child: AnimatedBuilder(
          animation: _anim,
          builder: (_, child) =>
              Transform.rotate(angle: (playing ? _anim.value : 0) * 2 * pi, child: child),
          child: const Icon(Icons.album_rounded, color: Colors.white, size: 38),
        ),
      );

  Widget _speaker(bool playing) => AnimatedBuilder(
        animation: _anim,
        builder: (_, _) {
          final sc = playing ? 1.0 + 0.08 * sin(_anim.value * 14 * pi) : 1.0;
          return Container(
            width: 28,
            height: 112,
            decoration: BoxDecoration(
              color: const Color(0xFF232730),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Transform.scale(
                  scale: sc,
                  child: const CircleAvatar(radius: 7, backgroundColor: Color(0xFF475569)),
                ),
                Transform.scale(
                  scale: sc,
                  child: const CircleAvatar(radius: 9, backgroundColor: Color(0xFF475569)),
                ),
              ],
            ),
          );
        },
      );

  Widget _djBadge(bool playing) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFF1F242D),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF38BDF8).withValues(alpha: 0.4)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.headphones_rounded, color: Color(0xFFF472B6), size: 16),
          const SizedBox(width: 6),
          Text(
            playing ? '🎧 DJ LÔ TÔ đang đánh nhạc • Chạm ghế để ngồi!' : 'DJ đang tạm nghỉ',
            style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w700),
          ),
        ]),
      );

  Widget _seatingGrid(Map rawSeats, String myUid, bool playing) {
    const shirts = [
      Color(0xFF38BDF8),
      Color(0xFFF9A8D4),
      Color(0xFFA78BFA),
      Color(0xFF6EE7B7),
      Color(0xFFFDE68A),
      Color(0xFFFB923C),
    ];

    Widget chair(int idx) {
      final occ = rawSeats['$idx'] as Map?;
      final isMe = occ != null && occ['uid'] == myUid;
      final shirt = shirts[((occ?['shirtIdx'] ?? idx) as num).toInt() % shirts.length];

      return Expanded(
        child: GestureDetector(
          onTap: () => widget.onSeatClick(idx),
          child: Container(
            height: 46,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(
              color: isMe
                  ? const Color(0xFF0F766E)
                  : (occ != null ? const Color(0xFF465957) : const Color(0xFF2D383A)),
              borderRadius: BorderRadius.circular(7),
              border: Border.all(
                color: isMe ? const Color(0xFF5EEAD4) : Colors.white12,
                width: isMe ? 1.5 : 1,
              ),
            ),
            child: occ == null
                ? const Icon(Icons.chair_rounded, color: Colors.white24, size: 18)
                : AnimatedBuilder(
                    animation: _anim,
                    builder: (_, child) => Transform.translate(
                      offset: Offset(
                        0,
                        playing ? -sin((_anim.value * 4 * pi) + idx).abs() * 3.0 : 0,
                      ),
                      child: child,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircleAvatar(
                          radius: 8,
                          backgroundColor: shirt,
                          child: const Icon(Icons.person_rounded, size: 11, color: Colors.white),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          (occ['name'] ?? '') as String,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 7.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ),
      );
    }

    return Column(children: [
      for (var row = 0; row < 6; row++)
        Padding(
          padding: const EdgeInsets.only(bottom: 7),
          child: Row(children: [
            chair(row * 8 + 0),
            chair(row * 8 + 1),
            const SizedBox(width: 8),
            chair(row * 8 + 2),
            chair(row * 8 + 3),
            chair(row * 8 + 4),
            chair(row * 8 + 5),
            const SizedBox(width: 8),
            chair(row * 8 + 6),
            chair(row * 8 + 7),
          ]),
        ),
    ]);
  }
}

class _MobileWallsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF1A1D24), Color(0xFF111318), Color(0xFF0A0C10)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Offset.zero & size),
    );
    final led = Paint()
      ..color = const Color(0xFFFDE68A).withValues(alpha: 0.25)
      ..strokeWidth = 2;
    for (var i = 0; i < 2; i++) {
      final lx = 8.0 + i * 16.0;
      final rx = size.width - 8.0 - i * 16.0;
      canvas.drawLine(Offset(lx, 70), Offset(lx, size.height * 0.6), led);
      canvas.drawLine(Offset(rx, 70), Offset(rx, size.height * 0.6), led);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _MobileLaserPainter extends CustomPainter {
  final double t;
  _MobileLaserPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final origin = Offset(size.width * 0.5, 4);
    const colors = [
      Color(0xFF38BDF8),
      Color(0xFFF472B6),
      Color(0xFF4ADE80),
      Color(0xFFFBBF24),
      Color(0xFFA78BFA),
      Color(0xFFFB7185),
    ];
    for (var i = 0; i < colors.length; i++) {
      final sway = sin(t * 2 * pi + i * 1.1) * (size.width * 0.14);
      final tx = (size.width * (i + 0.5) / colors.length) + sway;
      canvas.drawLine(
        origin,
        Offset(tx, size.height),
        Paint()
          ..color = colors[i].withValues(alpha: 0.24)
          ..strokeWidth = 2.4,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MobileLaserPainter old) => old.t != t;
}
