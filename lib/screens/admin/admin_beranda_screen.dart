import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../models/dashboard_admin_model.dart';
import '../../models/event_model.dart' show formatRupiah;
import '../../services/auth_service.dart';
import '../../services/dashboard_service.dart';
import '../../services/event_service.dart';
import '../../utils/admin_store.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_palette.dart';
import '../../utils/app_text.dart';
import '../../widgets/event_image.dart';
import 'admin_widgets.dart';

// Beranda admin.
class AdminBerandaScreen extends StatefulWidget {
  final VoidCallback onBukaPengajuan;
  final VoidCallback onBukaEvent;

  const AdminBerandaScreen({
    super.key,
    required this.onBukaPengajuan,
    required this.onBukaEvent,
  });

  @override
  State<AdminBerandaScreen> createState() => _AdminBerandaScreenState();
}

class _AdminBerandaScreenState extends State<AdminBerandaScreen> {
  static const _jedaSegar = Duration(seconds: 20);
  static const _bulanPendek = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
  static const _hari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
  static const _bulan = [
    'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
    'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
  ];

  Timer? _timer;
  List<Map<String, dynamic>> _event = [];
  bool _sudahMuat = false;
  DashboardAdmin? _ringkasan;
  bool _ringkasanGagal = false;
  bool _memuat = true;
  bool _sedangMuat = false;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muat();
    _timer = Timer.periodic(_jedaSegar, (_) => _muat(diam: true));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // diam: refresh otomatis tanpa loading, data lama tetap tampil kalau gagal.
  Future<void> _muat({bool diam = false}) async {
    if (_sedangMuat) return;
    _sedangMuat = true;

    if (!diam && mounted) {
      setState(() {
        _memuat = true;
        _galat = null;
      });
    }

    // Dimuat terpisah supaya satu gagal tidak mengosongkan yang lain.
    // Grafik langsung tampil begitu datanya sampai, tidak menunggu daftar event.
    final muatRingkasan = DashboardService.admin()
        .then<DashboardAdmin?>((r) {
          if (mounted) {
            setState(() {
              _ringkasan = r;
              _ringkasanGagal = false;
            });
          }
          return r;
        })
        .catchError((Object _) => null);
    try {
      final hasil = await EventService.getMine();
      if (!mounted) return;
      setState(() {
        _event = hasil;
        _sudahMuat = true;
        _galat = null;
      });
    } catch (e) {
      if (mounted && !diam) setState(() => _galat = '$e');
    }

    final ringkasan = await muatRingkasan;
    if (mounted) {
      setState(() {
        if (ringkasan != null) _ringkasan = ringkasan;
        _ringkasanGagal = ringkasan == null && _ringkasan == null;
      });
    }

    _sedangMuat = false;
    if (mounted) setState(() => _memuat = false);
  }

  // Data event belum datang: jangan tampilkan angka nol atau "sudah ditinjau" dulu.
  bool get _menunggu => !_sudahMuat && _galat == null;
  bool get _menungguTinjau => _menunggu || (!pengajuanDimuat && _galat == null);

  // Draft penyelenggara belum perlu dilihat admin.
  List<Map<String, dynamic>> get _eventTampil => _event.where((e) => e['status'] != 'draft').toList();

  List<Map<String, dynamic>> get _eventMenunggu => _event.where((e) => e['status'] == 'pending').toList();

  bool _sudahLewat(Map<String, dynamic> e) {
    final t = DateTime.tryParse('${e['tanggal']}');
    if (t == null) return false;
    final n = DateTime.now();
    return t.isBefore(DateTime(n.year, n.month, n.day));
  }

  String _rupiah(int v) => v == 0 ? 'Rp0' : formatRupiah(v);

