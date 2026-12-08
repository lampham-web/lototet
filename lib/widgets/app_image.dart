import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../services/image_service.dart';

/// Hiển thị ảnh từ URL hoặc data URI base64.
class AppImage extends StatelessWidget {
  final String src;
  final BoxFit fit;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;

  const AppImage(this.src,
      {super.key, this.fit = BoxFit.cover, this.width, this.height, this.borderRadius});

  @override
  Widget build(BuildContext context) {
    Widget child;
    if (src.isEmpty) {
      child = _placeholder();
    } else if (src.startsWith('data:')) {
      final bytes = ImageService.decode(src);
      child = bytes == null
          ? _placeholder()
          : Image.memory(bytes, fit: fit, width: width, height: height, gaplessPlayback: true);
    } else {
      child = Image.network(src,
          fit: fit,
          width: width,
          height: height,
          errorBuilder: (_, _, _) => _placeholder(),
          loadingBuilder: (c, w, p) => p == null
              ? w
              : SizedBox(
                  width: width,
                  height: height,
                  child: const Center(child: CircularProgressIndicator(strokeWidth: 2))));
    }
    if (borderRadius != null) child = ClipRRect(borderRadius: borderRadius!, child: child);
    return child;
  }

  Widget _placeholder() => Container(
        width: width,
        height: height,
        color: AppColors.cardLight,
        child: const Icon(Icons.image_outlined, color: AppColors.textDim),
      );
}
