import 'package:flutter/material.dart';
import '../utils/app_colors.dart';
import '../utils/event_categories.dart';

// banner_url bisa berupa URL (http...) atau path asset (assets/images/...).
class EventImage extends StatelessWidget {
  final String? url;
  final double? width;
  final double? height;
  final BoxFit fit;

  // Dipakai untuk memilih warna dan ikon pengganti saat event belum punya banner.
  final String? kategori;

  const EventImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.kategori,
  });

  // Warna ikon per kategori; kategori lain memakai biru aplikasi.
  static const _warna = <String, Color>{
    'Musik': Color(0xFF7C3AED),
    'Olahraga': Color(0xFFEA580C),
    'Seminar': Color(0xFF2563EB),
    'Seni': Color(0xFFDB2777),
    'Teknologi': Color(0xFF0891B2),
  };

  Widget _placeholder() {
    final warna = _warna[kategori] ?? AppColors.primaryBlue;
    IconData ikon = Icons.event_rounded;
    for (final k in eventCategoryItems) {
      if (k['name'] == kategori) ikon = k['icon'] as IconData;
    }

    // Latar pastel tipis di atas warna permukaan, supaya tetap serasi di mode terang dan gelap.
    return Container(
      width: width,
      height: height,
      color: Color.alphaBlend(warna.withValues(alpha: 0.12), AppColors.surfaceMuted),
      child: LayoutBuilder(
        builder: (context, c) {
          final sisi = [
            if (c.maxWidth.isFinite) c.maxWidth,
            if (c.maxHeight.isFinite) c.maxHeight,
          ];
          final dasar = sisi.isEmpty ? 120.0 : sisi.reduce((a, b) => a < b ? a : b);
          return Center(
            child: Icon(
              ikon,
              size: (dasar * 0.32).clamp(18.0, 52.0),
              color: warna.withValues(alpha: 0.75),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final path = url;
    if (path == null || path.isEmpty) return _placeholder();

    if (path.startsWith('http')) {
      return Image.network(
        path,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) => _placeholder(),
      );
    }

    return Image.asset(
      path,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (context, error, stackTrace) => _placeholder(),
    );
  }
}