  String _tanggalHariIni() {
    final n = DateTime.now();
    return '${_hari[n.weekday - 1]}, ${n.day} ${_bulan[n.month - 1]} ${n.year}';
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<Pengajuan>>(
      valueListenable: daftarPengajuan,
      builder: (context, pengajuan, _) {
        return ValueListenableBuilder<List<PenggunaAdmin>>(
          valueListenable: daftarPengguna,
          builder: (context, pengguna, _) {
            final pengajuanMenunggu = pengajuan.where((p) => p.status == StatusPengajuan.menunggu).toList();
            final eventMenunggu = _eventMenunggu;

            return AdminHalaman(
              children: [
                _sambutan(pengajuanMenunggu.length, eventMenunggu.length),
                if (_galat != null) ...[
                  const SizedBox(height: 16),
                  _kotakGalat(),
                ],
                const SizedBox(height: 16),
                _statistik(pengguna),
                const SizedBox(height: 16),
                LayoutBuilder(
                  builder: (context, c) {
                    if (c.maxWidth >= 1100) {
                      return SizedBox(
                        height: 350,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(flex: 6, child: _grafikGaris(isi: true)),
                            const SizedBox(width: 16),
                            Expanded(flex: 4, child: _grafikDonat()),
                          ],
                        ),
                      );
                    }
                    return Column(children: [_grafikGaris(), const SizedBox(height: 16), _grafikDonat()]);
                  },
                ),
                const SizedBox(height: 16),
                LayoutBuilder(
                  builder: (context, c) {
                    final lebar = c.maxWidth >= 900;
                    final lebarKiri = lebar ? (c.maxWidth - 16) * 5 / 11 : c.maxWidth;
                    final kiri = Column(
                      children: [
                        _perluDitinjau(pengajuanMenunggu, eventMenunggu),
                        const SizedBox(height: 16),
                        _komposisiPengguna(pengguna, samping: lebarKiri - 44 >= 360),
                      ],
                    );
                    final kanan = _eventTerbaru(isi: lebar, lebarPanel: lebar ? (c.maxWidth - 16) * 6 / 11 : c.maxWidth);

                    if (lebar) {
                      // Tinggi dua kolom disamakan: panel event terbaru mengikuti kolom kiri.
                      return IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(flex: 5, child: kiri),
                            const SizedBox(width: 16),
                            Expanded(flex: 6, child: kanan),
                          ],
                        ),
                      );
                    }
                    return Column(children: [kiri, const SizedBox(height: 16), kanan]);
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _kotakGalat() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.dangerSoft,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.cloud_off_rounded, size: 18, color: AppColors.dangerDark),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Data event dan penjualan belum bisa dimuat. $_galat',
              style: TextStyle(fontSize: 13, color: AppColors.dangerDark),
            ),
          ),
          TextButton(onPressed: _muat, child: const Text('Coba lagi')),
        ],
      ),
    );
  }

  // Spanduk sambutan: nama, tanggal, dan satu kalimat tentang yang menunggu keputusan.
  Widget _sambutan(int pengajuan, int event) {
    final nama = AuthService.currentUser?.nama ?? 'Admin';
    final kalimat = <String>[
      if (pengajuan > 0) '$pengajuan pengajuan penyelenggara',
      if (event > 0) '$event event',
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
      decoration: BoxDecoration(
        // Di mode gelap sedikit lebih gelap.
        color: AppPalette.aktif == AppPalette.gelap ? const Color(0xFF1E3A6E) : const Color(0xFF134B94),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Wrap(
        spacing: 16,
        runSpacing: 14,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_tanggalHariIni(), style: TextStyle(fontSize: 13, color: AppColors.biruPucat)),
                const SizedBox(height: 6),
                Text(
                  'Selamat datang, $nama',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(height: 6),
                Text(
                  kalimat.isEmpty && _menungguTinjau
                      ? 'Memuat...'
                      : kalimat.isEmpty
                      ? 'Tidak ada yang menunggu keputusan Anda saat ini.'
                      : '${kalimat.join(' dan ')} menunggu keputusan Anda.',
                  style: TextStyle(fontSize: 14, color: AppColors.biruPucat),
                ),
              ],
            ),
          ),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              if (pengajuan > 0) _tombolSambutan('Tinjau pengajuan', widget.onBukaPengajuan),
              if (event > 0) _tombolSambutan('Tinjau event', widget.onBukaEvent),
            ],
          ),
        ],
      ),
    );
  }

  Widget _tombolSambutan(String label, VoidCallback onTap) {
    return ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: adminNavy,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
    );
  }

  Widget _statistik(List<PenggunaAdmin> pengguna) {
    final r = _ringkasan;
    final tampil = _eventTampil.where((e) => e['status'] == 'published').toList();
    final penyelenggara = pengguna.where((u) => u.peran == 'Penyelenggara').length;
    final tayang = tampil.where((e) => !_sudahLewat(e)).length;

    // Di HP keterangan dipersingkat supaya satu baris dan kartu sebaris sama tinggi.
    List<Widget> buatKartu(bool hp) => <Widget>[
      _KartuStat(
        ringkas: hp,
        ikon: Icons.people_outline_rounded,
        warna: AppColors.primaryBlue,
        label: hp ? 'Pengguna' : 'Total pengguna',
        nilai: pengguna.isEmpty && !_sudahMuat ? '-' : '${pengguna.length}',
        ket: pengguna.isEmpty && !_sudahMuat ? null : '$penyelenggara penyelenggara',
      ),
      _KartuStat(
        ringkas: hp,
        ikon: Icons.event_note_outlined,
        warna: AppColors.ungu,
        label: hp ? 'Event' : 'Total event',
        nilai: _sudahMuat ? '${tampil.length}' : '-',
        ket: _sudahMuat ? '$tayang sedang terbit' : null,
      ),
      _KartuStat(
        ringkas: hp,
        ikon: Icons.confirmation_number_outlined,
        warna: AppColors.success,
        label: 'Tiket terjual',
        nilai: r == null ? '-' : '${r.tiketTerjual}',
        ket: r == null ? null : '${r.pesertaHadir} sudah hadir',
      ),
      _KartuStat(
        ringkas: hp,
        ikon: Icons.payments_outlined,
        warna: AppColors.accentOrange,
        label: hp ? 'Pendapatan' : 'Total pendapatan',
        nilai: r == null ? '-' : _rupiah(r.pendapatan),
        ket: r == null
            ? null
            : (r.menungguPembayaran > 0
                ? (hp ? '${r.menungguPembayaran} belum dibayar' : '${r.menungguPembayaran} menunggu pembayaran')
                : (hp ? 'dari tiket lunas' : 'dari tiket yang sudah dibayar')),
      ),
    ];

    return LayoutBuilder(
      builder: (context, c) {
        final kolom = c.maxWidth >= 1000 ? 4 : 2;
        final jarak = c.maxWidth < 480 ? 12.0 : 16.0;
        final lebar = (c.maxWidth - jarak * (kolom - 1)) / kolom;
        final hp = c.maxWidth < 480;
        final kartu = buatKartu(hp);

        // Dua kolom di layar kecil: tiap baris disamakan tingginya.
        if (hp) {
          return Column(
            children: [
              for (var i = 0; i < kartu.length; i += 2) ...[
                if (i > 0) SizedBox(height: jarak),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: kartu[i]),
                      SizedBox(width: jarak),
                      Expanded(child: i + 1 < kartu.length ? kartu[i + 1] : const SizedBox()),
                    ],
                  ),
                ),
              ],
            ],
          );
        }

        return Wrap(
          spacing: jarak,
          runSpacing: jarak,
          children: [for (final k in kartu) SizedBox(width: lebar, child: k)],
        );
      },
    );
  }

  Widget _kepala(String judul, String sub) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: adminGaris))),
      child: Row(
        children: [
          Expanded(
            child: Text(judul, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textDark)),
          ),
          Text(sub, style: TextStyle(fontSize: 13, color: adminAbu)),
        ],
      ),
    );
  }

  Widget _barisTinjau({required Widget depan, required String judul, required String ket, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.warningSoft.withValues(alpha: 0.5),
          border: Border(
            left: BorderSide(color: AppColors.accentOrange, width: 3),
            bottom: BorderSide(color: adminGaris),
          ),
        ),
        child: Row(
          children: [
            depan,
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    judul,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textDark),
                  ),
                  Text(ket, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: adminAbu)),
                ],
              ),
            ),
            const SizedBox(width: 10),
            AdminTombolAksi(label: 'Tinjau', jenis: AdminAksi.detail, onTap: onTap),
          ],
        ),
      ),
    );
  }

  Widget _barisLainnya(String teks, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Row(
          children: [
            Text(
              'Dan $teks',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.primaryBlue),
            ),
            const SizedBox(width: 4),
            Icon(Icons.chevron_right_rounded, size: 16, color: AppColors.primaryBlue),
          ],
        ),
      ),
    );
  }

  // Pengajuan penyelenggara dan event yang menunggu keputusan admin.
  Widget _perluDitinjau(List<Pengajuan> pengajuan, List<Map<String, dynamic>> event) {
    final total = pengajuan.length + event.length;

    return AdminPanel(
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _kepala('Perlu ditinjau', total > 0 ? '$total menunggu keputusan' : (_menungguTinjau ? 'Memuat...' : 'Semua sudah ditinjau')),
            if (total == 0)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 36),
                child: Column(
                  children: [
                    if (_menungguTinjau)
                      const SizedBox(
                        width: 40,
                        height: 40,
                        child: Center(child: SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 2.5))),
                      )
                    else
                      Icon(Icons.check_circle_outline_rounded, size: 40, color: AppColors.success),
                    const SizedBox(height: 8),
                    Text(
                      _menungguTinjau ? 'Memuat...' : 'Tidak ada yang perlu ditindaklanjuti',
                      style: TextStyle(fontSize: 13, color: adminAbu),
                    ),
                  ],
                ),
              )
            else ...[
              for (final p in pengajuan.take(3))
                _barisTinjau(
                  depan: AdminAvatar(nama: p.nama, radius: 18),
                  judul: p.nama,
                  ket: 'Ingin jadi penyelenggara, ${p.organisasi}',
                  onTap: widget.onBukaPengajuan,
                ),
              for (final e in event.take(3))
                _barisTinjau(
                  // Sama seperti daftar event lain: banner event, atau ikon kategorinya bila belum ada banner.
                  depan: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: EventImage(
                      url: e['banner'] as String?,
                      kategori: e['kategori'] as String?,
                      width: 36,
                      height: 36,
                    ),
                  ),
                  judul: '${e['judul']}',
                  ket: 'Event baru dari ${(e['organizer'] is Map ? e['organizer']['nama'] : null) ?? '-'}',
                  onTap: widget.onBukaEvent,
                ),
              // Yang tidak muat di daftar ditunjukkan jumlahnya, dan bisa dibuka lewat halaman masing-masing.
              if (pengajuan.length > 3)
                _barisLainnya('${pengajuan.length - 3} pengajuan lainnya', widget.onBukaPengajuan),
              if (event.length > 3) _barisLainnya('${event.length - 3} event lainnya', widget.onBukaEvent),
            ],
          ],
        ),
      ),
    );
  }

  // Komposisi akun per peran: donat di kiri, legenda beserta ikon peran di kanan.
  Widget _komposisiPengguna(List<PenggunaAdmin> pengguna, {required bool samping}) {
    final peran = <(String, Color, IconData)>[
      ('Mahasiswa', AppColors.primaryBlue, Icons.school_outlined),
      ('Penyelenggara', AppColors.ungu, Icons.campaign_outlined),
      ('Panitia', AppColors.tosca, Icons.qr_code_scanner_rounded),
      ('Admin', AppColors.textMuted, Icons.admin_panel_settings_outlined),
    ];
    final total = pengguna.length;
    final jumlah = [for (final p in peran) pengguna.where((u) => u.peran == p.$1).length];

    return AdminPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _kepalaGrafik(Icons.groups_outlined, AppColors.primaryBlue, 'Pengguna per Peran', total == 0 && _menunggu ? 'Memuat...' : '$total akun terdaftar'),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
            child: _DonatPanel(
              nilai: [for (final n in jumlah) n.toDouble()],
              warna: [for (final p in peran) p.$2],
              label: [for (final p in peran) p.$1],
              satuan: 'akun',
              samping: samping,
              legenda: (sorot, ubah) => Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < peran.length; i++)
                    _BarisLegenda(
                      aktif: sorot == i,
                      warna: peran[i].$2,
                      onSorot: (v) => ubah(v ? i : null),
                      isi: Row(
                        children: [
                          Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: peran[i].$2.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(peran[i].$3, size: 16, color: peran[i].$2),
                          ),
                          const SizedBox(width: 10),
                          Expanded(child: Text(peran[i].$1, style: TextStyle(fontSize: 13, color: AppColors.textDark))),
                          const SizedBox(width: 8),
                          Text(
                            '${jumlah[i]} (${(total == 0 ? 0 : jumlah[i] * 100 / total).toStringAsFixed(1)}%)',
                            style: TextStyle(fontSize: 13, color: adminAbu),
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
    );
  }

  Widget _kepalaGrafik(IconData ikon, Color warna, String judul, String sub) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 0),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: warna.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
            child: Icon(ikon, size: 20, color: warna),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(judul, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textDark)),
                Text(sub, style: TextStyle(fontSize: 13, color: adminAbu)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Grafik tiket terbayar per bulan, 12 bulan terakhir. isi: tinggi mengikuti panel.
  Widget _grafikGaris({bool isi = false}) {
    final r = _ringkasan;
    final tren = r?.tren ?? const <TrenBulan>[];
    final tiket = [for (final t in tren) t.tiket.toDouble()];
    final totalTiket = tren.fold<int>(0, (a, t) => a + t.tiket);
    final totalUang = tren.fold<int>(0, (a, t) => a + t.pendapatan);

    Widget chip(String teks, Color warna) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(color: warna.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(99)),
          child: Text(teks, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: warna)),
        );

    final Widget area;
    if (r == null) {
      area = Center(
        child: _ringkasanGagal
            ? Text('Data penjualan belum bisa dimuat.', style: TextStyle(fontSize: 13, color: adminAbu))
            : const SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 2.5)),
      );
    } else {
      area = Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
        child: _GrafikGarisInteraktif(
          label: [for (final t in tren) _bulanPendek[t.bulan - 1]],
          tahun: [for (final t in tren) t.tahun],
          seri: [tiket],
          warna: [AppColors.primaryBlue],
          garis: adminGaris,
          teks: adminAbu,
          isiTitik: AppColors.surface,
          keterangan: [
            for (final t in tren) '${_bulanPendek[t.bulan - 1]} ${t.tahun}: ${t.tiket} tiket · ${_rupiah(t.pendapatan)}',
          ],
        ),
      );
    }

    return AdminPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _kepalaGrafik(Icons.show_chart_rounded, AppColors.primaryBlue, 'Penjualan Tiket per Bulan',
              'Tiket berbayar dari semua event, per bulan pembelian'),
          if (r != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 14, 22, 0),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  chip('$totalTiket tiket', AppColors.primaryBlue),
                  chip(_rupiah(totalUang), AppColors.accentOrange),
                ],
              ),
            ),
          if (isi) Expanded(child: area) else SizedBox(height: 270, child: area),
        ],
      ),
    );
  }

  Widget _grafikDonat() {
    final jumlah = <String, int>{};
    for (final e in _eventTampil.where((e) => e['status'] == 'published')) {
      final k = '${e['kategori'] ?? 'Lainnya'}';
      jumlah[k] = (jumlah[k] ?? 0) + 1;
    }
    final kunci = jumlah.keys.toList()..sort((a, b) => jumlah[b]!.compareTo(jumlah[a]!));
    final total = jumlah.values.fold<int>(0, (a, b) => a + b);

    // Paling banyak 5 irisan: kalau kategorinya lebih, yang terkecil digabung menjadi "Lainnya".
    const maksIrisan = 5;
    if (kunci.length > maksIrisan) {
      final sisa = kunci.sublist(maksIrisan - 1);
      final gabungan = sisa.fold<int>(0, (a, k) => a + jumlah[k]!);
      kunci.removeRange(maksIrisan - 1, kunci.length);
      for (final k in sisa) {
        jumlah.remove(k);
      }
      jumlah['Lainnya'] = gabungan;
      kunci.add('Lainnya');
    }

    Color warna(String k) => k == 'Lainnya' ? AppColors.textMuted : AppColors.warnaKategori(k);

    return AdminPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _kepalaGrafik(Icons.donut_large_rounded, AppColors.ungu, 'Event per Kategori',
              'Persentase event yang sedang terbit'),
          if (!_sudahMuat && _galat == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 70),
              child: Center(child: SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 2.5))),
            )
          else if (total == 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 70),
              child: Center(child: Text('Belum ada data', style: TextStyle(fontSize: 13, color: adminAbu))),
            )
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
              child: _DonatPanel(
                nilai: [for (final k in kunci) jumlah[k]!.toDouble()],
                warna: [for (final k in kunci) warna(k)],
                label: kunci,
                satuan: 'event',
                legenda: (sorot, ubah) => Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < kunci.length; i++)
                      _BarisLegenda(
                        aktif: sorot == i,
                        warna: warna(kunci[i]),
                        onSorot: (v) => ubah(v ? i : null),
                        isi: Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(color: warna(kunci[i]), shape: BoxShape.circle),
                            ),
                            const SizedBox(width: 10),
                            Expanded(child: Text(kunci[i], style: TextStyle(fontSize: 13, color: AppColors.textDark))),
                            const SizedBox(width: 8),
                            Text(
                              '${jumlah[kunci[i]]} (${(jumlah[kunci[i]]! * 100 / total).toStringAsFixed(1)}%)',
                              style: TextStyle(fontSize: 13, color: adminAbu),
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
    );
  }

  AdminBadge _badgeEvent(Map<String, dynamic> e) {
    switch (e['status']) {
      case 'pending':
        return AdminBadge.kuning('Menunggu');
      case 'rejected':
        return AdminBadge.merah('Ditolak');
      case 'cancelled':
        return AdminBadge.abu('Dibatalkan');
      default:
        return _sudahLewat(e) ? AdminBadge.abu('Selesai') : AdminBadge.hijau('Terbit');
    }
  }

  // isi = true: panel mengikuti tinggi kolom di sebelahnya, tautan di bawah tetap di dasar panel.
  Widget _eventTerbaru({bool isi = false, required double lebarPanel}) {
    final daftar = _eventTampil.take(5).toList();

    return AdminPanel(
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _kepala(
              'Event terbaru',
              _menunggu
                  ? 'Memuat...'
                  : _eventTampil.length > daftar.length
                  ? '${daftar.length} dari ${_eventTampil.length} event'
                  : '${_eventTampil.length} event',
            ),
            if (_memuat && _event.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 2.5))),
              )
            else if (daftar.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Center(child: Text('Belum ada event', style: TextStyle(fontSize: 13, color: adminAbu))),
              )
            else
              for (var i = 0; i < daftar.length; i++) _barisEvent(daftar[i], akhir: i == daftar.length - 1, sempit: lebarPanel - 40 < 440),
            if (isi) const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8),
              alignment: Alignment.center,
              decoration: BoxDecoration(border: Border(top: BorderSide(color: adminGaris))),
              child: InkWell(
                onTap: widget.onBukaEvent,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  child: Text(
                    'Lihat semua event',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.primaryBlue),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _barisEvent(Map<String, dynamic> e, {required bool akhir, required bool sempit}) {
    final kuota = (e['kuota'] as num?)?.toInt() ?? 0;
    final terjual = (e['kuota_terjual'] as num?)?.toInt() ?? 0;
    final tgl = DateTime.tryParse('${e['tanggal']}');
    final penyelenggara = (e['organizer'] is Map ? e['organizer']['nama'] : null) ?? '-';

    return InkWell(
      onTap: widget.onBukaEvent,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(border: akhir ? null : Border(bottom: BorderSide(color: adminGaris))),
        child: Builder(
          builder: (context) {
            final gambar = ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: EventImage(
                url: e['banner_url'] as String?,
                kategori: e['kategori'] as String?,
                width: 46,
                height: 46,
              ),
            );
            final judul = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${e['judul']}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textDark),
                ),
                const SizedBox(height: 2),
                Text(
                  '$penyelenggara, ${tgl == null ? '-' : adminTanggalPendek(tgl)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: adminAbu),
                ),
              ],
            );
            final teksKuota = Text(
              '$terjual / $kuota',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textDark),
            );
            final garisKuota = ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: kuota == 0 ? 0 : (terjual / kuota).clamp(0.0, 1.0),
                minHeight: 5,
                color: AppColors.primaryBlue,
                backgroundColor: AppColors.surfaceMuted,
              ),
            );

            // Layar sempit: nama event di atas, kuota dan status di bawahnya, supaya nama tidak terpotong pendek.
            if (sempit) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  gambar,
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        judul,
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            teksKuota,
                            const SizedBox(width: 10),
                            Expanded(child: garisKuota),
                            const SizedBox(width: 10),
                            _badgeEvent(e),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }

            return Row(
              children: [
                gambar,
                const SizedBox(width: 12),
                Expanded(child: judul),
                const SizedBox(width: 12),
                SizedBox(
                  width: 84,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [teksKuota, const SizedBox(height: 5), garisKuota],
                  ),
                ),
                const SizedBox(width: 14),
                _badgeEvent(e),
              ],
            );
          },
        ),
      ),
    );
  }
}

