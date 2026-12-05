import 'package:flutter/material.dart';
import '../utils/app_colors.dart';

OutlineInputBorder _garis(Color warna, [double tebal = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: warna, width: tebal),
    );

// Gaya kolom isian untuk seluruh aplikasi. Dipasang di tema (app_theme.dart),
// jadi TextField biasa pun sudah ikut tampil seragam.
InputDecorationTheme appInputTheme() {
  return InputDecorationTheme(
    filled: true,
    fillColor: Colors.white,
    isDense: false,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
    labelStyle: const TextStyle(fontSize: 14, color: AppColors.textMuted),
    floatingLabelStyle: const TextStyle(fontSize: 14, color: AppColors.primaryBlue),
    hintStyle: const TextStyle(fontSize: 14, color: AppColors.textHint),
    errorStyle: const TextStyle(fontSize: 12, color: AppColors.danger),
    prefixIconColor: WidgetStateColor.resolveWith(
      (s) => s.contains(WidgetState.focused) ? AppColors.primaryBlue : AppColors.textHint,
    ),
    border: _garis(AppColors.border),
    enabledBorder: _garis(AppColors.border),
    disabledBorder: _garis(AppColors.divider),
    focusedBorder: _garis(AppColors.primaryBlue, 1.6),
    errorBorder: _garis(AppColors.danger),
    focusedErrorBorder: _garis(AppColors.danger, 1.6),
  );
}

// Dekorasi kolom isian. Semua form memakai fungsi ini, jangan membuat InputDecoration sendiri.
InputDecoration appInput({
  String? label,
  String? hint,
  IconData? icon,
  Widget? suffix,
  Color? isi,
  bool padat = false,
  bool sembunyikanCounter = false,
}) {
  return InputDecoration(
    labelText: label,
    hintText: hint,
    prefixIcon: icon == null ? null : Icon(icon, size: 20),
    suffixIcon: suffix,
    fillColor: isi,
    counterText: sembunyikanCounter ? '' : null,
    contentPadding: padat
        ? const EdgeInsets.symmetric(horizontal: 14, vertical: 12)
        : null,
  );
}
