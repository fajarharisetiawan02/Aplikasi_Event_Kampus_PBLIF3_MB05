import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'onboarding_screen.dart';
import '../organizer/organizer_main_screen.dart';
import '../panitia/panitia_scan_screen.dart';
import '../user/home_screen.dart';
import '../../services/auth_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/event_categories.dart';

// Splash: logo mengecil pelan lalu titik pemuat muncul.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  static const double _lebarLogo = 150;
  static const double _skalaAkhir = 0.75; // ukuran akhir sekitar 112

  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2000),
  );

  late final AnimationController _titik = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  // Logo mengecil perlahan (0.00-0.55).
  late final Animation<double> _skala = Tween<double>(begin: 1.0, end: _skalaAkhir).animate(
    CurvedAnimation(parent: _anim, curve: const Interval(0.0, 0.55, curve: Curves.easeInOutCubic)),
  );
  // Titik pemuat memudar masuk (0.40-0.75).
  late final Animation<double> _pemuat = CurvedAnimation(
    parent: _anim,
    curve: const Interval(0.40, 0.75, curve: Curves.easeOut),
  );

  @override
  void initState() {
    super.initState();
    muatKategori(); // daftar kategori dari server, siap sebelum beranda tampil
    // Mulai setelah jeda singkat, supaya logo awal terlihat sama dengan layar peluncuran.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future.delayed(const Duration(milliseconds: 250));
      if (mounted) _anim.forward();
    });
    _goToNextScreen();
  }

  Future<void> _goToNextScreen() async {
    // Sesi dipulihkan sambil animasi jalan.
    final sesi = AuthService.pulihkanSesi();
    await Future.delayed(const Duration(milliseconds: 3000));
    final user = await sesi;
    if (!mounted) return;

    // Akun admin hanya untuk web admin.
    if (user != null && user.isAdmin) {
      await AuthService.logout();
      if (!mounted) return;
    }
    final Widget tujuan = user == null || user.isAdmin
        ? const OnboardingScreen()
        : user.isPanitia
            ? const PanitiaScanScreen()
            : user.isEventOrganizer
                ? const OrganizerMainScreen()
                : HomeScreen(userName: user.nama);

    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, _, _) => tujuan,
        transitionsBuilder: (_, animation, _, child) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _anim.dispose();
    _titik.dispose();
    super.dispose();
  }

  Widget _satuTitik(int i, Color warna) {
    final p = (_titik.value - i * 0.15) % 1.0;
    final angkat = p < 0.5 ? math.sin(p * 2 * math.pi) : 0.0;
    return Transform.translate(
      offset: Offset(0, -8 * angkat),
      child: Container(
        width: 9,
        height: 9,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(color: warna, shape: BoxShape.circle),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final logo = AppColors.modeGelap ? 'assets/images/logo_mode_gelap.png' : 'assets/images/logo.png';

    return Scaffold(
      body: AnimatedBuilder(
        animation: Listenable.merge([_anim, _titik]),
        builder: (context, _) {
          return Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: AppColors.gradasiLatar.reversed.toList(),
              ),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Center(
                  child: Transform.scale(
                    scale: _skala.value,
                    child: Image.asset(logo, width: _lebarLogo),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: MediaQuery.of(context).size.height * 0.14,
                  child: Opacity(
                    opacity: _pemuat.value.clamp(0.0, 1.0),
                    child: SizedBox(
                      height: 24,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          _satuTitik(0, AppColors.primaryBlue),
                          _satuTitik(1, AppColors.lightBlue),
                          _satuTitik(2, AppColors.accentYellow),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}