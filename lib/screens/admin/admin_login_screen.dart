import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../utils/app_colors.dart';
import 'admin_shell.dart';
import 'admin_widgets.dart';

// Login admin lewat API. Peran admin diperiksa dari data akun di server.
class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({super.key});

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _sandi = TextEditingController();

  bool _lihat = false;
  bool _memproses = false;
  String? _galat;

  @override
  void dispose() {
    _email.dispose();
    _sandi.dispose();
    super.dispose();
  }

  Future<void> _masuk() async {
    if (_memproses || !_formKey.currentState!.validate()) return;
    setState(() {
      _memproses = true;
      _galat = null;
    });

    try {
      final user = await AuthService.login(
        email: _email.text.trim().toLowerCase(),
        password: _sandi.text,
      );
      if (!mounted) return;

      if (!user.isAdmin) {
        await AuthService.logout();
        if (!mounted) return;
        setState(() => _galat = 'Akun ini bukan admin. Gunakan aplikasi EventIn di ponsel.');
        return;
      }

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const AdminShell()),
      );
    } catch (e) {
      if (mounted) setState(() => _galat = '$e');
    } finally {
      if (mounted) setState(() => _memproses = false);
    }
  }

  InputDecoration _dekor(String hint, IconData ikon, {Widget? akhir}) {
    OutlineInputBorder garis(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c, width: w),
        );
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(fontSize: 14, color: Color(0xFF94A3B8)),
      prefixIcon: Icon(ikon, size: 20, color: adminAbu),
      suffixIcon: akhir,
      filled: true,
      fillColor: const Color(0xFFF8FAFF),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      border: garis(const Color(0xFFD1D9E6)),
      enabledBorder: garis(const Color(0xFFD1D9E6)),
      focusedBorder: garis(AppColors.primaryBlue, 1.5),
    );
  }

  Widget _label(String t) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        t,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textDark),
      ),
    );
  }

  // Bagian form: judul, dua kolom isian, tombol, dan catatan.
  Widget _formulir() {
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Masuk sebagai Admin',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: AppColors.textDark),
          ),
          const SizedBox(height: 8),
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.accentYellow,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Kelola event, pengajuan, dan pengguna kampus.',
            style: TextStyle(fontSize: 14, height: 1.4, color: adminAbu),
          ),
          const SizedBox(height: 28),
          _label('Email'),
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: _dekor('Email admin', Icons.mail_outline_rounded),
            onChanged: (_) {
              if (_galat != null) setState(() => _galat = null);
            },
            validator: (v) {
              final t = (v ?? '').trim();
              if (t.isEmpty) return 'Email wajib diisi';
              if (!t.contains('@') || !t.contains('.')) return 'Format email tidak valid';
              return null;
            },
          ),
          const SizedBox(height: 16),
          _label('Kata sandi'),
          TextFormField(
            controller: _sandi,
            obscureText: !_lihat,
            decoration: _dekor(
              'Kata sandi Anda',
              Icons.lock_outline_rounded,
              akhir: IconButton(
                icon: Icon(
                  _lihat ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                  size: 20,
                  color: adminAbu,
                ),
                onPressed: () => setState(() => _lihat = !_lihat),
              ),
            ),
            onFieldSubmitted: (_) => _masuk(),
            validator: (v) => (v ?? '').isEmpty ? 'Kata sandi wajib diisi' : null,
          ),
          if (_galat != null) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFDECEC),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.error_outline_rounded, size: 18, color: Color(0xFF991B1B)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _galat!,
                      style: const TextStyle(fontSize: 12, color: Color(0xFF991B1B)),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: _memproses ? null : _masuk,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppColors.primaryBlue.withValues(alpha: 0.6),
                disabledForegroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: _memproses
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                    )
                  : const Text('Masuk', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            ),
          ),
          const SizedBox(height: 16),
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.only(top: 1),
                child: Icon(Icons.info_outline_rounded, size: 14, color: adminAbu),
              ),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Lupa kata sandi? Hubungi tim pengembang EventIn.',
                  style: TextStyle(fontSize: 12, color: adminAbu),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Lebar isi bilah atas/bawah disamakan dengan kartu agar sejajar.
    final lebarIsi = MediaQuery.of(context).size.width >= 860 ? 1080.0 : 440.0;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          // Bilah atas: logo di kiri, penanda khusus admin di kanan.
          Container(
            height: 80,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: adminGaris)),
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: lebarIsi),
                child: Row(
                  children: [
                    Image.asset('assets/images/logo.png', height: 56),
                    const Spacer(),
                    const AdminBadge.biru('Khusus admin'),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, c) {
                final lebar = c.maxWidth >= 860;
                final tinggiKartu = (c.maxHeight - 48).clamp(540.0, 620.0).toDouble();

                final kartu = Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryBlue.withValues(alpha: 0.10),
                        blurRadius: 40,
                        offset: const Offset(0, 16),
                      ),
                    ],
                  ),
                  child: lebar
                      ? SizedBox(
                          height: tinggiKartu,
                          child: Row(
                            children: [
                              Expanded(
                                flex: 1,
                                child: Center(
                                  child: SingleChildScrollView(
                                    padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 32),
                                    child: _formulir(),
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 1,
                                child: SizedBox.expand(
                                  child: Image.asset(
                                    'assets/images/admin_login.jpg',
                                    fit: BoxFit.cover,
                                    alignment: const Alignment(0.6, 0),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      : Padding(
                          padding: const EdgeInsets.all(28),
                          child: _formulir(),
                        ),
                );

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: c.maxHeight - 48),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: lebar ? 1080 : 440),
                        child: kartu,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          // Bilah bawah: sepadan dengan bilah atas.
          Container(
            height: 64,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: adminGaris)),
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: lebarIsi),
                child: const Row(
                  children: [
                    Expanded(
                      child: Text(
                        '© 2026 EventIn',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: adminAbu),
                      ),
                    ),
                    SizedBox(width: 16),
                    Text('Panel Admin  ·  Versi 1.0', style: TextStyle(fontSize: 12, color: adminAbu)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}