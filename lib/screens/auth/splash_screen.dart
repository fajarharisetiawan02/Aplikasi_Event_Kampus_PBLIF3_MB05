import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'onboarding_screen.dart';
import '../../utils/app_colors.dart';
import '../../utils/event_categories.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  // Animasi masuk: logo muncul, lalu tagline, lalu pemuat titik.
  late final AnimationController _masuk = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  // Titik pemuat melompat bergantian, berulang selama splash.
  late final AnimationController _titik = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  )..repeat();

  late final Animation<double> _logoSkala = Tween<double>(begin: 0.6, end: 1.0).animate(
    CurvedAnimation(parent: _masuk, curve: const Interval(0.0, 0.5, curve: Curves.easeOutCubic)),
  );
  // Logo langsung terlihat sejak awal (tanpa fade) supaya menyambung mulus dengan
  // layar peluncuran bawaan Android yang sudah menampilkan logo yang sama.
  late final Animation<double> _logoMuncul = const AlwaysStoppedAnimation<double>(1.0);
  late final Animation<double> _tagline = CurvedAnimation(
    parent: _masuk,
    curve: const Interval(0.4, 0.75, curve: Curves.easeOut),
  );
  late final Animation<double> _pemuat = CurvedAnimation(
    parent: _masuk,
    curve: const Interval(0.65, 1.0, curve: Curves.easeOut),
  );

  @override
  void initState() {
    super.initState();
    muatKategori(); // daftar kategori dari server, siap sebelum beranda tampil
    // Mulai setelah frame pertama tergambar + jeda singkat, supaya logo terlihat
    // sama dengan layar bawaan dulu, lalu membesar dengan mulus (bukan loncat).
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future.delayed(const Duration(milliseconds: 250));
      if (mounted) _masuk.forward();
    });
    _goToNextScreen();
  }

  Future<void> _goToNextScreen() async {
    await Future.delayed(const Duration(milliseconds: 3300));
    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, _, _) => const OnboardingScreen(),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _masuk.dispose();
    _titik.dispose();
    super.dispose();
  }

  Widget _satuTitik(int i, Color warna) {
    // Setiap titik terlambat sedikit dari titik sebelumnya.
    final p = (_titik.value - i * 0.15) % 1.0;
    final angkat = p < 0.5 ? math.sin(p * 2 * math.pi) : 0.0;
    return Transform.translate(
      offset: Offset(0, -9 * angkat),
      child: Container(
        width: 10,
        height: 10,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(color: warna, shape: BoxShape.circle),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: AppColors.gradasiLatar.reversed.toList(),
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Penyeimbang setinggi isi di bawah logo (tagline + pemuat), supaya logo
              // tepat di tengah layar, sama dengan posisinya di layar peluncuran bawaan.
              const SizedBox(height: 104),
              FadeTransition(
                opacity: _logoMuncul,
                child: ScaleTransition(
                  scale: _logoSkala,
                  child: Image.asset(
                    AppColors.modeGelap ? 'assets/images/logo_mode_gelap.png' : 'assets/images/logo.png',
                    width: 150,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              FadeTransition(
                opacity: _tagline,
                child: SlideTransition(
                  position: Tween<Offset>(begin: const Offset(0, 0.4), end: Offset.zero).animate(_tagline),
                  child: Text(
                    'Temukan & Kelola Event Kampusmu',
                    style: TextStyle(fontSize: 14, color: AppColors.textMuted, letterSpacing: 0.2),
                  ),
                ),
              ),
              const SizedBox(height: 44),
              FadeTransition(
                opacity: _pemuat,
                child: AnimatedBuilder(
                  animation: _titik,
                  builder: (context, _) => SizedBox(
                    height: 26,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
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
        ),
      ),
    );
  }
}