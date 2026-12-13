import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_palette.dart';

// Sakelar mode gelap. Ubah ke false untuk mematikannya (aplikasi kembali selalu terang).
const bool kDarkModeAktif = true;

// Pilihan tema pengguna (Terang, Gelap, Ikuti sistem) yang disimpan di HP.
class TemaController {
  static const _kunci = 'tema_mode';

  static final ValueNotifier<ThemeMode> mode = ValueNotifier(ThemeMode.system);

  static Future<void> muat() async {
    final prefs = await SharedPreferences.getInstance();
    mode.value = switch (prefs.getString(_kunci)) {
      'terang' => ThemeMode.light,
      'gelap' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  static Future<void> atur(ThemeMode baru) async {
    // Palet diganti lebih dulu dan semua widget ditandai dibangun ulang, lalu mode diubah.
    // Dengan begitu satu frame saja sudah memakai warna yang benar (tidak ada kedipan).
    final binding = WidgetsBinding.instance;
    final gelap = baru == ThemeMode.dark ||
        (baru == ThemeMode.system &&
            binding.platformDispatcher.platformBrightness == Brightness.dark);
    AppPalette.aktif = kDarkModeAktif && gelap ? AppPalette.gelap : AppPalette.terang;
    _bangunUlangSemua();
    mode.value = baru;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kunci,
      switch (baru) {
        ThemeMode.light => 'terang',
        ThemeMode.dark => 'gelap',
        ThemeMode.system => 'sistem',
      },
    );
  }

  static void _bangunUlangSemua() {
    void bangun(Element e) {
      e.markNeedsBuild();
      e.visitChildren(bangun);
    }

    WidgetsBinding.instance.rootElement?.visitChildren(bangun);
  }

  // Dipanggil dari MaterialApp.builder: menyamakan AppColors dengan tema yang sedang tampil.
  // Dipakai saat tema berganti tanpa lewat atur(), misalnya mode sistem berubah dari luar.
  static void sinkron(BuildContext context) {
    final p = Theme.of(context).extension<AppPalette>() ?? AppPalette.terang;
    if (identical(p, AppPalette.aktif)) return;
    AppPalette.aktif = p;
    // Mode sistem berubah dari luar aplikasi: bangun ulang setelah frame ini selesai.
    WidgetsBinding.instance.addPostFrameCallback((_) => _bangunUlangSemua());
  }
}
