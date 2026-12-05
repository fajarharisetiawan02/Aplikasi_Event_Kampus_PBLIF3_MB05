import 'package:flutter/material.dart';
import 'app_colors.dart';

// Gaya teks baku. Ukuran yang dipakai di seluruh aplikasi:
// 10, 11, 12, 13, 14, 16, 18, 22, 24, 26, 28, 30.
class AppText {
  static const TextStyle pageTitle =
      TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.textDark);
  static const TextStyle heading =
      TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.textDark);
  static const TextStyle title =
      TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textDark);
  static const TextStyle sectionTitle =
      TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textDark);
  static const TextStyle cardTitle =
      TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textDark);
  static const TextStyle subtitle =
      TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textDark);
  static const TextStyle itemTitle =
      TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textDark);
  static const TextStyle body =
      TextStyle(fontSize: 14, height: 1.45, color: AppColors.textBody);
  static const TextStyle small =
      TextStyle(fontSize: 13, color: AppColors.textMuted);
  static const TextStyle caption =
      TextStyle(fontSize: 12, color: AppColors.textMuted);
  static const TextStyle tiny =
      TextStyle(fontSize: 11, color: AppColors.textMuted);
  static const TextStyle label =
      TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textDark);
  static const TextStyle micro =
      TextStyle(fontSize: 10, fontWeight: FontWeight.w600);
}