// Tiap seri diskalakan sendiri supaya bentuknya tetap terlihat.
class _GrafikGaris extends CustomPainter {
  final List<String> label;
  final List<int> tahun;
  final List<List<double>> seri;
  final List<Color> warna;
  final Color garis;
  final Color teks;
  final Color isiTitik;
  final double progres; // 0..1: seberapa jauh garis sudah tergambar (animasi saat dibuka)
  final int? sorot;

  _GrafikGaris({
    required this.label,
    required this.tahun,
    required this.seri,
    required this.warna,
    required this.garis,
    required this.teks,
    required this.isiTitik,
    this.progres = 1,
    this.sorot,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const kiri = 8.0, kanan = 8.0, atas = 26.0, bawah = 40.0;
    final w = size.width - kiri - kanan;
    final h = size.height - atas - bawah;
    final n = label.length;
    final jarak = n > 1 ? w / (n - 1) : w;

    final pGaris = Paint()
      ..color = garis
      ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final y = atas + h * i / 4;
      canvas.drawLine(Offset(kiri, y), Offset(size.width - kanan, y), pGaris);
    }

    void tulis(String t, Offset pusat, {Color? warnaTeks, FontWeight tebal = FontWeight.w400, double ukuran = 11.5}) {
      final tp = TextPainter(
        text: TextSpan(text: t, style: TextStyle(fontSize: ukuran, fontWeight: tebal, color: warnaTeks ?? teks)),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(pusat.dx - tp.width / 2, pusat.dy - tp.height / 2));
    }

    // Kalau sempit, tahun hanya di awal dan tiap Januari.
    final penuh = jarak >= 62;
    for (var i = 0; i < n; i++) {
      final pusat = Offset(kiri + jarak * i, size.height - bawah / 2 + 4);
      if (penuh) {
        tulis('${label[i]} ${tahun[i]}', pusat);
      } else {
        // Sempit: bulan di atas, tahun kecil di bawahnya, pada setiap bulan.
        final tp = TextPainter(
          text: TextSpan(
            style: TextStyle(fontSize: 11, color: teks),
            children: [
              TextSpan(text: label[i]),
              TextSpan(text: '\n${tahun[i]}', style: const TextStyle(fontSize: 9)),
            ],
          ),
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(pusat.dx - tp.width / 2, pusat.dy - tp.height / 2));
      }
    }

    if (sorot != null && sorot! < n && seri.isNotEmpty) {
      final x = kiri + jarak * sorot!;
      canvas.drawLine(
        Offset(x, atas - 6),
        Offset(x, atas + h),
        Paint()
          ..color = warna.first.withValues(alpha: 0.35)
          ..strokeWidth = 1.2,
      );
    }

    // Garis tumbuh dari kiri ke kanan: yang tergambar hanya sampai batasX.
    final batasX = progres >= 1 ? size.width : kiri + w * progres;

    for (var s = 0; s < seri.length; s++) {
      final data = seri[s];
      final maks = data.fold<double>(0, (a, b) => a > b ? a : b);
      final skala = maks == 0 ? 1.0 : maks;
      final titik = [
        for (var i = 0; i < n; i++) Offset(kiri + jarak * i, atas + h - (data[i] / skala) * h * 0.9),
      ];

      final jalur = Path()..moveTo(titik.first.dx, titik.first.dy);
      for (var i = 1; i < titik.length; i++) {
        final a = titik[i - 1], b = titik[i];
        final tengah = (a.dx + b.dx) / 2;
        jalur.cubicTo(tengah, a.dy, tengah, b.dy, b.dx, b.dy);
      }

      final area = Path.from(jalur)
        ..lineTo(titik.last.dx, atas + h)
        ..lineTo(titik.first.dx, atas + h)
        ..close();
      canvas.save();
      canvas.clipRect(Rect.fromLTRB(0, 0, batasX, size.height));
      canvas.drawPath(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [warna[s].withValues(alpha: 0.22), warna[s].withValues(alpha: 0.0)],
          ).createShader(Rect.fromLTWH(0, atas, size.width, h)),
      );

      canvas.drawPath(
        jalur,
        Paint()
          ..color = warna[s]
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round,
      );
      canvas.restore();

      for (var i = 0; i < n; i++) {
        if (titik[i].dx > batasX + 0.5) continue;
        final jari = sorot == i ? 7.0 : 5.0;
        canvas.drawCircle(titik[i], jari, Paint()..color = isiTitik);
        canvas.drawCircle(
          titik[i],
          jari,
          Paint()
            ..color = warna[s]
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2,
        );
        if (data[i] > 0) {
          tulis(
            data[i].toInt().toString(),
            Offset(titik[i].dx, titik[i].dy - (s == 0 ? 15 : 15)),
            warnaTeks: warna[s],
            tebal: FontWeight.w700,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _GrafikGaris old) =>
      old.seri != seri ||
      old.label != label ||
      old.tahun != tahun ||
      old.isiTitik != isiTitik ||
      old.garis != garis ||
      old.progres != progres ||
      old.sorot != sorot;
}

// Kartu ringkasan: garis warna di atas, angka besar, ikon di kanan, dan keterangan dalam chip.
class _KartuStat extends StatelessWidget {
  final IconData ikon;
  final Color warna;
  final String label;
  final String nilai;
  final String? ket;
  final bool ringkas; // layar HP: jarak dan ikon lebih kecil, keterangan satu baris

  const _KartuStat({
    required this.ikon,
    required this.warna,
    required this.label,
    required this.nilai,
    this.ket,
    this.ringkas = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: adminKartuDekor(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(height: 3, color: warna),
          Padding(
            padding: ringkas ? const EdgeInsets.fromLTRB(14, 12, 12, 14) : const EdgeInsets.fromLTRB(20, 16, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      // Satu baris; di kartu yang sempit teks mengecil, tidak pecah di tengah kata.
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(label, maxLines: 1, softWrap: false, style: TextStyle(fontSize: 13, color: adminAbu)),
                      ),
                    ),
                    Container(
                      width: ringkas ? 36 : 42,
                      height: ringkas ? 36 : 42,
                      decoration: BoxDecoration(color: warna.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
                      child: Icon(ikon, size: ringkas ? 20 : 22, color: warna),
                    ),
                  ],
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(nilai, maxLines: 1, softWrap: false, style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: warna)),
                ),
                const SizedBox(height: 10),
                // Tanpa keterangan (saat memuat) ruangnya tetap disisakan supaya tinggi semua kartu sama.
                if (ket == null)
                  const SizedBox(height: 25)
                else
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: warna.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(99)),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(ket!, maxLines: 1, softWrap: false, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: warna)),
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

// Tooltip di Overlay supaya tidak tertutup widget lain.
class _TipMelayang {
  OverlayEntry? _entry;
  Offset _kursor = Offset.zero;
  Widget Function()? _isi;

  void tampil(BuildContext context, Offset kursor, Widget Function() isi) {
    _kursor = kursor;
    _isi = isi;
    if (_entry != null) {
      _entry!.markNeedsBuild();
      return;
    }
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    _entry = OverlayEntry(
      builder: (_) => Positioned.fill(
        child: IgnorePointer(
          child: CustomSingleChildLayout(
            delegate: _LetakTip(_kursor),
            child: Material(type: MaterialType.transparency, child: _isi!()),
          ),
        ),
      ),
    );
    overlay.insert(_entry!);
  }

  void tutup() {
    _entry?.remove();
    _entry = null;
  }
}

Widget _gelembungTip(Color warna, String teks) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(
      color: const Color(0xEB111827),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: const Color(0x33FFFFFF)),
      boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 10, offset: Offset(0, 3))],
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: warna,
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: Colors.white, width: 1.2),
          ),
        ),
        const SizedBox(width: 8),
        Text(teks, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Colors.white)),
      ],
    ),
  );
}

