import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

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

/// Tạo Blob URL trên trình duyệt từ dữ liệu bytes tải về từ Firestore để mọi người cùng xem!
String createBlobUrlFromBytes(Uint8List bytes, String mimeType) {
  final parts = <JSAny>[bytes.toJS].toJS;
  final blob = web.Blob(parts, web.BlobPropertyBag(type: mimeType));
  return web.URL.createObjectURL(blob);
}

/// Mở hộp thoại chọn file Nhạc (MP3/WAV/M4A) hoặc Video (MP4/WebM/MOV) từ máy tính hoặc điện thoại.
Future<PickedTheaterMedia?> pickTheaterMediaFile() {
  final completer = Completer<PickedTheaterMedia?>();
  final input = web.document.createElement('input') as web.HTMLInputElement
    ..type = 'file'
    ..accept = 'video/*,audio/*,.mp4,.webm,.mov,.mp3,.wav,.m4a,.ogg';

  void onChange(web.Event _) {
    final files = input.files;
    if (files == null || files.length == 0) {
      if (!completer.isCompleted) completer.complete(null);
      return;
    }
    final file = files.item(0);
    if (file == null) {
      if (!completer.isCompleted) completer.complete(null);
      return;
    }
    final url = web.URL.createObjectURL(file);
    final mime = file.type.toLowerCase();
    final lowerName = file.name.toLowerCase();
    final isVideo = mime.startsWith('video/') ||
        lowerName.endsWith('.mp4') ||
        lowerName.endsWith('.webm') ||
        lowerName.endsWith('.mov');
    final resolvedMime = mime.isNotEmpty ? mime : (isVideo ? 'video/mp4' : 'audio/mpeg');
    final cleanName = file.name.replaceAll(RegExp(r'\.[^.]+$'), '');

    // Đọc bytes (giới hạn 18MB để có thể đẩy lên Firestore cho cả phòng cùng xem!)
    if (file.size <= 18 * 1024 * 1024) {
      final reader = web.FileReader();
      reader.addEventListener(
        'loadend',
        ((web.Event _) {
          Uint8List? data;
          final res = reader.result;
          if (res != null && res.isA<JSArrayBuffer>()) {
            data = (res as JSArrayBuffer).toDart.asUint8List();
          }
          if (!completer.isCompleted) {
            completer.complete(PickedTheaterMedia(
              url: url,
              name: cleanName.isEmpty ? file.name : cleanName,
              type: isVideo ? 'video' : 'audio',
              mimeType: resolvedMime,
              bytes: data,
            ));
          }
        }).toJS,
      );
      reader.readAsArrayBuffer(file);
    } else {
      if (!completer.isCompleted) {
        completer.complete(PickedTheaterMedia(
          url: url,
          name: cleanName.isEmpty ? file.name : cleanName,
          type: isVideo ? 'video' : 'audio',
          mimeType: resolvedMime,
        ));
      }
    }
  }

  input.addEventListener('change', onChange.toJS);
  input.addEventListener(
    'cancel',
    ((web.Event _) {
      if (!completer.isCompleted) completer.complete(null);
    }).toJS,
  );
  input.click();
  return completer.future;
}

/// Nhúng cảnh Rạp Chiếu Nhạc 3D WebGL (Three.js) vào Flutter Web + giao tiếp 2 chiều.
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

class _Cinema3DViewState extends State<Cinema3DView> {
  static int _idCounter = 0;
  late final String _viewType = 'loto-cinema-3d-${_idCounter++}';
  web.HTMLIFrameElement? _iframe;
  late final JSFunction _msgListener;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int viewId) {
      final el = web.document.createElement('iframe') as web.HTMLIFrameElement
        ..src = 'cinema3d.html'
        ..referrerPolicy = 'strict-origin-when-cross-origin'
        ..style.border = 'none'
        ..style.width = '100%'
        ..style.height = '100%'
        ..allow = 'accelerometer; autoplay; encrypted-media; gyroscope; picture-in-picture; fullscreen';
      _iframe = el;
      return el;
    });

    _msgListener = ((web.Event event) {
      final me = event as web.MessageEvent;
      final data = me.data.dartify();
      if (data is Map) {
        if (data['type'] == 'cinemaReady') {
          _ready = true;
          _postState();
        } else if (data['type'] == 'seatClick') {
          final seat = data['seat'];
          if (seat is num) widget.onSeatClick(seat.toInt());
        } else if (data['type'] == 'mediaEnded') {
          widget.onMediaEnded?.call();
        }
      }
    }).toJS;
    web.window.addEventListener('message', _msgListener);
  }

  void _postState() {
    if (!_ready || _iframe?.contentWindow == null) return;
    _iframe!.contentWindow!.postMessage(
      {'type': 'syncTheater', 'payload': widget.state}.jsify(),
      '*'.toJS,
    );
  }

  @override
  void didUpdateWidget(covariant Cinema3DView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _postState();
  }

  @override
  void dispose() {
    web.window.removeEventListener('message', _msgListener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return HtmlElementView(viewType: _viewType);
  }
}
