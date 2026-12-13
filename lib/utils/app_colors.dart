import 'package:flutter/material.dart';
import 'app_palette.dart';

// Semua warna aplikasi ada di sini. Layar tidak boleh menulis Color(0xFF...) sendiri.
// Nilainya mengikuti palet yang aktif (terang atau gelap), jadi tidak bisa dipakai di dalam
// ekspresi const. Nilai asli tiap warna ada di app_palette.dart.
class AppColors {
  static Color get primaryBlue => AppPalette.aktif.primaryBlue; // warna utama (logo EventIn)
  static Color get lightBlue => AppPalette.aktif.lightBlue; // biru muda (logo)
  static Color get accentYellow => AppPalette.aktif.accentYellow; // kuning aksen (logo)
  static Color get accentOrange => AppPalette.aktif.accentOrange; // oranye aksen (logo)
  static Color get background => AppPalette.aktif.background; // latar layar
  static Color get surface => AppPalette.aktif.surface; // permukaan kartu, dialog, dan kolom isian
  static Color get textDark => AppPalette.aktif.textDark; // teks utama
  static Color get textBody => AppPalette.aktif.textBody; // isi paragraf
  static Color get textMuted => AppPalette.aktif.textMuted; // keterangan, label
  static Color get textHint => AppPalette.aktif.textHint; // hint, ikon redup
  static Color get divider => AppPalette.aktif.divider; // bingkai kartu, pemisah
  static Color get border => AppPalette.aktif.border; // garis kolom isian
  static Color get surfaceMuted => AppPalette.aktif.surfaceMuted; // kotak abu muda
  static Color get iconSoft => AppPalette.aktif.iconSoft; // ikon besar di tampilan kosong
  static Color get danger => AppPalette.aktif.danger; // merah
  static Color get dangerDark => AppPalette.aktif.dangerDark; // merah tua
  static Color get dangerSoft => AppPalette.aktif.dangerSoft; // latar merah muda
  static Color get success => AppPalette.aktif.success; // hijau
  static Color get successDark => AppPalette.aktif.successDark; // hijau tua
  static Color get successSoft => AppPalette.aktif.successSoft; // latar hijau muda
  static Color get warningDark => AppPalette.aktif.warningDark; // oranye tua
  static Color get warningSoft => AppPalette.aktif.warningSoft; // latar kuning muda
  static Color get infoSoft => AppPalette.aktif.infoSoft; // latar biru muda
  static Color get shadow => AppPalette.aktif.shadow; // bayangan kartu

  // True kalau mode gelap sedang aktif. Dipakai untuk memilih logo yang tulisannya putih.
  static bool get modeGelap => identical(AppPalette.aktif, AppPalette.gelap);

  // Bayangan berwarna (cahaya). Di mode gelap dihilangkan karena terlihat seperti menyala.
  static Color cahaya(Color warna, double alpha) =>
      identical(AppPalette.aktif, AppPalette.gelap) ? Colors.transparent : warna.withValues(alpha: alpha);

  // Gradasi latar layar masuk, daftar, OTP, dan splash. Di mode gelap latarnya rata.
  static List<Color> get gradasiLatar => identical(AppPalette.aktif, AppPalette.gelap)
      ? [background, background, background]
      : [infoSoft, background, surface];
}
