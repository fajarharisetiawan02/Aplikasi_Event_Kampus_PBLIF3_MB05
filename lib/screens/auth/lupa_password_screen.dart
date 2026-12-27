import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/auth_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_text.dart';
import '../../widgets/app_dialog.dart';
import 'auth_widgets.dart';
import 'login_screen.dart';

// Dua tahap: isi email, lalu kode dan password baru.
class LupaPasswordScreen extends StatefulWidget {
  final String emailAwal;

  const LupaPasswordScreen({super.key, this.emailAwal = ''});

  @override
  State<LupaPasswordScreen> createState() => _LupaPasswordScreenState();
}

class _LupaPasswordScreenState extends State<LupaPasswordScreen> {
  static const int _panjang = 6;
  static const int _jeda = 60;

  final _formEmail = GlobalKey<FormState>();
  final _formSandi = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.emailAwal);
  final _kode = TextEditingController();
  final _sandi = TextEditingController();
  final _ulangi = TextEditingController();
  final _fokusKode = FocusNode();

  Timer? _timer;
  int _sisa = 0;
  bool _tahapKode = false;
  bool _memuat = false;
  bool _lihatSandi = false;

  @override
  void initState() {
    super.initState();
    _fokusKode.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _email.dispose();
    _kode.dispose();
    _sandi.dispose();
    _ulangi.dispose();
    _fokusKode.dispose();
    super.dispose();
  }

  void _mulaiHitungMundur([int detik = _jeda]) {
    _timer?.cancel();
    _sisa = detik;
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

  void _pesan(String teks, {bool galat = false}) => tampilPesan(context, teks, galat: galat);

  Future<void> _kirimKode({bool ulang = false}) async {
    if (_memuat) return;
    if (!ulang && !_formEmail.currentState!.validate()) return;

    setState(() => _memuat = true);
    final email = _email.text.trim().toLowerCase();

    try {
      await AuthService.lupaPassword(email: email);
      if (!mounted) return;
      setState(() {
        _tahapKode = true;
        _mulaiHitungMundur();
      });
      _pesan('Jika email terdaftar, kode dikirim ke $email.');
    } on AuthException catch (e) {
      if (!mounted) return;
      if (e.kode == 429) {
        // Kode baru saja dikirim: lanjut ke tahap isi kode.
        setState(() {
          _tahapKode = true;
          if (_sisa == 0) _mulaiHitungMundur(15);
        });
      }
      _pesan(e.message, galat: e.kode != 429);
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  Future<void> _atur() async {
    if (_memuat) return;
    if (_kode.text.length != _panjang) {
      _pesan('Masukkan kode 6 angka dari email.', galat: true);
      return;
    }
    if (!_formSandi.currentState!.validate()) return;

    setState(() => _memuat = true);

    try {
      await AuthService.aturUlangPassword(
        email: _email.text.trim().toLowerCase(),
        kode: _kode.text,
        password: _sandi.text,
      );
      if (!mounted) return;
      _pesan('Password berhasil diganti. Silakan masuk.');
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

  // Kembali dari tahap kode ke tahap email (untuk salah ketik email).
  void _ubahEmail() {
    _timer?.cancel();
    setState(() {
      _tahapKode = false;
      _sisa = 0;
      _kode.clear();
    });
  }

  Widget _kotak(int i) {
    final teks = _kode.text;
    final aktif = _fokusKode.hasFocus && i == teks.length.clamp(0, _panjang - 1).toInt();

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
      child: Text(i < teks.length ? teks[i] : '', style: AppText.heading),
    );
  }

  Widget _tahapEmail() {
    return Form(
      key: _formEmail,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AuthMuncul(
            urutan: 1,
            child: TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _kirimKode(),
              decoration: authInput(label: 'Email', icon: Icons.email_outlined, isi: AppColors.background),
              validator: (value) {
                if (value == null || value.trim().isEmpty) return 'Email wajib diisi';
                if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value.trim())) {
                  return 'Format email tidak valid';
                }
                return null;
              },
            ),
          ),
          const SizedBox(height: 22),
          AuthMuncul(
            urutan: 2,
            child: AuthTombol(label: 'Kirim Kode', memuat: _memuat, onTap: _kirimKode),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _tahapIsiKode() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AuthMuncul(
          urutan: 1,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _fokusKode.requestFocus(),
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
                      focusNode: _fokusKode,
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
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Form(
          key: _formSandi,
          child: Column(
            children: [
              AuthMuncul(
                urutan: 2,
                child: TextFormField(
                  controller: _sandi,
                  obscureText: !_lihatSandi,
                  textInputAction: TextInputAction.next,
                  decoration: authInput(
                    label: 'Password baru',
                    icon: Icons.lock_outline,
                    isi: AppColors.background,
                    suffix: IconButton(
                      icon: Icon(
                        _lihatSandi ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                        size: 20,
                      ),
                      onPressed: () => setState(() => _lihatSandi = !_lihatSandi),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) return 'Password baru wajib diisi';
                    if (value.length < 6) return 'Password minimal 6 karakter';
                    return null;
                  },
                ),
              ),
              const SizedBox(height: 14),
              AuthMuncul(
                urutan: 3,
                child: TextFormField(
                  controller: _ulangi,
                  obscureText: !_lihatSandi,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _atur(),
                  decoration: authInput(
                    label: 'Ulangi password baru',
                    icon: Icons.lock_outline,
                    isi: AppColors.background,
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) return 'Ulangi password baru';
                    if (value != _sandi.text) return 'Password tidak sama';
                    return null;
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        AuthMuncul(
          urutan: 4,
          child: AuthTombol(label: 'Atur Ulang Password', memuat: _memuat, onTap: _atur),
        ),
        const SizedBox(height: 8),
        AuthMuncul(
          urutan: 5,
          child: Center(
            child: TextButton(
              onPressed: _sisa > 0 || _memuat ? null : () => _kirimKode(ulang: true),
              child: Text(
                _sisa > 0 ? 'Kirim ulang kode dalam $_sisa detik' : 'Kirim ulang kode',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ),
        Center(
          child: TextButton(
            onPressed: _memuat ? null : _ubahEmail,
            child: const Text('Ganti email', style: TextStyle(fontWeight: FontWeight.w600)),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: AppColors.gradasiLatar,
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
                    icon: Icon(Icons.arrow_back_rounded, color: AppColors.textDark),
                    tooltip: 'Kembali',
                  ),
                ),
                AuthMuncul(
                  urutan: 0,
                  child: AuthJudul(
                    judul: 'Lupa Password',
                    sub: _tahapKode
                        ? 'Masukkan kode verifikasi 6 angka yang dikirim ke ${_email.text.trim().toLowerCase()}, lalu buat password baru. Kode berlaku 15 menit.'
                        : 'Masukkan email yang terdaftar. Kode verifikasi akan dikirim ke email tersebut untuk membuat password baru.',
                  ),
                ),
                const SizedBox(height: 24),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.infoSoft),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.cahaya(AppColors.primaryBlue, 0.08),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: _tahapKode ? _tahapIsiKode() : _tahapEmail(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}