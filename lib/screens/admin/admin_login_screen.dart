import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../utils/app_colors.dart';
import '../../widgets/app_input.dart';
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

  // Kolom isian: biru sangat muda di mode terang, biru gelap keabu-abuan di mode gelap,
  // dengan sudut yang sama dengan tombol Masuk.
  Color get _isiKolom => AppColors.modeGelap
      ? const Color(0xFF17223A)
      : Color.alphaBlend(AppColors.primaryBlue.withValues(alpha: 0.07), AppColors.surface);

  OutlineInputBorder _garis(Color warna, [double tebal = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: warna, width: tebal),
      );

  InputDecoration _dekor(String hint, IconData ikon, {Widget? akhir}) {
    final gelap = AppColors.modeGelap;
    final garis = gelap ? const Color(0xFF2B3B5E) : AppColors.border;

    return appInput(hint: hint, icon: ikon, suffix: akhir, isi: _isiKolom).copyWith(
      hintStyle: TextStyle(fontSize: 14.5, color: gelap ? const Color(0xFF8FA0BF) : const Color(0xFF66758C)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      border: _garis(garis),
      enabledBorder: _garis(garis),
      focusedBorder: _garis(AppColors.primaryBlue, 1.6),
      errorBorder: _garis(AppColors.danger),
      focusedErrorBorder: _garis(AppColors.danger, 1.6),
    );
  }

  Widget _label(String t) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        t,
        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textDark),
      ),
    );
  }

  Widget _logo() {
    return Image.asset(
      AppColors.modeGelap ? 'assets/images/logo_mode_gelap.png' : 'assets/images/logo.png',
      height: 84,
      alignment: Alignment.centerLeft,
    );
  }

  // Satu blok di tengah panel kanan: logo, sambutan, form, dan tombol masuk.
  Widget _formulir() {
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _logo(),
          const SizedBox(height: 28),
          Text(
            'Masuk ke Panel Admin',
            style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, height: 1.15, color: AppColors.textDark),
          ),
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.accentYellow,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Masuk dengan akun admin untuk mengelola event, pengajuan penyelenggara, dan pengguna kampus.',
            style: TextStyle(fontSize: 14.5, height: 1.55, color: adminAbu),
          ),
          const SizedBox(height: 32),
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
          const SizedBox(height: 20),
          _label('Kata sandi'),
          TextFormField(
            controller: _sandi,
            obscureText: !_lihat,
            decoration: _dekor(
              'Kata sandi Anda',
              Icons.lock_outline_rounded,
              akhir: IconButton(
                tooltip: _lihat ? 'Sembunyikan kata sandi' : 'Tampilkan kata sandi',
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
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.dangerSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.error_outline_rounded, size: 18, color: AppColors.dangerDark),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _galat!,
                      style: TextStyle(fontSize: 12.5, color: AppColors.dangerDark),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 58,
            child: ElevatedButton(
              onPressed: _memproses ? null : _masuk,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppColors.primaryBlue.withValues(alpha: 0.6),
                disabledForegroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: _memproses
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                    )
                  : const Text('Masuk', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(Icons.info_outline_rounded, size: 15, color: adminAbu),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Lupa kata sandi? Hubungi tim pengembang EventIn.',
                  style: TextStyle(fontSize: 12.5, color: adminAbu),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------- tata letak ----------
  // Kedua panel memakai satu warna yang sama dengan latar gambar, supaya ilustrasi menyatu
  // tanpa garis batas: putih di mode terang, #0E1628 di mode gelap.
  Color get _latar => AppColors.modeGelap ? const Color(0xFF0E1628) : Colors.white;

  // Panel ilustrasi: versi terang di mode terang, versi gelap di mode gelap.
  // Kedua gambar punya posisi elemen yang sama.
  Widget _ilustrasi() {
    final gelap = AppColors.modeGelap;

    return Container(
      color: _latar,
      padding: const EdgeInsets.all(40),
      child: Center(
        child: Image.asset(
          gelap ? 'assets/images/admin_login_ilustrasi_gelap.png' : 'assets/images/admin_login_ilustrasi.png',
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
        ),
      ),
    );
  }

  Widget _panelForm() {
    return Container(
      color: _latar,
      padding: const EdgeInsets.fromLTRB(32, 24, 32, 20),
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: SizedBox(width: double.infinity, child: _formulir()),
                ),
              ),
            ),
          ),
          Text('© 2026 EventIn', textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: adminAbu)),
          const SizedBox(height: 6),
          Text('Panel Admin  ·  Versi 1.0', textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, color: adminAbu)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _latar,
      body: LayoutBuilder(
        builder: (context, c) {
          // Layar lebar: ilustrasi di kiri, form di kanan. Layar sempit: form saja.
          if (c.maxWidth < 900) return _panelForm();

          return Row(
            children: [
              Expanded(child: _ilustrasi()),
              Expanded(child: _panelForm()),
            ],
          );
        },
      ),
    );
  }
}