// Lama animasi saat grafik pertama kali tampil; nol kalau pengguna mematikan animasi di perangkatnya.
Duration _lamaAnimasiGrafik(BuildContext context) =>
    MediaQuery.of(context).disableAnimations ? Duration.zero : const Duration(milliseconds: 900);

// Animasi hanya sekali, saat pertama tampil.
class _GrafikGarisInteraktif extends StatefulWidget {
  final List<String> label;
  final List<int> tahun;
  final List<List<double>> seri;
  final List<Color> warna;
  final Color garis;
  final Color teks;
  final Color isiTitik;
  final List<String> keterangan;

  const _GrafikGarisInteraktif({
    required this.label,
    required this.tahun,
    required this.seri,
    required this.warna,
    required this.garis,
    required this.teks,
    required this.isiTitik,
    required this.keterangan,
  });

  @override
  State<_GrafikGarisInteraktif> createState() => _GrafikGarisInteraktifState();
}

class _GrafikGarisInteraktifState extends State<_GrafikGarisInteraktif> {
  final _tip = _TipMelayang();
  int? _sorot;

  @override
  void dispose() {
    _tip.tutup();
    super.dispose();
  }

  // Nomor titik terdekat di posisi [p], atau null kalau kursor di luar area grafik.
  int? _titikDi(Offset p, Size size) {
    const kiri = 8.0, kanan = 8.0, atas = 26.0, bawah = 40.0;
    final n = widget.label.length;
    if (n == 0) return null;
    final w = size.width - kiri - kanan;
    final h = size.height - atas - bawah;
    if (p.dx < 0 || p.dx > size.width || p.dy < atas - 24 || p.dy > atas + h + 14) return null;
    final jarak = n > 1 ? w / (n - 1) : w;
    return ((p.dx - kiri) / jarak).round().clamp(0, n - 1);
  }

