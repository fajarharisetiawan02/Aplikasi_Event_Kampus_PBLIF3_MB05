import 'package:flutter/material.dart';
import 'app_palette.dart';

// Semua warna di sini, layar tidak menulis Color(0xFF...) sendiri. Ikut palet aktif, jadi tidak bisa
// const.
class AppColors {
  static Color get primaryBlue => AppPalette.aktif.primaryBlue;
  static Color get lightBlue => AppPalette.aktif.lightBlue;
  static Color get accentYellow => AppPalette.aktif.accentYellow;
  static Color get accentOrange => AppPalette.aktif.accentOrange;
  static Color get background => AppPalette.aktif.background;
  static Color get surface => AppPalette.aktif.surface;
  static Color get textDark => AppPalette.aktif.textDark;
  static Color get textBody => AppPalette.aktif.textBody;
  static Color get textMuted => AppPalette.aktif.textMuted;
  static Color get textHint => AppPalette.aktif.textHint;
  static Color get divider => AppPalette.aktif.divider;
  static Color get border => AppPalette.aktif.border;
  static Color get surfaceMuted => AppPalette.aktif.surfaceMuted;
  static Color get iconSoft => AppPalette.aktif.iconSoft; // ikon besar di tampilan kosong
  static Color get danger => AppPalette.aktif.danger;
  static Color get dangerDark => AppPalette.aktif.dangerDark;
  static Color get dangerSoft => AppPalette.aktif.dangerSoft;
  static Color get success => AppPalette.aktif.success;
  static Color get successDark => AppPalette.aktif.successDark;
  static Color get successSoft => AppPalette.aktif.successSoft;
  static Color get warningDark => AppPalette.aktif.warningDark;
  static Color get warningSoft => AppPalette.aktif.warningSoft;
  static Color get infoSoft => AppPalette.aktif.infoSoft;
  static Color get shadow => AppPalette.aktif.shadow; // bayangan kartu

  // Warna pelengkap untuk ikon statistik, kategori, dan peran. Di mode gelap dibuat lebih terang agar terbaca.
  static Color get ungu => modeGelap ? const Color(0xFFA78BFA) : const Color(0xFF7C3AED);
  static Color get tosca => modeGelap ? const Color(0xFF22D3EE) : const Color(0xFF0891B2);
  static Color get jinggaTua => modeGelap ? const Color(0xFFFB923C) : const Color(0xFFEA580C);
  static Color get merahMuda => modeGelap ? const Color(0xFFF472B6) : const Color(0xFFDB2777);

  // Awal gradasi biru pada kepala beranda, kartu saldo, dan avatar penyelenggara (ujung lainnya primaryBlue).
  static Color get biruTua => modeGelap ? const Color(0xFF2563EB) : const Color(0xFF1D4ED8);

  // Teks pendamping di atas latar biru; sama di kedua mode.
  static const Color biruPucat = Color(0xFFDBEAFE);

  // Warna merek dan penanda yang tidak boleh berubah antar mode.
  static const Color whatsapp = Color(0xFF25D366);
  static const Color merahLencana = Color(0xFFEF4444);

  // Warna ikon tiap kategori; kategori lain memakai biru utama. Dipakai di gambar event dan grafik admin.
  static Color warnaKategori(String? nama) {
    switch (nama) {
      case 'Musik':
        return ungu;
      case 'Olahraga':
        return jinggaTua;
      case 'Seni':
        return merahMuda;
      case 'Teknologi':
        return tosca;
      default:
        return primaryBlue;
    }
  }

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
