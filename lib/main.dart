import 'package:flutter/material.dart';
import 'screens/auth/splash_screen.dart';
import 'utils/app_theme.dart';
import 'utils/tema_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await TemaController.muat();
  runApp(const EventApp());
}

class EventApp extends StatelessWidget {
  const EventApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: TemaController.mode,
      builder: (context, mode, _) {
        return MaterialApp(
          title: 'EventIn',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: kDarkModeAktif ? mode : ThemeMode.light,
          // Ganti tema langsung, tanpa animasi, supaya warna AppColors ikut berganti serempak.
          themeAnimationDuration: Duration.zero,
          builder: (context, child) {
            TemaController.sinkron(context);
            return child ?? const SizedBox.shrink();
          },
          home: const SplashScreen(),
        );
      },
    );
  }
}