  void _atur(int? i, Offset kursor) {
    if (i != _sorot) setState(() => _sorot = i);
    if (i == null || i >= widget.keterangan.length) {
      _tip.tutup();
    } else {
      _tip.tampil(context, kursor, () => _gelembungTip(widget.warna.first, widget.keterangan[i]));
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final ukuran = c.biggest;
        return TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: 1),
          duration: _lamaAnimasiGrafik(context),
          curve: Curves.easeOutCubic,
          builder: (context, t, _) => MouseRegion(
            onHover: (e) => _atur(_titikDi(e.localPosition, ukuran), e.position),
            onExit: (_) => _atur(null, Offset.zero),
            child: CustomPaint(
              size: Size.infinite,
              painter: _GrafikGaris(
                label: widget.label,
                tahun: widget.tahun,
                seri: widget.seri,
                warna: widget.warna,
                garis: widget.garis,
                teks: widget.teks,
                isiTitik: widget.isiTitik,
                progres: t,
                sorot: _sorot,
              ),
            ),
          ),
        );
      },
    );
  }
}

// Donat dengan sorot irisan, tooltip, dan legenda yang saling terhubung.
class _DonatPanel extends StatefulWidget {
  final List<double> nilai;
  final List<Color> warna;
  final List<String> label;
  final String satuan;
  final bool? samping; // kosong: ditentukan lebar yang tersedia
  final Widget Function(int? sorot, ValueChanged<int?> ubah) legenda;

