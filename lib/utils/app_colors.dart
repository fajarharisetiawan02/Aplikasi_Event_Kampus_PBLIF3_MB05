import 'package:flutter/material.dart';

// Semua warna aplikasi ada di sini. Layar tidak boleh menulis Color(0xFF...) sendiri.
class AppColors {
  // warna diambil dari logo EventIn
  static const Color primaryBlue = Color(0xFF1565E0);
  static const Color lightBlue = Color(0xFF4FA3F7);
  static const Color accentYellow = Color(0xFFFFB300);
  static const Color accentOrange = Color(0xFFFF8F00);
  static const Color background = Color(0xFFF5F8FF);
  static const Color textDark = Color(0xFF1A1A2E);

  // teks
  static const Color textBody = Color(0xFF475569); // isi paragraf
  static const Color textMuted = Color(0xFF64748B); // keterangan, label
  static const Color textHint = Color(0xFF94A3B8); // hint, ikon redup

  // garis dan permukaan
  static const Color divider = Color(0xFFE5EAF5); // bingkai kartu, pemisah
  static const Color border = Color(0xFFD1D9E6); // garis kolom isian
  static const Color surfaceMuted = Color(0xFFF1F5F9); // kotak abu muda
  static const Color iconSoft = Color(0xFFCBD5E1); // ikon besar di tampilan kosong

  // status
  static const Color danger = Color(0xFFDC2626);
  static const Color dangerDark = Color(0xFF991B1B);
  static const Color dangerSoft = Color(0xFFFDECEC);
  static const Color success = Color(0xFF16A34A);
  static const Color successDark = Color(0xFF145C33);
  static const Color successSoft = Color(0xFFE8F7EE);
  static const Color warningDark = Color(0xFF8A4B00);
  static const Color warningSoft = Color(0xFFFFF4E0);
  static const Color infoSoft = Color(0xFFE3EEFD);
}
