import 'package:flutter/material.dart';
import 'app_colors.dart';

// Gaya teks baku (getter, karena warnanya mengikuti mode terang atau gelap). Ukuran yang dipakai di seluruh aplikasi:
// 10, 11, 12, 13, 14, 16, 18, 22, 24, 26, 28, 30.
class AppText {
  static TextStyle get pageTitle =>
      TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.textDark);
  static TextStyle get heading =>
      TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.textDark);
  static TextStyle get title =>
      TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textDark);
  static TextStyle get sectionTitle =>
      TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textDark);
  static TextStyle get cardTitle =>
      TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textDark);
  static TextStyle get subtitle =>
      TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textDark);
  static TextStyle get itemTitle =>
      TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textDark);
  static TextStyle get body =>
      TextStyle(fontSize: 14, height: 1.45, color: AppColors.textBody);
  static TextStyle get small =>
      TextStyle(fontSize: 13, color: AppColors.textMuted);
  static TextStyle get caption =>
      TextStyle(fontSize: 12, color: AppColors.textMuted);
  static TextStyle get tiny =>
      TextStyle(fontSize: 11, color: AppColors.textMuted);
  static TextStyle get label =>
      TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textDark);
  static TextStyle get micro =>
      TextStyle(fontSize: 10, fontWeight: FontWeight.w600);
}