  const _DonatPanel({
    required this.nilai,
    required this.warna,
    required this.label,
    required this.satuan,
    required this.legenda,
    this.samping,
  });

  @override
  State<_DonatPanel> createState() => _DonatPanelState();
}

class _DonatPanelState extends State<_DonatPanel> {
  static const _ukuran = 170.0;
  final _tip = _TipMelayang();
  int? _sorot;

  void _ubah(int? i) {
    if (i != _sorot) setState(() => _sorot = i);
  }

  @override
  void dispose() {
    _tip.tutup();
    super.dispose();
  }

  // Nomor irisan di titik [p] (koordinat lokal donat), atau null kalau di luar cincin.
  int? _irisanDi(Offset p) {
    final total = widget.nilai.fold<double>(0, (a, b) => a + b);
    if (total == 0) return null;
    const pusat = _ukuran / 2;
    final dx = p.dx - pusat;
    final dy = p.dy - pusat;
    final jarak = math.sqrt(dx * dx + dy * dy);
    final tengah = pusat - (_GrafikDonat.tebal + _GrafikDonat.tambah) / 2;
    if (jarak < tengah - _GrafikDonat.tebal / 2 - 2 || jarak > pusat) return null;

    var sudut = math.atan2(dy, dx) + math.pi / 2;
    if (sudut < 0) sudut += 2 * math.pi;
    var batas = 0.0;
    for (var i = 0; i < widget.nilai.length; i++) {
      batas += widget.nilai[i] / total * 2 * math.pi;
      if (sudut <= batas) return widget.nilai[i] > 0 ? i : null;
    }
    return null;
  }

