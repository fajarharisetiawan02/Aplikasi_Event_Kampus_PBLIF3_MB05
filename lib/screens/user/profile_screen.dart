import 'dart:async';

import 'package:flutter/material.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../utils/app_colors.dart';
import 'bantuan_screen.dart';
import 'change_password_screen.dart';
import 'tentang_screen.dart';
import 'edit_profile_screen.dart';
import '../auth/login_screen.dart';
import '../organizer/organizer_main_screen.dart';
import 'ajukan_penyelenggara_screen.dart';
import '../../utils/app_text.dart';
import '../../widgets/pilih_tema.dart';
import '../../widgets/app_dialog.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  UserModel? _user = AuthService.currentUser;

  // Status pengajuan penyelenggara dimuat ulang diam-diam; kalau disetujui, akun langsung berpindah mode.
  static const _jedaSegar = Duration(seconds: 20);
  Timer? _segarOtomatis;
  bool _sedangSegar = false;

  @override
  void initState() {
    super.initState();
    _refresh();
    _segarOtomatis = Timer.periodic(_jedaSegar, (_) => _segarkanDiam());
  }

  @override
  void dispose() {
    _segarOtomatis?.cancel();
    super.dispose();
  }

  // Hanya saat layar ini sedang tampil.
  Future<void> _segarkanDiam() async {
    if (_sedangSegar || !mounted) return;
    if (ModalRoute.of(context)?.isCurrent != true) return;
    _sedangSegar = true;
    try {
      await _refresh();
    } catch (_) {
      // Diabaikan, dicoba lagi nanti.
    } finally {
      _sedangSegar = false;
    }
  }

  Future<void> _refresh() async {
    try {
      final user = await AuthService.fetchProfile();
      if (!mounted) return;
      setState(() => _user = user);
      // pengajuan baru disetujui: akun ini sekarang hanya untuk mode penyelenggara
      if (user.isEventOrganizer && !user.isAdmin) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const OrganizerMainScreen()),
          (route) => false,
        );
      }
    } on AuthException {
      // Diabaikan.
    }
  }

  void _toLogin() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  Future<void> _edit() async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const EditProfileScreen()),
    );
    if (updated == true && mounted) {
      setState(() => _user = AuthService.currentUser);
    }
  }

  void _ubahPassword() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ChangePasswordScreen()),
    );
  }

  Future<void> _logout() async {
    final yakin = await tampilKonfirmasi(
      context,
      judul: 'Keluar dari akun?',
      isi: 'Anda perlu masuk lagi untuk memakai akun.',
      ikon: Icons.logout_rounded,
      warna: AppColors.danger,
      labelYa: 'Keluar',
    );
    if (yakin != true) return;

    await AuthService.logout();
    if (mounted) _toLogin();
  }

  Future<void> _deleteAccount() async {
    final passwordController = TextEditingController();
    String? error;
    bool loading = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => DialogKartu(
          ikon: Icons.delete_forever_outlined,
          warna: AppColors.danger,
          title: const Text('Hapus akun?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Akun dan seluruh data Anda akan dihapus permanen. Masukkan password untuk melanjutkan.'),
              const SizedBox(height: 16),
              TextField(
                controller: passwordController,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Password',
                  errorText: error,
                  errorMaxLines: 3,
                ),
              ),
            ],
          ),
          actions: [
            tombolBatal(loading ? null : () => Navigator.pop(dialogContext)),
            tombolUtama(
              loading
                  ? null
                  : () async {
                      setDialogState(() {
                        loading = true;
                        error = null;
                      });
                      try {
                        await AuthService.deleteAccount(password: passwordController.text);
                        if (dialogContext.mounted) Navigator.pop(dialogContext);
                        if (mounted) _toLogin();
                      } on AuthException catch (e) {
                        setDialogState(() {
                          loading = false;
                          error = e.message;
                        });
                      }
                    },
              'Hapus',
              warna: AppColors.danger,
            ),
          ],
        ),
      ),
    );

    // Tunggu animasi tutup dialog selesai sebelum controller dibuang.
    Future.delayed(const Duration(milliseconds: 500), passwordController.dispose);
  }

  @override
  Widget build(BuildContext context) {
    final user = _user;

    if (user == null) {
      return Center(
        child: TextButton(onPressed: _toLogin, child: const Text('Masuk untuk melihat profil')),
      );
    }

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        children: [
          _topBar(),
          const SizedBox(height: 18),
          _profileCard(user),
          const SizedBox(height: 22),
          _sectionLabel('Tampilan'),
          _card([
            Padding(
              padding: const EdgeInsets.all(12),
              child: const PilihTema(),
            ),
          ]),
          const SizedBox(height: 22),
          _sectionLabel('Akun'),
          _card([
            _organizerCard(user),
            _divider(),
            _menuTile(
              icon: Icons.edit_outlined,
              title: 'Edit Profil',
              onTap: _edit,
            ),
            _divider(),
            _menuTile(
              icon: Icons.lock_outline_rounded,
              title: 'Ubah Password',
              onTap: _ubahPassword,
            ),
            _divider(),
            _menuTile(
              icon: Icons.delete_outline_rounded,
              title: 'Hapus Akun',
              color: AppColors.danger,
              onTap: _deleteAccount,
            ),
          ]),
          const SizedBox(height: 22),
          _sectionLabel('Informasi'),
          _card([
            _menuTile(
              icon: Icons.help_outline_rounded,
              title: 'Bantuan',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const BantuanScreen()),
              ),
            ),
            _divider(),
            _menuTile(
              icon: Icons.info_outline_rounded,
              title: 'Tentang Aplikasi',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const TentangAplikasiScreen()),
              ),
            ),
          ]),
          const SizedBox(height: 22),
          OutlinedButton.icon(
            onPressed: _logout,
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
      ),
    );
  }

  Widget _topBar() {
    return Text(
      'Profil',
      style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: AppColors.textDark),
    );
  }

  String _roleTitle(UserModel user) {
    if (user.isAdmin) return 'Admin';
    if (user.isEventOrganizer) return 'Event Organizer';
    return 'Mahasiswa';
  }

  Widget _profileCard(UserModel user) {
    final nim = (user.nim == null || user.nim!.isEmpty) ? null : user.nim;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Row(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: AppColors.primaryBlue,
            child: Text(
              user.nama.isNotEmpty ? user.nama[0].toUpperCase() : '?',
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.nama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.sectionTitle,
                ),
                const SizedBox(height: 3),
                Text(
                  user.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption,
                ),
                const SizedBox(height: 2),
                Text(
                  [_roleTitle(user), if (nim != null) 'NIM $nim'].join(' • '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: AppColors.primaryBlue, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _bukaForm() async {
    // Kalau pernah ditolak atau dicabut, form menampilkan alasan admin secara lengkap.
    final lama = _user?.pengajuan;
    final ulang = lama != null && lama.bisaMengajukanLagi;
    final pesan = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => AjukanPenyelenggaraScreen(
          alasan: ulang ? lama.alasan : null,
          dicabut: ulang && lama.status == 'dicabut',
        ),
      ),
    );
    if (pesan == null || !mounted) return;
    tampilPesan(context, pesan);
    _refresh();
  }

  Widget _organizerCard(UserModel user) {
    final pengajuan = user.pengajuan;
    final bool isOrganizer = user.isEventOrganizer || user.isAdmin;

    String judul;
    String isi;
    String? alasanAdmin; // alasan ditolak/dicabut, cukup dua baris di sini
    Color warna = AppColors.primaryBlue;
    VoidCallback? onTap;
    Widget? lencana;

    if (isOrganizer) {
      judul = 'Mode penyelenggara';
      isi = 'Kelola event yang Anda buat';
      onTap = () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const OrganizerMainScreen()),
          );
    } else if (pengajuan != null && pengajuan.menunggu) {
      judul = 'Pengajuan sedang diperiksa';
      isi = '${pengajuan.organisasi} • menunggu keputusan admin';
      warna = AppColors.warningDark;
      lencana = _lencana('Menunggu', AppColors.warningSoft, AppColors.warningDark);
    } else if (pengajuan != null && pengajuan.bisaMengajukanLagi) {
      final dicabut = pengajuan.status == 'dicabut';
      judul = dicabut ? 'Peran penyelenggara dicabut' : 'Pengajuan ditolak';
      final alasan = (pengajuan.alasan ?? '').trim();
      alasanAdmin = alasan.isEmpty ? null : 'Alasan: $alasan';
      isi = 'Ketuk untuk mengajukan lagi';
      warna = AppColors.dangerDark;
      onTap = _bukaForm;
    } else {
      judul = 'Jadi penyelenggara';
      isi = 'Ajukan akun Anda untuk membuat event';
      onTap = _bukaForm;
    }

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            _iconBubble(Icons.storefront_outlined, warna),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(judul, style: AppText.subtitle),
                  const SizedBox(height: 2),
                  if (alasanAdmin != null)
                    Text(
                      alasanAdmin,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, color: AppColors.textHint, height: 1.4),
                    ),
                  Text(isi, style: TextStyle(fontSize: 11, color: AppColors.textHint, height: 1.4)),
                ],
              ),
            ),
            ?lencana,
            if (onTap != null) Icon(Icons.chevron_right_rounded, color: AppColors.textHint),
          ],
        ),
      ),
    );
  }

  Widget _lencana(String teks, Color latar, Color warnaTeks) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: latar, borderRadius: BorderRadius.circular(20)),
      child: Text(teks, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: warnaTeks)),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.04),
          blurRadius: 10,
          offset: const Offset(0, 3),
        ),
      ],
    );
  }

  Widget _sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 10),
      child: Text(
        text,
        style: AppText.cardTitle,
      ),
    );
  }

  Widget _card(List<Widget> children) {
    return Container(
      decoration: _cardDecoration(),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }

  Widget _divider() {
    return Divider(height: 1, indent: 70, endIndent: 16, color: AppColors.surfaceMuted);
  }

  Widget _iconBubble(IconData icon, Color color) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, size: 20, color: color),
    );
  }

  Widget _menuTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color? color,
    bool showArrow = true,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            _iconBubble(icon, color ?? AppColors.primaryBlue),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: color ?? AppColors.textDark,
                ),
              ),
            ),
            if (showArrow) Icon(Icons.chevron_right_rounded, color: AppColors.textHint),
          ],
        ),
      ),
    );
  }
}