import 'package:flutter/material.dart';
import '../utils/app_palette.dart';

OutlineInputBorder _garis(Color warna, [double tebal = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: warna, width: tebal),
    );

// Gaya kolom isian untuk seluruh aplikasi. Dipasang di tema (app_theme.dart),
// jadi TextField biasa pun sudah ikut tampil seragam di mode terang maupun gelap.
InputDecorationTheme appInputTheme([AppPalette p = AppPalette.terang]) {
  return InputDecorationTheme(
    filled: true,
    fillColor: p.surface,
    isDense: false,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
    labelStyle: TextStyle(fontSize: 14, color: p.textMuted),
    floatingLabelStyle: TextStyle(fontSize: 14, color: p.primaryBlue),
    hintStyle: TextStyle(fontSize: 14, color: p.textHint),
    errorStyle: TextStyle(fontSize: 12, color: p.danger),
    prefixIconColor: WidgetStateColor.resolveWith(
      (s) => s.contains(WidgetState.focused) ? p.primaryBlue : p.textHint,
    ),
    border: _garis(p.border),
    enabledBorder: _garis(p.border),
    disabledBorder: _garis(p.divider),
    focusedBorder: _garis(p.primaryBlue, 1.6),
    errorBorder: _garis(p.danger),
    focusedErrorBorder: _garis(p.danger, 1.6),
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