  void _sorotDonat(Offset lokal, Offset global) {
    final i = _irisanDi(lokal);
    _ubah(i);
    if (i == null) {
      _tip.tutup();
      return;
    }
    final total = widget.nilai.fold<double>(0, (a, b) => a + b);
    final n = widget.nilai[i];
    final persen = total == 0 ? 0 : n * 100 / total;
    _tip.tampil(
      context,
      global,
      () => _gelembungTip(widget.warna[i], '${widget.label[i]}: ${n.round()} (${persen.toStringAsFixed(1)}%)'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.nilai.fold<double>(0, (a, b) => a + b);
    final s = (_sorot != null && _sorot! < widget.nilai.length) ? _sorot : null;

    final tengah = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('${total.round()}', style: AppText.heading),
        Text(widget.satuan, style: TextStyle(fontSize: 12, color: adminAbu)),
      ],
    );

    final donat = MouseRegion(
      onHover: (e) => _sorotDonat(e.localPosition, e.position),
      onExit: (_) {
        _tip.tutup();
        _ubah(null);
      },
      child: SizedBox(
        width: _ukuran,
        height: _ukuran,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: 1),
          duration: _lamaAnimasiGrafik(context),
          curve: Curves.easeOutCubic,
          builder: (context, t, child) => CustomPaint(
            painter: _GrafikDonat(nilai: widget.nilai, warna: widget.warna, sorot: s, progres: t),
            child: child,
          ),
          child: Center(child: tengah),
        ),
      ),
    );

    final legenda = widget.legenda(s, _ubah);

    Widget susun(bool samping) => samping
        ? Row(
            children: [
              donat,
              const SizedBox(width: 22),
              Expanded(child: legenda),
            ],
          )
        : Column(children: [donat, const SizedBox(height: 16), legenda]);

    final tetap = widget.samping;
    if (tetap != null) return susun(tetap);
    return LayoutBuilder(builder: (context, c) => susun(c.maxWidth >= 360));
  }
}

