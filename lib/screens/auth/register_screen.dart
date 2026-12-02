import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../utils/app_colors.dart';
import 'auth_widgets.dart';
import 'login_screen.dart';
import 'otp_screen.dart';

class RegisterScreen extends StatefulWidget {
  final String? eventTitle;

  const RegisterScreen({super.key, this.eventTitle});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  final _namaController = TextEditingController();
  final _nimController = TextEditingController();
  final _emailController = TextEditingController();
  final _noHpController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _agreeToTerms = false;

  @override
  void dispose() {
    _namaController.dispose();
    _nimController.dispose();
    _emailController.dispose();
    _noHpController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_agreeToTerms) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kamu harus menyetujui Syarat & Ketentuan terlebih dahulu'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      await AuthService.register(
        nama: _namaController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
        noHp: _noHpController.text.trim(),
        nim: _nimController.text.trim(),
      );

      if (!mounted) return;
      final email = _emailController.text.trim();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Akun dibuat. Kode verifikasi dikirim ke $email.'), backgroundColor: Colors.green),
      );

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => OtpScreen(email: email)),
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message), backgroundColor: Colors.red));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Terjadi kesalahan: $e'), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // Kekuatan password: 0 kosong, 1 lemah, 2 sedang, 3 kuat.
  int _kekuatan(String p) {
    if (p.isEmpty) return 0;
    final huruf = RegExp(r'[A-Za-z]').hasMatch(p);
    final angka = RegExp(r'[0-9]').hasMatch(p);
    final khusus = RegExp(r'[A-Z]|[^A-Za-z0-9]').hasMatch(p);
    if (p.length >= 10 && huruf && angka && khusus) return 3;
    if (p.length >= 8 && huruf && angka) return 2;
    return 1;
  }

  Widget _indikatorPassword() {
    final k = _kekuatan(_passwordController.text);
    if (k == 0) return const SizedBox.shrink();
    const warna = [Color(0xFFDC2626), Color(0xFFF59E0B), Color(0xFF16A34A)];
    const teks = ['Lemah', 'Sedang', 'Kuat'];

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          for (var i = 0; i < 3; i++)
            Expanded(
              child: Container(
                height: 4,
                margin: EdgeInsets.only(right: i < 2 ? 6 : 0),
                decoration: BoxDecoration(
                  color: i < k ? warna[k - 1] : const Color(0xFFE5E9F2),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          const SizedBox(width: 10),
          Text(
            teks[k - 1],
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: warna[k - 1]),
          ),
        ],
      ),
    );
  }

  Widget _judulBagian(String teks) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        teks,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textDark),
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
            colors: [Color(0xFFDDEAFF), Color(0xFFF5F8FF), Colors.white],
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
                  judul: widget.eventTitle != null ? 'Daftar untuk ${widget.eventTitle}' : 'Daftar Akun Baru',
                  sub: 'Setelah daftar, kamu bisa mengajukan diri sebagai penyelenggara event kapan saja.',
                ),
              ),
              const SizedBox(height: 24),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFDCEBFF)),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryBlue.withValues(alpha: 0.08),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AuthMuncul(
                        urutan: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _judulBagian('Data diri'),
                            _buildTextField(
                              controller: _namaController,
                              label: 'Nama Lengkap',
                              icon: Icons.person_outline,
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) return 'Nama wajib diisi';
                                if (value.trim().length < 3) return 'Nama minimal 3 karakter';
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),
                            _buildTextField(
                              controller: _nimController,
                              label: 'NIM / NIP (opsional)',
                              icon: Icons.badge_outlined,
                              keyboardType: TextInputType.number,
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) return null;
                                final nimRegex = RegExp(r'^[0-9]{6,15}$');
                                if (!nimRegex.hasMatch(value.trim())) return 'Hanya boleh angka (6-15 digit)';
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),
                            _buildTextField(
                              controller: _noHpController,
                              label: 'Nomor HP',
                              icon: Icons.phone_outlined,
                              keyboardType: TextInputType.phone,
                              hintText: '08xxxxxxxxxx',
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) return 'Nomor HP wajib diisi';
                                final phoneRegex = RegExp(r'^[0-9]{9,13}$');
                                if (!phoneRegex.hasMatch(value.trim())) return 'Nomor HP tidak valid';
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      AuthMuncul(
                        urutan: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _judulBagian('Akun'),
                            _buildTextField(
                              controller: _emailController,
                              label: 'Email',
                              icon: Icons.email_outlined,
                              keyboardType: TextInputType.emailAddress,
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) return 'Email wajib diisi';
                                final emailRegex = RegExp(r'^[\w\.-]+@([\w-]+\.)+[\w-]{2,4}$');
                                if (!emailRegex.hasMatch(value.trim())) return 'Format email tidak valid';
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),
                            _buildPasswordField(
                              controller: _passwordController,
                              label: 'Password',
                              obscure: _obscurePassword,
                              toggle: () => setState(() => _obscurePassword = !_obscurePassword),
                              onChanged: (_) => setState(() {}),
                              validator: (value) {
                                if (value == null || value.isEmpty) return 'Password wajib diisi';
                                if (value.length < 6) return 'Password minimal 6 karakter';
                                return null;
                              },
                            ),
                            _indikatorPassword(),
                            const SizedBox(height: 14),
                            _buildPasswordField(
                              controller: _confirmPasswordController,
                              label: 'Konfirmasi Password',
                              obscure: _obscureConfirmPassword,
                              toggle: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
                              validator: (value) {
                                if (value == null || value.isEmpty) return 'Konfirmasi password wajib diisi';
                                if (value != _passwordController.text) return 'Password tidak sama';
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      AuthMuncul(
                        urutan: 4,
                        child: Column(
                          children: [
                            InkWell(
                              borderRadius: BorderRadius.circular(8),
                              onTap: () => setState(() => _agreeToTerms = !_agreeToTerms),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Checkbox(
                                    value: _agreeToTerms,
                                    onChanged: (value) => setState(() => _agreeToTerms = value ?? false),
                                    activeColor: AppColors.primaryBlue,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                                  ),
                                  const Expanded(
                                    child: Text(
                                      'Saya menyetujui Syarat & Ketentuan serta Kebijakan Privasi',
                                      style: TextStyle(fontSize: 13, height: 1.35),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            AuthTombol(label: 'Daftar', memuat: _isLoading, onTap: _handleRegister),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      AuthMuncul(
                        urutan: 5,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text('Sudah punya akun?'),
                            TextButton(
                              onPressed: _isLoading
                                  ? null
                                  : () {
                                      Navigator.pushAndRemoveUntil(
                                        context,
                                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                                        (route) => false,
                                      );
                                    },
                              child: const Text('Masuk', style: TextStyle(fontWeight: FontWeight.w600)),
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
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? hintText,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: authInput(label: label, icon: icon, hint: hintText, isi: const Color(0xFFF5F8FF)),
      validator: validator,
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    required String label,
    required bool obscure,
    required VoidCallback toggle,
    ValueChanged<String>? onChanged,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      onChanged: onChanged,
      decoration: authInput(
        label: label,
        icon: Icons.lock_outline,
        isi: const Color(0xFFF5F8FF),
        suffix: IconButton(
          icon: Icon(obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
          onPressed: toggle,
        ),
      ),
      validator: validator,
    );
  }
}