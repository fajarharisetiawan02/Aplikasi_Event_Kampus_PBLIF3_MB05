import 'package:flutter/material.dart';
import '../widgets/app_input.dart';
import 'app_palette.dart';

// Tema tunggal untuk aplikasi mobile dan admin web, dalam mode terang dan gelap.
class AppTheme {
  static ThemeData light({String? fontFamily}) =>
      _bangun(AppPalette.terang, Brightness.light, fontFamily);

  static ThemeData dark({String? fontFamily}) =>
      _bangun(AppPalette.gelap, Brightness.dark, fontFamily);

  static ThemeData _bangun(AppPalette p, Brightness kecerahan, String? fontFamily) {
    final gelap = kecerahan == Brightness.dark;
    final bentuk12 = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));

    final skema = gelap
        ? ColorScheme.fromSeed(
            seedColor: AppPalette.terang.primaryBlue,
            brightness: Brightness.dark,
          ).copyWith(
            primary: p.primaryBlue,
            secondary: p.accentYellow,
            error: p.danger,
            surface: p.surface,
            onSurface: p.textDark,
          )
        : ColorScheme.fromSeed(
            seedColor: AppPalette.terang.primaryBlue,
            primary: p.primaryBlue,
            secondary: p.accentYellow,
            error: p.danger,
          );

    // Bilah atas: biru di mode terang, permukaan gelap di mode gelap.
    final latarBilah = gelap ? p.surface : p.primaryBlue;
    final isiBilah = gelap ? p.textDark : Colors.white;

    return ThemeData(
      useMaterial3: true,
      brightness: kecerahan,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: p.background,
      colorScheme: skema,
      extensions: <ThemeExtension<dynamic>>[p],
      appBarTheme: AppBarTheme(
        backgroundColor: latarBilah,
        foregroundColor: isiBilah,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(fontFamily: fontFamily, fontSize: 18, fontWeight: FontWeight.w600, color: isiBilah),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: p.primaryBlue,
          foregroundColor: Colors.white,
          elevation: 0,
          textStyle: TextStyle(fontFamily: fontFamily, fontSize: 14, fontWeight: FontWeight.w600),
          shape: bentuk12,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.primaryBlue,
          side: BorderSide(color: p.primaryBlue),
          textStyle: TextStyle(fontFamily: fontFamily, fontSize: 14, fontWeight: FontWeight.w600),
          shape: bentuk12,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.primaryBlue,
          textStyle: TextStyle(fontFamily: fontFamily, fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: appInputTheme(p),
      dividerTheme: DividerThemeData(color: p.divider, thickness: 1, space: 1),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: p.textDark,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: bentuk12,
      ),
    );
  }
}