// Letak tooltip: di atas kanan kursor, pindah ke sisi lain kalau akan keluar layar.
class _LetakTip extends SingleChildLayoutDelegate {
  final Offset kursor;
  const _LetakTip(this.kursor);

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) => constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size child) {
    var x = kursor.dx + 14;
    if (x + child.width > size.width - 8) x = kursor.dx - 14 - child.width;
    var y = kursor.dy - child.height - 12;
    if (y < 8) y = kursor.dy + 18;
    final maksX = math.max(8.0, size.width - child.width - 8);
    return Offset(x.clamp(8.0, maksX).toDouble(), y);
  }

  @override
  bool shouldRelayout(_LetakTip old) => old.kursor != kursor;
}

class _BarisLegenda extends StatelessWidget {
  final Widget isi;
  final bool aktif;
  final Color warna;
  final ValueChanged<bool> onSorot;

  const _BarisLegenda({required this.isi, required this.aktif, required this.warna, required this.onSorot});

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => onSorot(true),
      onExit: (_) => onSorot(false),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 2),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        decoration: BoxDecoration(
          color: aktif ? warna.withValues(alpha: 0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: isi,
      ),
    );
  }
}

class _GrafikDonat extends CustomPainter {
  static const tebal = 26.0;
  static const tambah = 6.0;

  final List<double> nilai;
  final List<Color> warna;
  final int? sorot;
  final double progres; // 0..1: seberapa banyak lingkaran sudah terisi (animasi saat dibuka)

  _GrafikDonat({required this.nilai, required this.warna, this.sorot, this.progres = 1});

  @override
  void paint(Canvas canvas, Size size) {
    final total = nilai.fold<double>(0, (a, b) => a + b);
    if (total == 0) return;
    const penuh = 2 * 3.14159265;
    const sisi = (tebal + tambah) / 2;
    final kotak = Rect.fromLTWH(sisi, sisi, size.width - tebal - tambah, size.height - tebal - tambah);
    final celah = nilai.length > 1 ? 0.04 : 0.0;
    final batas = penuh * progres; // sudut terjauh yang sudah boleh tergambar
    var mulai = 0.0;

    for (var i = 0; i < nilai.length; i++) {
      final sapu = nilai[i] / total * penuh;
      final akhir = mulai + sapu < batas ? mulai + sapu : batas;
      final panjang = akhir - mulai - celah;
      if (panjang > 0) {
        final aktif = sorot == i;
        canvas.drawArc(
          kotak,
          -3.14159265 / 2 + mulai + celah / 2,
          panjang,
          false,
          Paint()
            ..color = (sorot == null || aktif) ? warna[i] : warna[i].withValues(alpha: 0.35)
            ..style = PaintingStyle.stroke
            ..strokeWidth = aktif ? tebal + tambah : tebal,
        );
      }
      mulai += sapu;
    }
  }

  @override
  bool shouldRepaint(covariant _GrafikDonat old) =>
      old.nilai != nilai || old.sorot != sorot || old.warna != warna || old.progres != progres;
}