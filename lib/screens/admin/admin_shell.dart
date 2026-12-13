import 'dart:async';

import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../utils/admin_store.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_palette.dart';
import '../../utils/event_categories.dart';
import '../../utils/notifikasi_store.dart';
import '../../widgets/notifikasi_widgets.dart';
import 'admin_beranda_screen.dart';
import 'admin_event_screen.dart';
import 'admin_kategori_screen.dart';
import 'admin_laporan_screen.dart';
import 'admin_login_screen.dart';
import 'admin_pengajuan_screen.dart';
import 'admin_pengguna_screen.dart';
import 'admin_profil_screen.dart';
import 'admin_widgets.dart';

// Kerangka admin: sidebar navy setinggi layar di kiri, lalu topbar putih
// (judul halaman, lonceng, akun, keluar) dan isi di sebelah kanannya.
// Di layar sempit sidebar menjadi drawer.
// Biru utama mobile (1565E0) diturunkan; di mode gelap sidebar dibuat lebih tua lagi.
Color get _sidebarNavy => AppPalette.aktif == AppPalette.gelap ? const Color(0xFF0A2447) : const Color(0xFF0C4DA5);
const Color _sidebarGrup = Colors.white70;
const Color _lencanaOranye = Color(0xFFE65100); // lebih tua dari oranye biasa agar angka putih terbaca
const Color _sidebarTeks = Colors.white;
const Color _sidebarIkon = Colors.white;
Color get _latar => AppColors.background;
const double _tinggiTopbar = 72;

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _index = 0;

  // Data pengajuan disegarkan otomatis supaya admin tidak perlu memuat ulang halaman.
  static const _jedaSegar = Duration(seconds: 20);
  Timer? _segarOtomatis;
  int _menungguTerakhir = -1;

  int _jumlahMenunggu() =>
      daftarPengajuan.value.where((p) => p.status == StatusPengajuan.menunggu).length;

  @override
  void initState() {
    super.initState();
    muatPengajuan().then((_) {
      _menungguTerakhir = _jumlahMenunggu();
    }).catchError((Object e) {
      if (mounted) adminPesan(context, 'Pengajuan gagal dimuat. Coba muat ulang halaman.', galat: true);
    });
    NotifikasiStore.mulai();
    muatKategori(); // dipakai filter di Laporan dan Event; gagal pun daftar bawaan tetap ada
    muatPengguna().catchError((Object _) {}); // angka di Beranda; kalau gagal, halaman Pengguna menampilkan galatnya
    _segarOtomatis = Timer.periodic(_jedaSegar, (_) => _segarkan());
  }

  @override
  void dispose() {
    _segarOtomatis?.cancel();
    NotifikasiStore.berhenti();
    super.dispose();
  }

  // Diam-diam: kalau gagal, data lama tetap tampil tanpa pesan galat.
  Future<void> _segarkan() async {
    muatPengguna().catchError((Object _) {});
    try {
      await muatPengajuan();
    } catch (_) {
      return;
    }
    if (!mounted) return;
    final sekarang = _jumlahMenunggu();
    if (_menungguTerakhir >= 0 && sekarang > _menungguTerakhir) {
      adminPesan(context, 'Ada pengajuan penyelenggara baru yang menunggu');
    }
    _menungguTerakhir = sekarang;
  }

  // (ikon, nama menu, judul topbar, keterangan di bawah judul)
  static const _menu = [
    (Icons.home_outlined, 'Beranda', 'Beranda', 'Ringkasan platform EventIn'),
    (Icons.how_to_reg_outlined, 'Pengajuan', 'Pengajuan', 'Tinjau pengguna yang ingin membuat event'),
    (Icons.event_note_outlined, 'Event', 'Event', 'Tinjau dan kelola event kampus'),
    (Icons.category_outlined, 'Kategori', 'Kategori', 'Atur kategori yang bisa dipilih penyelenggara'),
    (Icons.people_outline_rounded, 'Pengguna', 'Pengguna', 'Kelola akun mahasiswa, penyelenggara, dan admin'),
    (Icons.assessment_outlined, 'Laporan', 'Laporan', 'Rekap event, tiket terjual, dan pendapatan'),
    // Halaman tanpa menu di sidebar: dibuka dari menu akun di topbar.
    (Icons.person_outline_rounded, 'Profil', 'Profil', 'Kelola informasi akun dan kata sandi'),
  ];

  // Menu yang tampil di sidebar; entri setelahnya hanya halaman.
  static const _halamanProfil = 6;
  static const _jumlahMenuSidebar = 6;

  Future<void> _keluar() async {
    await AuthService.logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const AdminLoginScreen()),
      (_) => false,
    );
  }

  void _pilih(int i) {
    setState(() => _index = i);
  }

  int _menunggu(List<Pengajuan> data) => data.where((p) => p.status == StatusPengajuan.menunggu).length;

  String get _nama => AuthService.currentUser?.nama ?? 'Admin EventIn';

  String get _inisial {
    final n = _nama.trim();
    return n.isEmpty ? 'A' : n.split(' ').take(2).map((x) => x[0].toUpperCase()).join();
  }

  // ---------- sidebar ----------
  // Logo di kiri atas, lalu garis pemisah yang tidak penuh (ada jarak di kedua sisi).
  Widget _logo() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
          child: Row(
            children: [
              Image.asset('assets/images/logo_ikon.png', width: 48, height: 48),
              const SizedBox(width: 16),
              const Text(
                'EventIn',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Divider(height: 1, thickness: 1, color: Colors.white.withValues(alpha: 0.25)),
        ),
      ],
    );
  }

  // Tinggi tetap supaya posisi kapsul penanda bisa dihitung dan digeser dengan mulus.
  static const double _tinggiGrup = 38;
  static const double _tinggiItem = 48;

  // Jarak dari atas daftar menu sampai menu ke-i (Beranda di bawah grup "Utama",
  // sisanya di bawah grup "Kelola").
  double _atasItem(int i) => i == 0 ? _tinggiGrup : (_tinggiGrup * 2 + _tinggiItem) + (i - 1) * _tinggiItem;

  Widget _grup(String teks) {
    return SizedBox(
      height: _tinggiGrup,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 0, 10, 6),
        child: Align(
          alignment: Alignment.bottomLeft,
          child: Text(teks, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _sidebarGrup)),
        ),
      ),
    );
  }

  Widget _item(int i, bool drawer) {
    final aktif = _index == i;
    final warnaTeks = aktif ? AppColors.primaryBlue : _sidebarTeks;
    final warnaIkon = aktif ? AppColors.primaryBlue : _sidebarIkon;
    final durasi = MediaQuery.of(context).disableAnimations ? Duration.zero : const Duration(milliseconds: 250);

    // Latar putih menu aktif digambar di belakang daftar dan bergeser (lihat _sidebar),
    // jadi di sini hanya ada isi menu.
    return SizedBox(
      height: _tinggiItem,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            hoverColor: Colors.white.withValues(alpha: 0.12),
            onTap: () {
              _pilih(i);
              if (drawer) Navigator.pop(context);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  TweenAnimationBuilder<Color?>(
                    tween: ColorTween(end: warnaIkon),
                    duration: durasi,
                    builder: (_, warna, _) => Icon(_menu[i].$1, size: 21, color: warna),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AnimatedDefaultTextStyle(
                      duration: durasi,
                      style: (Theme.of(context).textTheme.bodyMedium ?? const TextStyle()).copyWith(
                        fontSize: 13.5,
                        fontWeight: aktif ? FontWeight.bold : FontWeight.w500,
                        color: warnaTeks,
                        decoration: TextDecoration.none,
                      ),
                      child: Text(_menu[i].$2),
                    ),
                  ),
                  if (i == 1)
                    ValueListenableBuilder<List<Pengajuan>>(
                      valueListenable: daftarPengajuan,
                      builder: (_, data, _) => _LencanaDenyut(jumlah: _menunggu(data), ukuran: 11),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _sidebar({required bool drawer}) {
    return Container(
      width: 236,
      color: _sidebarNavy,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _logo(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
              child: Stack(
                children: [
                  // Kapsul putih penanda menu aktif: bergeser halus ke menu yang dipilih.
                  if (_index < _jumlahMenuSidebar)
                  AnimatedPositioned(
                    duration: MediaQuery.of(context).disableAnimations
                        ? Duration.zero
                        : const Duration(milliseconds: 280),
                    curve: Curves.easeInOutCubic,
                    left: 0,
                    right: 0,
                    top: _atasItem(_index) + 2,
                    height: _tinggiItem - 4,
                    child: DecoratedBox(
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _grup('Utama'),
                      _item(0, drawer),
                      _grup('Kelola'),
                      for (var i = 1; i < _jumlahMenuSidebar; i++) _item(i, drawer),
                    ],
                  ),
                ],
              ),
            ),
          ),
          // Di drawer (layar sempit) topbar tidak memuat akun, jadi akun dan keluar ada di sini.
          if (drawer) _akunDrawer(),
        ],
      ),
    );
  }

  Widget _akunDrawer() {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 12, 12, 12),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.10))),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 17,
            backgroundColor: Colors.white,
            child: Text(_inisial, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: adminNavy)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _nama,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white),
            ),
          ),
          IconButton(
            tooltip: 'Keluar',
            onPressed: _keluar,
            icon: const Icon(Icons.logout_rounded, size: 19, color: Color(0xFFFF9B9B)),
          ),
        ],
      ),
    );
  }

  // ---------- topbar ----------
  // Lonceng notifikasi: badge berisi jumlah yang belum dibaca, ketuk untuk membuka panel.
  Widget _lonceng() {
    return LencanaNotifikasi(
      child: Tooltip(
        message: 'Notifikasi',
        child: Material(
          color: AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: _bukaNotifikasi,
            child: SizedBox(
              width: 38,
              height: 38,
              child: Icon(Icons.notifications_rounded, size: 19, color: AppColors.primaryBlue),
            ),
          ),
        ),
      ),
    );
  }

  // Panel notifikasi muncul di bawah lonceng, di pojok kanan atas.
  void _bukaNotifikasi() {
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Tutup notifikasi',
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 120),
      transitionBuilder: (_, animasi, _, anak) => FadeTransition(opacity: animasi, child: anak),
      pageBuilder: (ctx, _, _) {
        final layar = MediaQuery.of(ctx).size;
        final lebar = layar.width - 32 < 400 ? layar.width - 32 : 400.0;
        final sisa = layar.height - _tinggiTopbar - 24;
        final tinggi = sisa < 440 ? sisa : 440.0; // tidak setinggi layar, isi yang panjang di-scroll

        return Align(
          alignment: Alignment.topRight,
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, _tinggiTopbar - 10, 20, 0),
            child: Material(
              color: AppColors.surface,
              elevation: 12,
              shadowColor: Colors.black45,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: adminGaris),
              ),
              child: SizedBox(
                width: lebar,
                height: tinggi,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 8, 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Notifikasi',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textDark),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Tutup',
                            onPressed: () => Navigator.pop(ctx),
                            icon: Icon(Icons.close_rounded, size: 20, color: AppColors.textBody),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: NotifikasiDaftar(
                        sentuh: false,
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                        onBuka: (n) {
                          if (n.untukPengajuanAdmin) {
                            Navigator.pop(ctx);
                            _pilih(1);
                          } else if (n.untukEventAdmin) {
                            Navigator.pop(ctx);
                            _pilih(2);
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    ).then((_) => NotifikasiStore.muat());
  }

  PopupMenuItem<String> _itemMenuAkun(String nilai, IconData ikon, String teks) {
    return PopupMenuItem<String>(
      value: nilai,
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Icon(ikon, size: 18, color: AppColors.textBody),
          const SizedBox(width: 10),
          Text(teks, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.textDark)),
        ],
      ),
    );
  }

  // Menu akun di topbar: nama, peran, lalu Keluar di dalam menu.
  Widget _menuAkun() {
    final email = AuthService.currentUser?.email ?? '';

    return PopupMenuButton<String>(
      tooltip: 'Akun',
      position: PopupMenuPosition.under,
      offset: const Offset(0, 8),
      color: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 6,
      constraints: const BoxConstraints(minWidth: 250, maxWidth: 250),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: adminGaris),
      ),
      onSelected: (v) {
        if (v == 'profil') _pilih(_halamanProfil);
        if (v == 'keluar') _keluar();
      },
      itemBuilder: (_) => [
        PopupMenuItem<String>(
          enabled: false,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: adminNavy,
                child: Text(_inisial, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _nama,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textDark),
                    ),
                    if (email.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: adminAbu),
                        ),
                      ),
                    const SizedBox(height: 8),
                    AdminBadge.biru('Administrator'),
                  ],
                ),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(),
        _itemMenuAkun('profil', Icons.person_outline_rounded, 'Profil'),
        const PopupMenuDivider(),
        PopupMenuItem<String>(
          value: 'keluar',
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Icon(Icons.logout_rounded, size: 18, color: adminMerah),
              SizedBox(width: 10),
              Text('Keluar', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: adminMerah)),
            ],
          ),
        ),
      ],
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 17,
            backgroundColor: adminNavy,
            child: Text(_inisial, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white)),
          ),
          const SizedBox(width: 10),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 170),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _nama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textDark),
                ),
                Text('Administrator', style: TextStyle(fontSize: 11, color: adminAbu)),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Icon(Icons.keyboard_arrow_down_rounded, size: 20, color: adminAbu),
        ],
      ),
    );
  }

  Widget _topbar() {
    return Container(
      height: _tinggiTopbar,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: adminGaris)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _menu[_index].$3,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: AppColors.textDark),
                ),
                const SizedBox(height: 3),
                Text(
                  _menu[_index].$4,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5, color: adminAbu),
                ),
              ],
            ),
          ),
          const AdminTombolTema(),
          const SizedBox(width: 10),
          _lonceng(),
          const SizedBox(width: 14),
          Container(width: 1, height: 30, color: adminGaris),
          const SizedBox(width: 14),
          _menuAkun(),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final halaman = <Widget>[
      AdminBerandaScreen(
        onBukaPengajuan: () => _pilih(1),
        onBukaEvent: () => _pilih(2),
      ),
      const AdminPengajuanScreen(),
      const AdminEventScreen(),
      const AdminKategoriScreen(),
      const AdminPenggunaScreen(),
      const AdminLaporanScreen(),
      AdminProfilScreen(onProfilDiubah: () => setState(() {})),
    ];

    return LayoutBuilder(
      builder: (context, c) {
        final lebar = c.maxWidth >= 900;
        final isi = Align(
          alignment: Alignment.topLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1700),
            child: IndexedStack(index: _index, children: halaman),
          ),
        );

        if (lebar) {
          // Latar digambar di luar Scaffold: Scaffold memudarkan warnanya 200 ms saat tema berganti,
          // sehingga terlihat "lintasan putih" sebelum benar-benar gelap.
          return ColoredBox(
            color: _latar,
            child: Scaffold(
            backgroundColor: Colors.transparent,
            body: Row(
              children: [
                _sidebar(drawer: false),
                Expanded(
                  child: Column(
                    children: [
                      _topbar(),
                      Expanded(child: isi),
                      const AdminFooter(),
                    ],
                  ),
                ),
              ],
            ),
            ),
          );
        }

        return ColoredBox(
          color: _latar,
          child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            flexibleSpace: ColoredBox(color: AppColors.surface),
            foregroundColor: AppColors.textDark,
            elevation: 0,
            scrolledUnderElevation: 0,
            shape: Border(bottom: BorderSide(color: adminGaris)),
            title: Text(_menu[_index].$3, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            actions: [
              const Center(child: AdminTombolTema()),
              const SizedBox(width: 10),
              Padding(padding: const EdgeInsets.only(right: 18), child: Center(child: _lonceng())),
            ],
          ),
          drawer: Drawer(
            backgroundColor: _sidebarNavy,
            shape: const RoundedRectangleBorder(),
            child: SafeArea(child: _sidebar(drawer: true)),
          ),
          body: Column(
            children: [
              Expanded(child: isi),
              const AdminFooter(),
            ],
          ),
          ),
        );
      },
    );
  }
}

