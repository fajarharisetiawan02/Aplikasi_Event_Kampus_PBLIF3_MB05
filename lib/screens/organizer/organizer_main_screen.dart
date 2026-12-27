import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../utils/app_colors.dart';
import '../../widgets/floating_bottom_nav.dart';
import '../../widgets/pilih_tema.dart';
import '../auth/login_screen.dart';
import '../user/bantuan_screen.dart';
import '../user/change_password_screen.dart';
import '../user/edit_profile_screen.dart';
import '../user/tentang_screen.dart';
import 'organizer_dashboard_screen.dart';
import 'organizer_event_screen.dart';
import 'kembali_mahasiswa_screen.dart';
import 'organizer_panitia_screen.dart';
import 'organizer_participant_screen.dart';
import '../../utils/app_text.dart';
import '../../widgets/app_dialog.dart';

class OrganizerMainScreen extends StatefulWidget {
  const OrganizerMainScreen({super.key});

  @override
  State<OrganizerMainScreen> createState() => _OrganizerMainScreenState();
}

class _OrganizerMainScreenState extends State<OrganizerMainScreen> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      OrganizerDashboardScreen(
        onOpenEvent: () => setState(() => _selectedIndex = 1),
        onOpenPeserta: () => setState(() => _selectedIndex = 3),
        onOpenProfil: () => setState(() => _selectedIndex = 4),
      ),
      const OrganizerEventScreen(),
      const OrganizerPanitiaScreen(),
      const OrganizerParticipantScreen(),
      _profil(),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: IndexedStack(
          index: _selectedIndex,
          children: pages,
        ),
      ),
      bottomNavigationBar: _bottomNav(),
    );
  }

  Future<void> _keluar() async {
    final yakin = await tampilKonfirmasi(
      context,
      judul: 'Keluar dari akun?',
      isi: 'Anda perlu masuk lagi untuk mengelola event.',
      ikon: Icons.logout_rounded,
      warna: AppColors.danger,
      labelYa: 'Keluar',
    );
    if (yakin != true) return;

    await AuthService.logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  String _inisial(String nama) {
    final kata = nama.trim().split(RegExp(r'\s+')).where((k) => k.isNotEmpty).toList();
    if (kata.isEmpty) return '?';
    if (kata.length == 1) return kata.first[0].toUpperCase();
    return (kata[0][0] + kata[1][0]).toUpperCase();
  }

  BoxDecoration _dekorKartu() {
    return BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.divider),
    );
  }

  Widget _judulBagian(String teks) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(teks, style: AppText.cardTitle),
    );
  }

  Widget _gelembung(IconData ikon, Color warna) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(color: warna.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
      child: Icon(ikon, size: 20, color: warna),
    );
  }

  Widget _baris(IconData ikon, String label, String nilai) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          _gelembung(ikon, AppColors.primaryBlue),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: 11, color: AppColors.textHint)),
                const SizedBox(height: 2),
                Text(nilai, style: AppText.subtitle),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _menu(IconData ikon, String judul, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            _gelembung(ikon, AppColors.primaryBlue),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                judul,
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textDark),
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: AppColors.textHint),
          ],
        ),
      ),
    );
  }

  Widget _pemisah() => Divider(height: 1, indent: 70, endIndent: 16, color: AppColors.divider);

  Widget _kartu(List<Widget> isi) {
    return Container(
      decoration: _dekorKartu(),
      clipBehavior: Clip.antiAlias,
      child: Column(children: isi),
    );
  }

  Future<void> _bukaEdit() async {
    final berubah = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const EditProfileScreen()),
    );
    if (berubah == true && mounted) setState(() {});
  }

  void _buka(Widget layar) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => layar));
  }

  Widget _profil() {
    final user = AuthService.currentUser;
    final nama = user?.nama ?? '-';
    final organisasi = user?.pengajuan?.organisasi ?? '';
    final jabatan = user?.pengajuan?.jabatan ?? '';
    final keterangan = [if (jabatan.isNotEmpty) jabatan, if (organisasi.isNotEmpty) organisasi].join(' · ');
    final noHp = user?.noHp ?? '';

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      children: [
        Text('Profil', style: AppText.pageTitle),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: _dekorKartu(),
          child: Row(
            children: [
              Container(
                width: 60,
                height: 60,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.biruTua, AppColors.primaryBlue],
                  ),
                ),
                child: Text(
                  _inisial(nama),
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nama,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.textDark),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      keterangan.isNotEmpty ? keterangan : 'Penyelenggara event',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _kartu([
          _baris(Icons.mail_outline_rounded, 'Email', user?.email ?? '-'),
          if (noHp.isNotEmpty) ...[
            _pemisah(),
            _baris(Icons.phone_outlined, 'No. HP', noHp),
          ],
        ]),
        const SizedBox(height: 22),
        _judulBagian('Tampilan'),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: _dekorKartu(),
          child: const PilihTema(),
        ),
        const SizedBox(height: 22),
        _judulBagian('Akun'),
        _kartu([
          _menu(Icons.edit_outlined, 'Edit Profil', _bukaEdit),
          _pemisah(),
          _menu(Icons.lock_outline_rounded, 'Ubah Password', () => _buka(const ChangePasswordScreen())),
          _pemisah(),
          _menu(Icons.school_outlined, 'Kembali jadi mahasiswa', () => _buka(const KembaliMahasiswaScreen())),
        ]),
        const SizedBox(height: 22),
        _judulBagian('Informasi'),
        _kartu([
          _menu(Icons.help_outline_rounded, 'Bantuan', () => _buka(const BantuanScreen())),
          _pemisah(),
          _menu(Icons.info_outline_rounded, 'Tentang Aplikasi', () => _buka(const TentangAplikasiScreen())),
        ]),
        const SizedBox(height: 22),
        OutlinedButton.icon(
          onPressed: _keluar,
          icon: const Icon(Icons.logout_rounded, size: 18),
          label: const Text('Keluar'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.danger,
            backgroundColor: AppColors.surface,
            side: BorderSide(color: AppColors.danger.withValues(alpha: 0.35)),
            minimumSize: const Size.fromHeight(48),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
      ],
    );
  }

  static const _menuNav = <NavItemData>[
    NavItemData(Icons.dashboard_outlined, Icons.dashboard_rounded, 'Dashboard'),
    NavItemData(Icons.event_note_outlined, Icons.event_note_rounded, 'Event'),
    NavItemData(Icons.badge_outlined, Icons.badge_rounded, 'Panitia'),
    NavItemData(Icons.groups_outlined, Icons.groups_rounded, 'Peserta'),
    NavItemData(Icons.person_outline_rounded, Icons.person_rounded, 'Profil'),
  ];

  Widget _bottomNav() {
    return FloatingBottomNav(
      items: _menuNav,
      currentIndex: _selectedIndex,
      onTap: (i) => setState(() => _selectedIndex = i),
    );
  }
}
