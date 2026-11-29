import 'package:flutter/material.dart';

// Perpindahan halaman berupa fade pendek. Dipakai untuk momen "masuk ke alur login"
// (onboarding ke login, daftar berhasil ke login). Isi halaman sudah punya animasi
// masuk sendiri, jadi halamannya cukup memudar tanpa ikut bergeser.
Route<T> rutePudar<T>(Widget halaman) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 400),
    reverseTransitionDuration: const Duration(milliseconds: 300),
    pageBuilder: (_, _, _) => halaman,
    transitionsBuilder: (_, animation, _, child) => FadeTransition(
      opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
      child: child,
    ),
  );
}
