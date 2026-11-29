import 'package:flutter/material.dart';
import '../organizer/organizer_main_screen.dart';

import '../../services/auth_service.dart';
import 'auth_widgets.dart';
import 'register_screen.dart';
import '../panitia/panitia_scan_screen.dart';
import '../user/home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();

  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final user = await AuthService.login(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 500),
          pageBuilder: (_, _, _) => user.isPanitia
              ? const PanitiaScanScreen()
              : (user.isEventOrganizer && !user.isAdmin)
                  ? const OrganizerMainScreen()
                  : HomeScreen(userName: user.nama),
          transitionsBuilder: (_, animation, _, child) {
            final curved = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOut,
            );
            return FadeTransition(
              opacity: curved,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.04),
                  end: Offset.zero,
                ).animate(curved),
                child: child,
              ),
            );
          },
        ),
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bawah = MediaQuery.of(context).padding.bottom;
    final atas = MediaQuery.of(context).padding.top;
    // Pakai tinggi layar penuh (bukan area yang tersisa) supaya ilustrasi
    // tidak mengecil saat keyboard muncul; yang bergerak hanya isi form.
    final tinggiLayar = MediaQuery.of(context).size.height;
    final tinggiPenuh = (tinggiLayar - 430).clamp(240.0, 420.0).toDouble();
    // Tinggi ilustrasi mengikuti tinggi keyboard secara langsung: makin tinggi keyboard
    // naik, makin pendek ilustrasinya (dipotong, bukan diperkecil utuh). Keduanya bergerak
    // serempak sehingga transisinya lembut dan form serta tombol Masuk langsung terlihat.
    final tinggiKeyboard = MediaQuery.of(context).viewInsets.bottom;
    final kemajuan = (tinggiKeyboard / 260).clamp(0.0, 1.0).toDouble();
    final tinggiGambar = tinggiPenuh + (150.0 - tinggiPenuh) * kemajuan;
    // Gradasi putih lebih pendek saat ilustrasi penuh (gambarnya sudah memudar sendiri),
    // dan kembali lebih panjang saat menjadi banner supaya jaraknya tetap seimbang.
    final tinggiGradasi = 70.0 + 40.0 * kemajuan;
    const isiKolom = Color(0xFFF5F8FF);

    return Scaffold(
      backgroundColor: Colors.white,
      body: CustomScrollView(
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Column(
              children: [
                AuthMuncul(
                  urutan: 0,
                  child: AnimatedContainer(
                    // Penghalus singkat untuk HP yang melaporkan tinggi keyboard melompat.
                    duration: const Duration(milliseconds: 100),
                    curve: Curves.linear,
                    height: tinggiGambar + atas,
                    width: double.infinity,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(
                          'assets/images/login_ilustrasi.png',
                          fit: BoxFit.cover,
                          alignment: const Alignment(1, -0.2),
                        ),
                        // Gradasi tipis ke putih murni supaya gambar menyatu dengan panel form.
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          height: tinggiGradasi,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Colors.white.withValues(alpha: 0), Colors.white],
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 24,
                          top: atas + 12,
                          child: Image.asset('assets/images/logo.png', width: 64, height: 64),
                        ),
                      ],
                    ),
                  ),
                ),
                // Panel memanjang sampai dasar layar supaya tidak ada tepi bawah yang menggantung.
                Expanded(
                  // Panel ditarik naik menimpa bagian putih di dasar gambar, sehingga jarak
                  // ke ilustrasi rapat saat penuh dan tidak berubah saat jadi banner.
                  child: Transform.translate(
                    offset: Offset(0, -36 * (1 - kemajuan)),
                    child: Container(
                        width: double.infinity,
                        padding: EdgeInsets.fromLTRB(24, 8, 24, 12 + bawah),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                        ),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const AuthMuncul(
                                urutan: 1,
                                child: AuthJudul(
                                  judul: 'Masuk',
                                  sub: 'Masuk untuk mulai mendaftar event kampus favoritmu',
                                ),
                              ),
                              const SizedBox(height: 22),
                              AuthMuncul(
                                urutan: 2,
                                child: TextFormField(
                                  controller: _emailController,
                                  focusNode: _emailFocus,
                                  textInputAction: TextInputAction.next,
                                  onFieldSubmitted: (_) => _passwordFocus.requestFocus(),
                                  keyboardType: TextInputType.emailAddress,
                                  decoration: authInput(label: 'Email', icon: Icons.email_outlined, isi: isiKolom),
                                  validator: (value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return 'Email wajib diisi';
                                    }
                                    final emailRegex = RegExp(
                                      r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
                                    );
                                    if (!emailRegex.hasMatch(value.trim())) {
                                      return 'Format email tidak valid';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              const SizedBox(height: 14),
                              AuthMuncul(
                                urutan: 3,
                                child: TextFormField(
                                  controller: _passwordController,
                                  focusNode: _passwordFocus,
                                  textInputAction: TextInputAction.done,
                                  onFieldSubmitted: (_) => _handleLogin(),
                                  obscureText: _obscurePassword,
                                  decoration: authInput(
                                    label: 'Password',
                                    icon: Icons.lock_outline,
                                    isi: isiKolom,
                                    suffix: IconButton(
                                      icon: Icon(
                                        _obscurePassword
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined,
                                        size: 20,
                                      ),
                                      onPressed: () =>
                                          setState(() => _obscurePassword = !_obscurePassword),
                                    ),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Password wajib diisi';
                                    }
                                    if (value.length < 6) return 'Password minimal 6 karakter';
                                    return null;
                                  },
                                ),
                              ),
                              const SizedBox(height: 22),
                              AuthMuncul(
                                urutan: 4,
                                child: AuthTombol(label: 'Masuk', memuat: _isLoading, onTap: _handleLogin),
                              ),
                              const SizedBox(height: 12),
                              AuthMuncul(
                                urutan: 5,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Text('Belum punya akun?'),
                                    TextButton(
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(builder: (_) => const RegisterScreen()),
                                        );
                                      },
                                      child: const Text(
                                        'Daftar di sini',
                                        style: TextStyle(fontWeight: FontWeight.w600),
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
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}