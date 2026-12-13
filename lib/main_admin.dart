import 'package:flutter/material.dart';
import 'screens/admin/admin_login_screen.dart';
import 'utils/app_theme.dart';
import 'utils/tema_controller.dart';

// Pintu masuk admin (web). Jalankan dengan:
//   flutter run -t lib/main_admin.dart -d chrome
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await TemaController.muat();
  runApp(const AdminApp());
}

// Teks dibuat rapat seperti web pada umumnya (tanpa jarak antarhuruf bawaan Material).
TextTheme _rapat(TextTheme t) {
  TextStyle? r(TextStyle? s) => s?.copyWith(letterSpacing: 0);
  return t.copyWith(
    displayLarge: r(t.displayLarge),
    displayMedium: r(t.displayMedium),
    displaySmall: r(t.displaySmall),
    headlineLarge: r(t.headlineLarge),
    headlineMedium: r(t.headlineMedium),
    headlineSmall: r(t.headlineSmall),
    titleLarge: r(t.titleLarge),
    titleMedium: r(t.titleMedium),
    titleSmall: r(t.titleSmall),
    bodyLarge: r(t.bodyLarge),
    bodyMedium: r(t.bodyMedium),
    bodySmall: r(t.bodySmall),
    labelLarge: r(t.labelLarge),
    labelMedium: r(t.labelMedium),
    labelSmall: r(t.labelSmall),
  );
}

class AdminApp extends StatelessWidget {
  const AdminApp({super.key});

  // DM Sans (dibundel); kalau ada huruf yang tidak tersedia, jatuh ke Inter.
  // Teks dibuat rapat seperti web, selebihnya memakai tema yang sama dengan aplikasi mobile.
  ThemeData _sesuaikan(ThemeData tema) {
    // Tombol memudarkan warnanya 200 ms saat tema berganti; dimatikan supaya langsung berganti.
    ButtonStyle tanpaAnimasi(ButtonStyle? gaya) => (gaya ?? const ButtonStyle()).copyWith(animationDuration: Duration.zero);

    final dasar = tema.copyWith(
      textTheme: tema.textTheme.apply(fontFamilyFallback: const ['Inter']),
      elevatedButtonTheme: ElevatedButtonThemeData(style: tanpaAnimasi(tema.elevatedButtonTheme.style)),
      filledButtonTheme: FilledButtonThemeData(style: tanpaAnimasi(tema.filledButtonTheme.style)),
      outlinedButtonTheme: OutlinedButtonThemeData(style: tanpaAnimasi(tema.outlinedButtonTheme.style)),
      textButtonTheme: TextButtonThemeData(style: tanpaAnimasi(tema.textButtonTheme.style)),
      iconButtonTheme: IconButtonThemeData(style: tanpaAnimasi(tema.iconButtonTheme.style)),
    );
    return dasar.copyWith(textTheme: _rapat(dasar.textTheme));
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: TemaController.mode,
      builder: (context, mode, _) {
        return MaterialApp(
          title: 'EventIn Admin',
          debugShowCheckedModeBanner: false,
          theme: _sesuaikan(AppTheme.light(fontFamily: 'DM Sans')),
          darkTheme: _sesuaikan(AppTheme.dark(fontFamily: 'DM Sans')),
          themeMode: kDarkModeAktif ? mode : ThemeMode.light,
          // Ganti tema langsung, tanpa animasi, supaya warna AppColors ikut berganti serempak.
          themeAnimationDuration: Duration.zero,
          builder: (context, child) {
            TemaController.sinkron(context);
            return child ?? const SizedBox.shrink();
          },
          home: const AdminLoginScreen(),
        );
      },
    );
  }
}
