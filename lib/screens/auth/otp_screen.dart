import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/auth_service.dart';
import '../../utils/app_colors.dart';
import 'auth_widgets.dart';
import 'login_screen.dart';
import '../../utils/app_text.dart';

// Layar memasukkan kode OTP 6 angka yang dikirim ke email saat daftar.
class OtpScreen extends StatefulWidget {
  final String email;

  // true bila dibuka dari login (akun belum diverifikasi): kode baru dikirim otomatis.
  final bool kirimOtomatis;

  const OtpScreen({super.key, required this.email, this.kirimOtomatis = false});

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  static const int _panjang = 6;
  static const int _jeda = 60; // detik sebelum boleh kirim ulang

  final _kode = TextEditingController();
  final _fokus = FocusNode();
  Timer? _timer;
  int _sisa = _jeda;
  bool _memuat = false;

  @override
  void initState() {
    super.initState();
    _fokus.addListener(() {
      if (mounted) setState(() {});
    });
    _mulaiHitungMundur();
    if (widget.kirimOtomatis) _kirimUlang(otomatis: true);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _kode.dispose();
    _fokus.dispose();
    super.dispose();
  }

  void _mulaiHitungMundur() {
    _timer?.cancel();
    _sisa = _jeda;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_sisa <= 1) {
        t.cancel();
        setState(() => _sisa = 0);
      } else {
        setState(() => _sisa--);
      }
    });
  }

  void _pesan(String teks, {bool galat = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(teks), backgroundColor: galat ? AppColors.danger : AppColors.success),
    );
  }

  Future<void> _verifikasi() async {
    if (_kode.text.length != _panjang || _memuat) return;

    setState(() => _memuat = true);

    try {
      await AuthService.verifyOtp(email: widget.email, kode: _kode.text);

      if (!mounted) return;
      _pesan('Email berhasil diverifikasi. Silakan masuk.');
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      _kode.clear();
      _pesan(e.message, galat: true);
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  Future<void> _kirimUlang({bool otomatis = false}) async {
    try {
      await AuthService.resendOtp(email: widget.email);

      if (!mounted) return;
      setState(_mulaiHitungMundur);
      if (!otomatis) _pesan('Kode baru dikirim ke ${widget.email}.');
    } on AuthException catch (e) {
      if (!mounted || otomatis) return;
      _pesan(e.message, galat: true);
    }
  }

  Widget _kotak(int i) {
    final teks = _kode.text;
    final aktif = _fokus.hasFocus && i == teks.length.clamp(0, _panjang - 1).toInt();

    return Container(
      width: 44,
      height: 54,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: aktif ? AppColors.primaryBlue : AppColors.border,
          width: aktif ? 1.6 : 1,
        ),
      ),
      child: Text(
        i < teks.length ? teks[i] : '',
        style: AppText.heading,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.infoSoft, AppColors.background, Colors.white],
            stops: [0.0, 0.45, 1.0],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Transform.translate(
                  offset: const Offset(-12, 0),
                  child: IconButton(
                    onPressed: () => Navigator.maybePop(context),
                    icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textDark),
                    tooltip: 'Kembali',
                  ),
                ),
                AuthMuncul(
                  urutan: 0,
                  child: AuthJudul(
                    judul: 'Verifikasi Email',
                    sub: 'Kami mengirim kode 6 angka ke ${widget.email}. Kode berlaku 10 menit.',
                  ),
                ),
                const SizedBox(height: 24),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.infoSoft),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryBlue.withValues(alpha: 0.08),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AuthMuncul(
                        urutan: 1,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _fokus.requestFocus(),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [for (var i = 0; i < _panjang; i++) _kotak(i)],
                              ),
                              // Kolom ketik tak terlihat di atas kotak-kotak supaya keyboard angka muncul.
                              Positioned.fill(
                                child: Opacity(
                                  opacity: 0,
                                  child: TextField(
                                    controller: _kode,
                                    focusNode: _fokus,
                                    autofocus: true,
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                      LengthLimitingTextInputFormatter(_panjang),
                                    ],
                                    showCursor: false,
                                    enableInteractiveSelection: false,
                                    decoration: const InputDecoration(
                                      filled: false,
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      counterText: '',
                                    ),
                                    onChanged: (_) {
                                      setState(() {});
                                      if (_kode.text.length == _panjang) _verifikasi();
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      AuthMuncul(
                        urutan: 2,
                        child: AuthTombol(label: 'Verifikasi', memuat: _memuat, onTap: _verifikasi),
                      ),
                      const SizedBox(height: 8),
                      AuthMuncul(
                        urutan: 3,
                        child: Center(
                          child: TextButton(
                            onPressed: _sisa > 0 || _memuat ? null : () => _kirimUlang(),
                            child: Text(
                              _sisa > 0 ? 'Kirim ulang kode dalam $_sisa detik' : 'Kirim ulang kode',
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
