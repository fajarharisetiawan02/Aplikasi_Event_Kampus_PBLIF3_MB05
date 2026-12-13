import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../utils/app_colors.dart';
import '../../widgets/app_input.dart';
import 'admin_widgets.dart';

// Dialog akun admin: ubah profil dan ganti kata sandi. Keduanya memakai endpoint yang sama
// dengan aplikasi mahasiswa (PUT /profile dan PUT /password).

// Mengembalikan true kalau profil berhasil disimpan.
Future<bool?> tampilProfilAdmin(BuildContext context) {
  return tampilDialogAdmin<bool>(context, builder: (_) => const _DialogProfilAdmin());
}

// Mengembalikan true kalau kata sandi berhasil diganti.
Future<bool?> tampilGantiSandiAdmin(BuildContext context) {
  return tampilDialogAdmin<bool>(context, builder: (_) => const _DialogSandiAdmin());
}

Widget _kotakGalat(String teks) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(10),
    margin: const EdgeInsets.only(bottom: 12),
    decoration: BoxDecoration(
      color: AppColors.dangerSoft,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: adminGarisMerah),
    ),
    child: Text(teks, style: TextStyle(fontSize: 12.5, color: AppColors.dangerDark)),
  );
}

Widget _label(String teks) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 6, left: 2),
    child: Text(teks, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.textDark)),
  );
}

// ---------- profil ----------

class _DialogProfilAdmin extends StatefulWidget {
  const _DialogProfilAdmin();

  @override
  State<_DialogProfilAdmin> createState() => _DialogProfilAdminState();
}

class _DialogProfilAdminState extends State<_DialogProfilAdmin> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _nama;
  late final TextEditingController _noHp;
  bool _menyimpan = false;
  String? _galat;

  @override
  void initState() {
    super.initState();
    final user = AuthService.currentUser;
    _nama = TextEditingController(text: user?.nama ?? '');
    _noHp = TextEditingController(text: user?.noHp ?? '');
  }

  @override
  void dispose() {
    _nama.dispose();
    _noHp.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (_menyimpan || !_form.currentState!.validate()) return;

    setState(() {
      _menyimpan = true;
      _galat = null;
    });

    try {
      await AuthService.updateProfile(
        nama: _nama.text.trim(),
        nim: (AuthService.currentUser?.nim ?? '').trim(),
        noHp: _noHp.text.trim(),
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _galat = e.message;
        _menyimpan = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = AuthService.currentUser?.email ?? '';

    return AlertDialog(
      title: const Text('Profil admin'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_galat != null) _kotakGalat(_galat!),
                _label('Nama lengkap'),
                TextFormField(
                  controller: _nama,
                  textCapitalization: TextCapitalization.words,
                  decoration: appInput(hint: 'Nama admin', icon: Icons.person_outline_rounded),
                  validator: (v) {
                    final n = (v ?? '').trim();
                    if (n.isEmpty) return 'Nama wajib diisi';
                    if (n.length < 3) return 'Nama minimal 3 karakter';
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                _label('Email'),
                TextFormField(
                  initialValue: email,
                  enabled: false,
                  decoration: appInput(icon: Icons.mail_outline_rounded),
                ),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Text('Email dipakai untuk masuk dan tidak bisa diubah.',
                      style: TextStyle(fontSize: 11.5, color: adminAbu)),
                ),
                const SizedBox(height: 14),
                _label('Nomor HP'),
                TextFormField(
                  controller: _noHp,
                  keyboardType: TextInputType.phone,
                  decoration: appInput(hint: 'Contoh: 081234567890', icon: Icons.phone_outlined),
                  validator: (v) {
                    final n = (v ?? '').trim();
                    if (n.isEmpty) return 'Nomor HP wajib diisi';
                    if (!RegExp(r'^[0-9]{9,13}$').hasMatch(n)) return 'Nomor HP harus 9-13 angka';
                    return null;
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _menyimpan ? null : () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _menyimpan ? null : _simpan,
          child: Text(_menyimpan ? 'Menyimpan...' : 'Simpan'),
        ),
      ],
    );
  }
}

// ---------- kata sandi ----------

class _DialogSandiAdmin extends StatefulWidget {
  const _DialogSandiAdmin();

  @override
  State<_DialogSandiAdmin> createState() => _DialogSandiAdminState();
}

class _DialogSandiAdminState extends State<_DialogSandiAdmin> {
  final _form = GlobalKey<FormState>();
  final _lama = TextEditingController();
  final _baru = TextEditingController();
  final _ulang = TextEditingController();
  bool _lihatLama = false;
  bool _lihatBaru = false;
  bool _lihatUlang = false;
  bool _menyimpan = false;
  String? _galat;

  @override
  void dispose() {
    _lama.dispose();
    _baru.dispose();
    _ulang.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (_menyimpan || !_form.currentState!.validate()) return;

    setState(() {
      _menyimpan = true;
      _galat = null;
    });

    try {
      await AuthService.changePassword(currentPassword: _lama.text, newPassword: _baru.text);
      if (!mounted) return;
      Navigator.pop(context, true);
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _galat = e.message;
        _menyimpan = false;
      });
    }
  }

  InputDecoration _dekor(String hint, bool lihat, VoidCallback ubah) {
    return appInput(
      hint: hint,
      icon: Icons.lock_outline,
      suffix: IconButton(
        tooltip: lihat ? 'Sembunyikan' : 'Tampilkan',
        icon: Icon(lihat ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 20),
        onPressed: ubah,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ganti kata sandi'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_galat != null) _kotakGalat(_galat!),
                _label('Kata sandi lama'),
                TextFormField(
                  controller: _lama,
                  obscureText: !_lihatLama,
                  decoration: _dekor('Masukkan kata sandi lama', _lihatLama, () => setState(() => _lihatLama = !_lihatLama)),
                  validator: (v) => (v ?? '').isEmpty ? 'Kata sandi lama wajib diisi' : null,
                ),
                const SizedBox(height: 14),
                _label('Kata sandi baru'),
                TextFormField(
                  controller: _baru,
                  obscureText: !_lihatBaru,
                  decoration: _dekor('Minimal 6 karakter', _lihatBaru, () => setState(() => _lihatBaru = !_lihatBaru)),
                  validator: (v) {
                    final n = v ?? '';
                    if (n.length < 6) return 'Kata sandi baru minimal 6 karakter';
                    if (n == _lama.text) return 'Kata sandi baru harus berbeda dari yang lama';
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                _label('Ulangi kata sandi baru'),
                TextFormField(
                  controller: _ulang,
                  obscureText: !_lihatUlang,
                  decoration: _dekor('Ketik ulang kata sandi baru', _lihatUlang, () => setState(() => _lihatUlang = !_lihatUlang)),
                  validator: (v) => (v ?? '') != _baru.text ? 'Kata sandi tidak sama' : null,
                ),
                const SizedBox(height: 8),
                Text(
                  'Perangkat lain yang sedang masuk dengan akun ini akan keluar otomatis.',
                  style: TextStyle(fontSize: 11.5, color: adminAbu),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _menyimpan ? null : () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _menyimpan ? null : _simpan,
          child: Text(_menyimpan ? 'Menyimpan...' : 'Ganti kata sandi'),
        ),
      ],
    );
  }
}