// Lencana oranye berisi angka yang berdenyut pelan selama ada yang menunggu.
// Kosong kalau angkanya 0, dan tidak bergerak kalau pengguna mematikan animasi di perangkatnya.
class _LencanaDenyut extends StatefulWidget {
  final int jumlah;
  final double ukuran;

  const _LencanaDenyut({required this.jumlah, required this.ukuran});

  @override
  State<_LencanaDenyut> createState() => _LencanaDenyutState();
}

class _LencanaDenyutState extends State<_LencanaDenyut> with SingleTickerProviderStateMixin {
  late final AnimationController _kontrol =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat(reverse: true);

  @override
  void dispose() {
    _kontrol.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.jumlah == 0) return const SizedBox.shrink();
    final diam = MediaQuery.of(context).disableAnimations;

    return AnimatedBuilder(
      animation: _kontrol,
      builder: (_, _) {
        final t = diam ? 0.0 : Curves.easeInOut.transform(_kontrol.value);
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
          decoration: BoxDecoration(
            color: _lencanaOranye,
            borderRadius: BorderRadius.circular(99),
            boxShadow: [
              BoxShadow(
                color: _lencanaOranye.withValues(alpha: 0.55 * (1 - t)),
                blurRadius: 4 + 8 * t,
                spreadRadius: 1 + 3 * t,
              ),
            ],
          ),
          child: Text(
            '${widget.jumlah}',
            style: TextStyle(fontSize: widget.ukuran, fontWeight: FontWeight.bold, color: Colors.white),
          ),
        );
      },
    );
  }
}
