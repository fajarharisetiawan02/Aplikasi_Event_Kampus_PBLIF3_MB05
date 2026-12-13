import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../utils/app_colors.dart';
import '../../widgets/app_input.dart';
import 'admin_widgets.dart';

// Halaman profil admin: ringkasan akun, ubah profil, dan ganti kata sandi.
// Memakai endpoint yang sama dengan aplikasi mahasiswa (PUT /profile dan PUT /password).
class AdminProfilScreen extends StatefulWidget {
  // Dipanggil setelah profil tersimpan, supaya nama di topbar ikut berubah.
  final VoidCallback? onProfilDiubah;

  const AdminProfilScreen({super.key, this.onProfilDiubah});

  @override
  State<AdminProfilScreen> createState() => _AdminProfilScreenState();
}

class _AdminProfilScreenState extends State<AdminProfilScreen> {
  final _formProfil = GlobalKey<FormState>();
  final _formSandi = GlobalKey<FormState>();

  final _nama = TextEditingController();
  final _lama = TextEditingController();
  final _baru = TextEditingController();
  final _ulang = TextEditingController();

  bool _lihatLama = false;
  bool _lihatBaru = false;
  bool _lihatUlang = false;
  bool _menyimpanProfil = false;
  bool _menyimpanSandi = false;
  String? _galatProfil;
  String? _galatSandi;

  @override
  void initState() {
    super.initState();
    _isiDariAkun();
    // Ambil data terbaru dari server; kalau gagal, data yang sudah ada tetap dipakai.
    AuthService.fetchProfile().then((_) {
      if (!mounted) return;
      setState(_isiDariAkun);
    }).catchError((Object _) {});
  }

  void _isiDariAkun() {
    final user = AuthService.currentUser;
    _nama.text = user?.nama ?? '';
  }

  @override
  void dispose() {
    for (final c in [_nama, _lama, _baru, _ulang]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _simpanProfil() async {
    if (_menyimpanProfil || !_formProfil.currentState!.validate()) return;

    setState(() {
      _menyimpanProfil = true;
      _galatProfil = null;
    });

    try {
      await AuthService.updateProfile(
        nama: _nama.text.trim(),
        nim: (AuthService.currentUser?.nim ?? '').trim(),
        noHp: (AuthService.currentUser?.noHp ?? '').trim(), // nomor HP tidak diubah dari halaman ini
      );
      if (!mounted) return;
      setState(() => _menyimpanProfil = false);
      widget.onProfilDiubah?.call();
      adminPesan(context, 'Profil berhasil diperbarui');
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _galatProfil = e.message;
        _menyimpanProfil = false;
      });
    }
  }

