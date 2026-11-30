import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'auth_transisi.dart';
import 'login_screen.dart';
import '../../utils/app_colors.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingItem {
  final IconData icon;
  final List<IconData> pendamping; // tiga ikon kecil di sekitar ikon utama
  final String title;
  final String description;
  final Color iconBgColor;
  final Color iconColor;

  _OnboardingItem({
    required this.icon,
    required this.pendamping,
    required this.title,
    required this.description,
    required this.iconBgColor,
    required this.iconColor,
  });
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const _teksIsi = Color(0xFF5B6478);

  final List<_OnboardingItem> _items = [
    _OnboardingItem(
      icon: Icons.search,
      pendamping: [Icons.calendar_month_rounded, Icons.location_on_rounded, Icons.star_rounded],
      title: 'Informasi Event Kampus',
      description: 'Dapatkan informasi lengkap berbagai event kampus mulai dari seminar, workshop, hingga kompetisi dalam satu aplikasi.',
      iconBgColor: AppColors.primaryBlue.withValues(alpha: 0.1),
      iconColor: AppColors.primaryBlue,
    ),
    _OnboardingItem(
      icon: Icons.confirmation_number_outlined,
      pendamping: [Icons.qr_code_2_rounded, Icons.check_circle_rounded, Icons.payments_rounded],
      title: 'Pendaftaran Event dengan Mudah',
      description: 'Daftar event langsung dari HP, lengkapi pembayaran jika diperlukan, lalu dapatkan e-tiket berupa QR code untuk check-in di lokasi.',
      iconBgColor: AppColors.accentYellow.withValues(alpha: 0.15),
      iconColor: AppColors.accentOrange,
    ),
    _OnboardingItem(
      icon: Icons.campaign_outlined,
      pendamping: [Icons.groups_rounded, Icons.bar_chart_rounded, Icons.task_alt_rounded],
      title: 'Jadi Penyelenggara Event',
      description: 'Punya event sendiri? Ajukan diri sebagai penyelenggara dan kelola pendaftaran, peserta, hingga laporan penjualan.',
      iconBgColor: AppColors.primaryBlue.withValues(alpha: 0.1),
      iconColor: AppColors.primaryBlue,
    ),
  ];

  void _goToLogin() {
    Navigator.pushReplacement(context, rutePudar(const LoginScreen()));
  }

  void _onNextPressed() {
    if (_currentPage < _items.length - 1) {
      _pageController.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
    } else {
      _goToLogin();
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLastPage = _currentPage == _items.length - 1;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Image.asset('assets/images/logo.png', width: 44, height: 44),
                  // Di halaman terakhir sudah ada tombol Mulai, jadi Lewati disembunyikan.
                  Visibility(
                    visible: !isLastPage,
                    maintainSize: true,
                    maintainAnimation: true,
                    maintainState: true,
                    child: TextButton(onPressed: _goToLogin, child: const Text('Lewati')),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _items.length,
                onPageChanged: (index) => setState(() => _currentPage = index),
                itemBuilder: (context, index) {
                  final item = _items[index];
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(32, 0, 32, 24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _IlustrasiOnboarding(item: item, jenis: index),
                        const SizedBox(height: 32),
                        Text(
                          item.title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.textDark),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          item.description,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 14.5, color: _teksIsi, height: 1.55),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _items.length,
                (index) => AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: _currentPage == index ? 22 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _currentPage == index ? AppColors.primaryBlue : AppColors.primaryBlue.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 28),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _onNextPressed,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isLastPage ? AppColors.accentOrange : AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(isLastPage ? 'Mulai' : 'Lanjut', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

// Ilustrasi onboarding dengan gerakan halus yang berulang pelan:
// ikon kecil melayang, lingkaran latar "bernapas", dan ikon utama punya gerakan
// sesuai artinya (mencari, tiket dikibaskan, siaran).
class _IlustrasiOnboarding extends StatefulWidget {
  final _OnboardingItem item;
  final int jenis; // 0 mencari, 1 tiket, 2 siaran

  const _IlustrasiOnboarding({required this.item, required this.jenis});

  @override
  State<_IlustrasiOnboarding> createState() => _IlustrasiOnboardingState();
}

class _IlustrasiOnboardingState extends State<_IlustrasiOnboarding> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4000),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Hormati pengaturan "kurangi gerakan" di HP.
    if (MediaQuery.of(context).disableAnimations) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  double _gelombang(double fase, {double kali = 1}) => math.sin(2 * math.pi * (_c.value * kali + fase));

  // Ikon kecil bulat putih yang melayang pelan di sekitar ikon utama.
  Widget _chip(IconData ikon, Color warna, double fase) {
    return Transform.translate(
      offset: Offset(0, 5 * _gelombang(fase)),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: warna.withValues(alpha: 0.18), blurRadius: 14, offset: const Offset(0, 5)),
          ],
        ),
        child: Icon(ikon, size: 22, color: warna),
      ),
    );
  }

  // Cincin tipis yang membesar lalu memudar, seperti suara yang menyebar.
  Widget _cincin(double fase) {
    final p = (_c.value * 2 + fase) % 1.0;
    final ukuran = 110 + 80 * p;
    return Container(
      width: ukuran,
      height: ukuran,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: widget.item.iconColor.withValues(alpha: (1 - p) * 0.35), width: 2),
      ),
    );
  }

  Widget _ikonUtama() {
    final t = _c.value;
    var geser = Offset.zero;
    var sudut = 0.0;
    var skala = 1.0;
    switch (widget.jenis) {
      case 0: // kaca pembesar berputar kecil seperti mencari
        geser = Offset(4 * math.cos(2 * math.pi * t), 4 * math.sin(2 * math.pi * t));
        break;
      case 1: // tiket miring bolak-balik
        sudut = 0.14 * math.sin(2 * math.pi * t);
        break;
      default: // pengeras suara berdenyut
        skala = 1 + 0.07 * math.sin(4 * math.pi * t);
    }
    return Transform.translate(
      offset: geser,
      child: Transform.rotate(
        angle: sudut,
        child: Transform.scale(
          scale: skala,
          child: Icon(widget.item.icon, size: 56, color: widget.item.iconColor),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;

    return TweenAnimationBuilder<double>(
      key: ValueKey(item.title),
      tween: Tween(begin: 0.85, end: 1.0),
      duration: const Duration(milliseconds: 550),
      curve: Curves.easeOutBack,
      builder: (context, nilai, child) => Opacity(
        opacity: nilai.clamp(0.0, 1.0).toDouble(),
        child: Transform.scale(scale: nilai, child: child),
      ),
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => SizedBox(
          width: 250,
          height: 230,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Transform.scale(
                scale: 1 + 0.03 * _gelombang(0),
                child: Container(
                  width: 190,
                  height: 190,
                  decoration: BoxDecoration(color: item.iconBgColor, shape: BoxShape.circle),
                ),
              ),
              if (widget.jenis == 2) ...[_cincin(0), _cincin(0.5)],
              Container(
                width: 104,
                height: 104,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: item.iconColor.withValues(alpha: 0.22),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: _ikonUtama(),
              ),
              Positioned(left: 10, top: 34, child: _chip(item.pendamping[0], AppColors.primaryBlue, 0)),
              Positioned(right: 6, top: 18, child: _chip(item.pendamping[1], AppColors.accentOrange, 0.33)),
              Positioned(right: 22, bottom: 20, child: _chip(item.pendamping[2], const Color(0xFF16A34A), 0.66)),
            ],
          ),
        ),
      ),
    );
  }
}