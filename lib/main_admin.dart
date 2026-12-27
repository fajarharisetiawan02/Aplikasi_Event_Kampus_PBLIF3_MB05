import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'screens/admin/admin_gerbang.dart';
import 'utils/admin_alamat.dart';
import 'utils/app_theme.dart';
import 'utils/tema_controller.dart';

// Pintu masuk admin (web). Jalankan dengan:
//   flutter run -t lib/main_admin.dart -d chrome
Future<void> main() async {
  // Alamat tanpa tanda # (misalnya /keuangan/refund), bukan /#/keuangan/refund.
  usePathUrlStrategy();
  WidgetsFlutterBinding.ensureInitialized();
  await TemaController.muat();
  runApp(const AdminApp());
}

// Tanpa jarak antarhuruf bawaan Material.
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

final _pengurai = PenguraiAlamatAdmin();
final _pengelola = PengelolaAlamatAdmin(awal: const AdminGerbang());

class AdminApp extends StatelessWidget {
  const AdminApp({super.key});

  // DM Sans, cadangannya Inter.
  ThemeData _sesuaikan(ThemeData tema) {
    // Matikan animasi tombol saat ganti tema.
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
        return MaterialApp.router(
          title: 'EventIn Admin',
          debugShowCheckedModeBanner: false,
          theme: _sesuaikan(AppTheme.light(fontFamily: 'DM Sans')),
          darkTheme: _sesuaikan(AppTheme.dark(fontFamily: 'DM Sans')),
          themeMode: kDarkModeAktif ? mode : ThemeMode.light,
          themeAnimationDuration: Duration.zero,
          builder: (context, child) {
            TemaController.sinkron(context);
            return child ?? const SizedBox.shrink();
          },
          routeInformationParser: _pengurai,
          routerDelegate: _pengelola,
        );
      },
    );
  }
}
