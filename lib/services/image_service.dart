import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

/// Ảnh được nén và lưu dưới dạng data URI (base64) ngay trong Firestore,
/// giúp app chạy được với gói Firebase miễn phí (không cần Storage).
class ImageService {
  ImageService._();
  static final instance = ImageService._();

  final _picker = ImagePicker();

  Future<String?> pick({
    ImageSource source = ImageSource.gallery,
    double maxSize = 900,
    int quality = 65,
  }) async {
    final file = await _picker.pickImage(
      source: source,
      maxWidth: maxSize,
      maxHeight: maxSize,
      imageQuality: quality,
      preferredCameraDevice: CameraDevice.front,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    if (bytes.lengthInBytes > 700 * 1024) {
      throw Exception('Ảnh quá lớn, vui lòng chọn ảnh khác');
    }
    final mime = file.mimeType ?? 'image/jpeg';
    return 'data:$mime;base64,${base64Encode(bytes)}';
  }

  static final Map<int, Uint8List> _cache = {};

  static Uint8List? decode(String dataUri) {
    final key = dataUri.hashCode;
    final cached = _cache[key];
    if (cached != null) return cached;
    try {
      final bytes = base64Decode(dataUri.substring(dataUri.indexOf(',') + 1));
      if (_cache.length > 200) _cache.remove(_cache.keys.first);
      _cache[key] = bytes;
      return bytes;
    } catch (e) {
      debugPrint('decode image error $e');
      return null;
    }
  }
}