  Future<void> _gantiSandi() async {
    if (_menyimpanSandi || !_formSandi.currentState!.validate()) return;

    setState(() {
      _menyimpanSandi = true;
      _galatSandi = null;
    });

    try {
      await AuthService.changePassword(currentPassword: _lama.text, newPassword: _baru.text);
      if (!mounted) return;
      _lama.clear();
      _baru.clear();
      _ulang.clear();
      _formSandi.currentState?.reset();
      setState(() => _menyimpanSandi = false);
      adminPesan(context, 'Kata sandi berhasil diganti');
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _galatSandi = e.message;
        _menyimpanSandi = false;
      });
    }
  }

  // ---------- potongan tampilan ----------

  Widget _label(String teks, {String? catatan}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, left: 2),
      child: Text.rich(
        TextSpan(
          text: teks,
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textDark),
          children: [
            if (catatan != null)
              TextSpan(text: '  $catatan', style: TextStyle(fontSize: 11, fontWeight: FontWeight.normal, color: adminAbu)),
          ],
        ),
      ),
    );
  }

  Widget _kotakGalat(String teks) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: AppColors.dangerSoft,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: adminGarisMerah),
      ),
      child: Text(teks, style: TextStyle(fontSize: 12, color: AppColors.dangerDark)),
    );
  }

  Widget _panel({required String judul, required String keterangan, required Widget isi}) {
    return AdminPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 13, 18, 11),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(judul, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: AppColors.textDark)),
                const SizedBox(height: 3),
                Text(keterangan, style: TextStyle(fontSize: 11.5, color: adminAbu)),
              ],
            ),
          ),
          Divider(height: 1, color: adminGaris),
          Padding(padding: const EdgeInsets.all(18), child: isi),
        ],
      ),
    );
  }

  Widget _tombol(String teks, bool sibuk, VoidCallback onTap) {
    return Align(
      alignment: Alignment.centerRight,
      child: FilledButton(
        onPressed: sibuk ? null : onTap,
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 36),
          padding: const EdgeInsets.symmetric(horizontal: 18),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        child: Text(sibuk ? 'Menyimpan...' : teks, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
      ),
    );
  }

  // Dua isian sejajar di layar lebar, bertumpuk di layar sempit.
  Widget _dua(Widget a, Widget b) {
    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth < 520) {
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [a, const SizedBox(height: 12), b]);
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [Expanded(child: a), const SizedBox(width: 16), Expanded(child: b)],
        );
      },
    );
  }

  // Isian dibuat ringkas (tinggi sekitar 40) mengikuti tampilan halaman profil GudangPro.
  InputDecoration _dekor(String? hint, {Widget? suffix}) => appInput(hint: hint, suffix: suffix, padat: true);

  TextStyle get _gayaIsi => TextStyle(fontSize: 13, color: AppColors.textDark);

  InputDecoration _dekorSandi(String hint, bool lihat, VoidCallback ubah) {
    return _dekor(
      hint,
      suffix: IconButton(
        tooltip: lihat ? 'Sembunyikan' : 'Tampilkan',
        icon: Icon(lihat ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 17),
        onPressed: ubah,
      ),
    );
  }

  // ---------- kolom kiri ----------

  Widget _ringkasan() {
    final user = AuthService.currentUser;
    final nama = (user?.nama ?? 'Admin EventIn').trim();
    final inisial = nama.isEmpty ? 'A' : nama.split(' ').take(2).map((x) => x[0].toUpperCase()).join();

    Widget baris(IconData ikon, String teks, {Color? warna}) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            Icon(ikon, size: ikon == Icons.circle ? 8 : 12, color: warna ?? adminAbu),
            const SizedBox(width: 8),
            Expanded(child: Text(teks, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10.5, color: adminAbu))),
          ],
        ),
      );
    }

    return AdminPanel(
      child: Column(
        children: [
          Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.bottomCenter,
            children: [
              Container(height: 52, color: AppColors.primaryBlue),
              Positioned(
                bottom: -24,
                child: Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: adminNavy,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.surface, width: 3),
                  ),
                  child: Text(inisial, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              children: [
                Text(nama, textAlign: TextAlign.center, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.textDark)),
                const SizedBox(height: 2),
                Text(user?.email ?? '', textAlign: TextAlign.center, style: const TextStyle(fontSize: 11.5).copyWith(color: adminAbu)),
                const SizedBox(height: 10),
                AdminBadge.biru('Administrator'),
                const SizedBox(height: 12),
                Divider(height: 1, color: adminGaris),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      baris(Icons.circle, 'Akun aktif', warna: AppColors.success),
                      baris(Icons.badge_outlined, 'ID: ${user?.id ?? '-'}'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tips() {
    Widget butir(String teks) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(Icons.check_circle_rounded, size: 12, color: AppColors.primaryBlue),
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(teks, style: TextStyle(fontSize: 11, height: 1.35, color: AppColors.textBody))),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.infoSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: adminGaris),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.shield_outlined, size: 16, color: AppColors.primaryBlue),
              const SizedBox(width: 8),
              Text('Tips keamanan', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.primaryBlue)),
            ],
          ),
          const SizedBox(height: 8),
          butir('Gunakan kata sandi minimal 6 karakter, lebih panjang lebih aman'),
          butir('Kombinasikan huruf, angka, dan simbol'),
          butir('Jangan bagikan kata sandi ke siapa pun'),
          butir('Ganti kata sandi secara berkala'),
        ],
      ),
    );
  }

  // ---------- kolom kanan ----------

  Widget _formProfilPanel() {
    final email = AuthService.currentUser?.email ?? '';

    return _panel(
      judul: 'Informasi profil',
      keterangan: 'Perbarui nama akun Anda.',
      isi: Form(
        key: _formProfil,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_galatProfil != null) _kotakGalat(_galatProfil!),
            _label('Nama lengkap'),
            TextFormField(
              style: _gayaIsi,
              controller: _nama,
              textCapitalization: TextCapitalization.words,
              decoration: _dekor('Nama admin'),
              validator: (v) {
                final n = (v ?? '').trim();
                if (n.isEmpty) return 'Nama wajib diisi';
                if (n.length < 3) return 'Nama minimal 3 karakter';
                return null;
              },
            ),
            const SizedBox(height: 12),
            _label('Alamat email', catatan: '(dipakai untuk masuk, tidak dapat diubah)'),
            TextFormField(
                  style: _gayaIsi,initialValue: email, enabled: false, decoration: _dekor(null)),
            const SizedBox(height: 12),
            _label('Peran', catatan: '(tidak dapat diubah)'),
            TextFormField(
                  style: _gayaIsi,
              initialValue: 'Administrator',
              enabled: false,
              decoration: _dekor(null),
            ),
            const SizedBox(height: 16),
            Divider(height: 1, color: adminGaris),
            const SizedBox(height: 12),
            _tombol('Simpan perubahan', _menyimpanProfil, _simpanProfil),
          ],
        ),
      ),
    );
  }

  Widget _formSandiPanel() {
    return _panel(
      judul: 'Ganti kata sandi',
      keterangan: 'Pastikan kata sandi baru minimal 6 karakter. Perangkat lain yang sedang masuk akan keluar otomatis.',
      isi: Form(
        key: _formSandi,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_galatSandi != null) _kotakGalat(_galatSandi!),
            _label('Kata sandi saat ini'),
            TextFormField(
                  style: _gayaIsi,
              controller: _lama,
              obscureText: !_lihatLama,
              decoration: _dekorSandi('Masukkan kata sandi saat ini', _lihatLama, () => setState(() => _lihatLama = !_lihatLama)),
              validator: (v) => (v ?? '').isEmpty ? 'Kata sandi saat ini wajib diisi' : null,
            ),
            const SizedBox(height: 12),
            _dua(
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _label('Kata sandi baru'),
                TextFormField(
                  style: _gayaIsi,
                  controller: _baru,
                  obscureText: !_lihatBaru,
                  decoration: _dekorSandi('Minimal 6 karakter', _lihatBaru, () => setState(() => _lihatBaru = !_lihatBaru)),
                  validator: (v) {
                    final n = v ?? '';
                    if (n.length < 6) return 'Kata sandi baru minimal 6 karakter';
                    if (n == _lama.text) return 'Harus berbeda dari kata sandi saat ini';
                    return null;
                  },
                ),
              ]),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _label('Konfirmasi kata sandi baru'),
                TextFormField(
                  style: _gayaIsi,
                  controller: _ulang,
                  obscureText: !_lihatUlang,
                  decoration: _dekorSandi('Ulangi kata sandi baru', _lihatUlang, () => setState(() => _lihatUlang = !_lihatUlang)),
                  validator: (v) => (v ?? '') != _baru.text ? 'Kata sandi tidak sama' : null,
                ),
              ]),
            ),
            const SizedBox(height: 16),
            Divider(height: 1, color: adminGaris),
            const SizedBox(height: 12),
            _tombol('Ganti kata sandi', _menyimpanSandi, _gantiSandi),
          ],
        ),
      ),
    );
  }

  // Layar lebar: kolom kiri (ringkasan dan tips) tetap diam, hanya kolom kanan yang tergulir.
  // Layar sempit: satu kolom yang tergulir bersama.
  @override
  Widget build(BuildContext context) {
    final rail = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [_ringkasan(), const SizedBox(height: 16), _tips()],
    );
    final isi = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [_formProfilPanel(), const SizedBox(height: 16), _formSandiPanel()],
    );

    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth - 48 >= 1000) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 236, child: SingleChildScrollView(child: rail)),
                const SizedBox(width: 16),
                Expanded(child: SingleChildScrollView(child: isi)),
              ],
            ),
          );
        }
        return AdminHalaman(children: [rail, const SizedBox(height: 16), isi]);
      },
    );
  }
}
