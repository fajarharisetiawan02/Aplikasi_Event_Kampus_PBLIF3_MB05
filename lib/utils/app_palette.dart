import 'package:flutter/material.dart';

// Palet warna yang ikut berganti saat mode terang atau gelap.
// AppColors membaca palet yang sedang aktif (AppPalette.aktif), jadi seluruh layar ikut berganti
// tanpa mengubah cara memakai AppColors. context.pal tetap tersedia untuk kode yang punya context.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  final Color primaryBlue;
  final Color lightBlue;
  final Color accentYellow;
  final Color accentOrange;
  final Color background;
  final Color surface;
  final Color surfaceMuted;
  final Color textDark;
  final Color textBody;
  final Color textMuted;
  final Color textHint;
  final Color divider;
  final Color border;
  final Color iconSoft;
  final Color danger;
  final Color dangerDark;
  final Color dangerSoft;
  final Color success;
  final Color successDark;
  final Color successSoft;
  final Color warningDark;
  final Color warningSoft;
  final Color infoSoft;
  final Color shadow;

  // Palet yang sedang dipakai aplikasi. Diatur oleh TemaController.sinkron() di main.dart.
  static AppPalette aktif = terang;

  const AppPalette({
    required this.primaryBlue,
    required this.lightBlue,
    required this.accentYellow,
    required this.accentOrange,
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.textDark,
    required this.textBody,
    required this.textMuted,
    required this.textHint,
    required this.divider,
    required this.border,
    required this.iconSoft,
    required this.danger,
    required this.dangerDark,
    required this.dangerSoft,
    required this.success,
    required this.successDark,
    required this.successSoft,
    required this.warningDark,
    required this.warningSoft,
    required this.infoSoft,
    required this.shadow,
  });

  // Mode terang: nilai warna asli aplikasi, jadi tampilan terang tidak berubah.
  static const AppPalette terang = AppPalette(
    primaryBlue: Color(0xFF1565E0),
    lightBlue: Color(0xFF4FA3F7),
    accentYellow: Color(0xFFFFB300),
    accentOrange: Color(0xFFFF8F00),
    background: Color(0xFFF5F8FF),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFF1F5F9),
    textDark: Color(0xFF1A1A2E),
    textBody: Color(0xFF475569),
    textMuted: Color(0xFF64748B),
    textHint: Color(0xFF94A3B8),
    divider: Color(0xFFE5EAF5),
    border: Color(0xFFD1D9E6),
    iconSoft: Color(0xFFCBD5E1),
    danger: Color(0xFFDC2626),
    dangerDark: Color(0xFF991B1B),
    dangerSoft: Color(0xFFFDECEC),
    success: Color(0xFF16A34A),
    successDark: Color(0xFF145C33),
    successSoft: Color(0xFFE8F7EE),
    warningDark: Color(0xFF8A4B00),
    warningSoft: Color(0xFFFFF4E0),
    infoSoft: Color(0xFFE3EEFD),
    shadow: Color(0x0A000000),
  );

  // Mode gelap: latar biru tua, teks terang, dan biru utama sedikit lebih terang supaya terbaca.
  static const AppPalette gelap = AppPalette(
    primaryBlue: Color(0xFF3B82F6),
    lightBlue: Color(0xFF7DB7FA),
    accentYellow: Color(0xFFFFB300),
    accentOrange: Color(0xFFFF9A1F),
    background: Color(0xFF0B1220),
    surface: Color(0xFF151E32),
    surfaceMuted: Color(0xFF1E293B),
    textDark: Color(0xFFE8EEF9),
    textBody: Color(0xFFCBD5E1),
    textMuted: Color(0xFF94A3B8),
    textHint: Color(0xFF64748B),
    divider: Color(0xFF26324A),
    border: Color(0xFF334155),
    iconSoft: Color(0xFF475569),
    danger: Color(0xFFF87171),
    dangerDark: Color(0xFFFCA5A5),
    dangerSoft: Color(0xFF3A1A1D),
    success: Color(0xFF4ADE80),
    successDark: Color(0xFF86EFAC),
    successSoft: Color(0xFF12301F),
    warningDark: Color(0xFFFBBF24),
    warningSoft: Color(0xFF3A2A0C),
    infoSoft: Color(0xFF172A4D),
    shadow: Color(0x66000000),
  );

  @override
  AppPalette copyWith({
    Color? primaryBlue,
    Color? lightBlue,
    Color? accentYellow,
    Color? accentOrange,
    Color? background,
    Color? surface,
    Color? surfaceMuted,
    Color? textDark,
    Color? textBody,
    Color? textMuted,
    Color? textHint,
    Color? divider,
    Color? border,
    Color? iconSoft,
    Color? danger,
    Color? dangerDark,
    Color? dangerSoft,
    Color? success,
    Color? successDark,
    Color? successSoft,
    Color? warningDark,
    Color? warningSoft,
    Color? infoSoft,
    Color? shadow,
  }) {
    return AppPalette(
      primaryBlue: primaryBlue ?? this.primaryBlue,
      lightBlue: lightBlue ?? this.lightBlue,
      accentYellow: accentYellow ?? this.accentYellow,
      accentOrange: accentOrange ?? this.accentOrange,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      textDark: textDark ?? this.textDark,
      textBody: textBody ?? this.textBody,
      textMuted: textMuted ?? this.textMuted,
      textHint: textHint ?? this.textHint,
      divider: divider ?? this.divider,
      border: border ?? this.border,
      iconSoft: iconSoft ?? this.iconSoft,
      danger: danger ?? this.danger,
      dangerDark: dangerDark ?? this.dangerDark,
      dangerSoft: dangerSoft ?? this.dangerSoft,
      success: success ?? this.success,
      successDark: successDark ?? this.successDark,
      successSoft: successSoft ?? this.successSoft,
      warningDark: warningDark ?? this.warningDark,
      warningSoft: warningSoft ?? this.warningSoft,
      infoSoft: infoSoft ?? this.infoSoft,
      shadow: shadow ?? this.shadow,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      primaryBlue: Color.lerp(primaryBlue, other.primaryBlue, t)!,
      lightBlue: Color.lerp(lightBlue, other.lightBlue, t)!,
      accentYellow: Color.lerp(accentYellow, other.accentYellow, t)!,
      accentOrange: Color.lerp(accentOrange, other.accentOrange, t)!,
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      textDark: Color.lerp(textDark, other.textDark, t)!,
      textBody: Color.lerp(textBody, other.textBody, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      textHint: Color.lerp(textHint, other.textHint, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      border: Color.lerp(border, other.border, t)!,
      iconSoft: Color.lerp(iconSoft, other.iconSoft, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerDark: Color.lerp(dangerDark, other.dangerDark, t)!,
      dangerSoft: Color.lerp(dangerSoft, other.dangerSoft, t)!,
      success: Color.lerp(success, other.success, t)!,
      successDark: Color.lerp(successDark, other.successDark, t)!,
      successSoft: Color.lerp(successSoft, other.successSoft, t)!,
      warningDark: Color.lerp(warningDark, other.warningDark, t)!,
      warningSoft: Color.lerp(warningSoft, other.warningSoft, t)!,
      infoSoft: Color.lerp(infoSoft, other.infoSoft, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
    );
  }
}

extension AppPaletteContext on BuildContext {
  // Palet untuk tema yang sedang aktif. Kalau tema tidak memasangnya, dipakai mode terang.
  AppPalette get pal => Theme.of(this).extension<AppPalette>() ?? AppPalette.terang;
}
