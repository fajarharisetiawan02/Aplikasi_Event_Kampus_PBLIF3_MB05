import 'package:flutter/material.dart';

import '../organizer/organizer_main_screen.dart';

import '../../services/auth_service.dart';
import '../../utils/app_colors.dart';
import 'auth_widgets.dart';
import 'otp_screen.dart';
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

      // Akun admin hanya untuk web admin: keluarkan lagi dan beri tahu.
      if (user.isAdmin) {
        await AuthService.logout();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Akun admin hanya bisa masuk lewat web admin.'),
            backgroundColor: AppColors.danger,
          ),
        );
        return;
      }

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
      // Akun belum diverifikasi: arahkan ke layar OTP dan kirim kode baru.
      if (e.perluVerifikasi) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => OtpScreen(
              email: _emailController.text.trim(),
              kirimOtomatis: true,
            ),
          ),
        );
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppColors.danger),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Ukuran logo mengikuti tinggi keyboard secara langsung: makin tinggi keyboard naik,
    // makin kecil logonya, dan kembali membesar serempak saat keyboard turun.
    final kemajuan = (MediaQuery.of(context).viewInsets.bottom / 260)
        .clamp(0.0, 1.0)
        .toDouble();
    final isiKolom = AppColors.background;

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
        child: Stack(
          children: [
            SafeArea(
              child: LayoutBuilder(
                builder: (context, batas) => SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: batas.maxHeight - 40,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Penghalus singkat untuk HP yang melaporkan tinggi keyboard melompat.
                        TweenAnimationBuilder<double>(
                          tween: Tween<double>(end: kemajuan),
                          duration: const Duration(milliseconds: 90),
                          curve: Curves.linear,
                          builder: (context, t, _) => Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AuthMuncul(
                                urutan: 0,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    // Ikon dan tulisan dipisah supaya ada jarak di antaranya.
                                    Image.asset(
                                      'assets/images/logo_ikon.png',
                                      height: 108 - 54 * t,
                                    ),
                                    SizedBox(height: 10 - 6 * t),
                                    Image.asset(
                                      AppColors.modeGelap
                                          ? 'assets/images/logo_teks_putih.png'
                                          : 'assets/images/logo_teks.png',
                                      width: 150 - 40 * t,
                                    ),
                                    // Tagline menyusut dan memudar saat keyboard muncul.
                                    ClipRect(
                                      child: Align(
                                        alignment: Alignment.topCenter,
                                        heightFactor: 1 - t,
                                        child: Opacity(
                                          opacity: 1 - t,
                                          child: Padding(
                                            padding: const EdgeInsets.only(
                                              top: 10,
                                            ),
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 14,
                                                    vertical: 6,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: AppColors.primaryBlue
                                                    .withValues(alpha: 0.09),
                                                borderRadius:
                                                    BorderRadius.circular(20),
                                              ),
                                              child: Text(
                                                'Temukan & Kelola Event Kampusmu',
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w500,
                                                  color: AppColors.primaryBlue,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(height: 24 - 12 * t),
                            ],
                          ),
                        ),
                        // Kartu putih berisi form, isi form sama seperti sebelumnya.
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.infoSoft),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.cahaya(
                                  AppColors.primaryBlue,
                                  0.08,
                                ),
                                blurRadius: 18,
                                offset: const Offset(0, 6),
                              ),
                            ],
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
                                    onFieldSubmitted: (_) =>
                                        _passwordFocus.requestFocus(),
                                    keyboardType: TextInputType.emailAddress,
                                    decoration: authInput(
                                      label: 'Email',
                                      icon: Icons.email_outlined,
                                      isi: isiKolom,
                                    ),
                                    validator: (value) {
                                      if (value == null ||
                                          value.trim().isEmpty) {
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
                                        onPressed: () => setState(
                                          () => _obscurePassword =
                                              !_obscurePassword,
                                        ),
                                      ),
                                    ),
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return 'Password wajib diisi';
                                      }
                                      if (value.length < 6) {
                                        return 'Password minimal 6 karakter';
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                                const SizedBox(height: 22),
                                AuthMuncul(
                                  urutan: 4,
                                  child: AuthTombol(
                                    label: 'Masuk',
                                    memuat: _isLoading,
                                    onTap: _handleLogin,
                                  ),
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
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  const RegisterScreen(),
                                            ),
                                          );
                                        },
                                        child: const Text(
                                          'Daftar di sini',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w600,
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
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}