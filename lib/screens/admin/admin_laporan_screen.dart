import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../../models/event_model.dart' show formatTanggal;
import '../../models/laporan_admin_model.dart';
import '../../services/laporan_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_text.dart';
import '../../utils/event_categories.dart';
import '../../utils/laporan_pdf.dart';
import '../../utils/laporan_xlsx.dart';
import '../../utils/unduh_file.dart';
import 'admin_widgets.dart';

// Laporan per event, bisa difilter lalu diunduh PDF atau Excel.
class AdminLaporanScreen extends StatefulWidget {
  const AdminLaporanScreen({super.key});

  @override
  State<AdminLaporanScreen> createState() => _AdminLaporanScreenState();
}

class _AdminLaporanScreenState extends State<AdminLaporanScreen> {
  static const _semuaKategori = 'Semua kategori';

  DateTime? _dari;
  DateTime? _sampai;
  String _kategori = _semuaKategori;

  LaporanAdmin? _data;
  bool _memuat = true;
  String? _galat;

  int _hal = 0;
  int _perHal = 10;
  int? _urut; // nomor kolom yang dipakai untuk mengurutkan
  bool _naik = true;

  Timer? _segarOtomatis;

  List<String> get _opsiKategori => [_semuaKategori, ...eventCategoryNames];

  @override
  void initState() {
    super.initState();
    daftarKategori.addListener(_kategoriBerubah);
    _muat();
    _segarOtomatis = Timer.periodic(const Duration(seconds: 30), (_) => _muat(diam: true));
  }

  // Filter kategori ikut daftar terbaru; kalau pilihannya sudah dihapus, kembali ke semua kategori.
  void _kategoriBerubah() {
    if (!mounted) return;
    setState(() {
      if (!_opsiKategori.contains(_kategori)) _kategori = _semuaKategori;
    });
  }

  @override
  void dispose() {
    daftarKategori.removeListener(_kategoriBerubah);
    _segarOtomatis?.cancel();
    super.dispose();
  }

  Future<void> _muat({bool diam = false}) async {
    if (!diam && mounted) setState(() => _memuat = _data == null);

    try {
      final hasil = await LaporanService.admin(
        dari: _dari,
        sampai: _sampai,
        kategori: _kategori == _semuaKategori ? null : _kategori,
      );
      if (!mounted) return;
      setState(() {
        _data = hasil;
        _galat = null;
        _memuat = false;
      });
    } catch (e) {
      if (diam || !mounted) return;
      setState(() {
        _galat = '$e';
        _memuat = false;
      });
    }
  }

  Future<void> _pilihTanggal({required bool awal}) async {
    final sekarang = DateTime.now();
    final dipilih = await showDatePicker(
      context: context,
      initialDate: (awal ? _dari : _sampai) ?? sekarang,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (dipilih == null || !mounted) return;

    final dari = awal ? dipilih : _dari;
    final sampai = awal ? _sampai : dipilih;
    if (dari != null && sampai != null && sampai.isBefore(dari)) {
      adminPesan(context, 'Tanggal akhir tidak boleh sebelum tanggal awal', galat: true);
      return;
    }

    setState(() {
      _dari = dari;
      _sampai = sampai;
      _hal = 0;
    });
    _muat();
  }

  void _reset() {
    setState(() {
      _dari = null;
      _sampai = null;
      _kategori = _semuaKategori;
      _urut = null;
      _naik = true;
      _hal = 0;
    });
    _muat();
  }

  void _klikUrut(int i) {
    setState(() {
      if (_urut == i) {
        // naik, turun, lalu kembali semula
        if (_naik) {
          _naik = false;
        } else {
          _urut = null;
          _naik = true;
        }
      } else {
        _urut = i;
        _naik = true;
      }
      _hal = 0;
    });
  }

  List<LaporanBaris> _urutkan(List<LaporanBaris> daftar) {
    final hasil = [...daftar];
    final u = _urut;
    if (u == null) return hasil;

    int banding(LaporanBaris a, LaporanBaris b) {
      switch (u) {
        case 1:
          return a.judul.toLowerCase().compareTo(b.judul.toLowerCase());
        case 2:
          return (a.tanggal ?? DateTime(1970)).compareTo(b.tanggal ?? DateTime(1970));
        case 4:
          return a.tiketTerjual.compareTo(b.tiketTerjual);
        case 5:
          return a.hadir.compareTo(b.hadir);
        case 6:
          return a.pendapatan.compareTo(b.pendapatan);
        default:
          return 0;
      }
    }

    hasil.sort((a, b) => _naik ? banding(a, b) : banding(b, a));
    return hasil;
  }

  String _tglCsv(DateTime? d) =>
      d == null ? '' : '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String get _waktuCetak {
    final n = DateTime.now();
    String d(int x) => x.toString().padLeft(2, '0');
    return '${d(n.day)}/${d(n.month)}/${n.year} ${d(n.hour)}:${d(n.minute)}';
  }

  // Status yang sama dipakai di tabel layar, PDF, dan Excel.
  String _statusTeks(LaporanBaris r) =>
      r.dibatalkan ? 'Dibatalkan' : (adminEventSudahLewat(r.tanggal) ? 'Selesai' : 'Terbit');

  // Logo lengkap (ikon dan tulisan EventIn), sama dengan yang dipakai di halaman login admin.
  Future<Uint8List> _bacaLogo() async => (await rootBundle.load('assets/images/logo.png')).buffer.asUint8List();

  Future<void> _ekspor(List<LaporanBaris> daftar, LaporanTotal total) async {
    try {
      final isi = buatXlsxLaporan(
        baris: daftar,
        total: total,
        periode: _teksPeriode,
        kategori: _kategori,
        dicetak: _waktuCetak,
        statusTeks: _statusTeks,
        logo: await _bacaLogo(),
      );
      final nama = _namaFile('xlsx');
      final berhasil = await unduhBytes(
        nama,
        isi,
        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      );
      if (!mounted) return;
      adminPesan(context, berhasil ? 'Laporan diunduh sebagai $nama' : 'Ekspor Excel hanya tersedia di web admin', galat: !berhasil);
    } catch (_) {
      if (!mounted) return;
      adminPesan(context, 'Excel belum bisa dibuat. Coba lagi.', galat: true);
    }
  }

  // Nol tetap ditulis Rp0 (bukan "Gratis") karena ini laporan pendapatan.
  String _rupiah(int nilai) {
    final angka = nilai.abs().toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');
    return '${nilai < 0 ? '-' : ''}Rp$angka';
  }

  String _namaFile(String ekstensi) {
    final dari = _dari == null ? 'awal' : _tglCsv(_dari);
    final sampai = _sampai == null ? _tglCsv(DateTime.now()) : _tglCsv(_sampai);
    return 'laporan-event-$dari-sd-$sampai.$ekstensi';
  }

  String get _teksPeriode {
    if (_dari == null && _sampai == null) return 'Semua tanggal';
    final dari = _dari == null ? 'awal' : formatTanggal(_dari!);
    final sampai = _sampai == null ? 'sekarang' : formatTanggal(_sampai!);
    return '$dari s/d $sampai';
  }

  Future<void> _eksporPdf(List<LaporanBaris> daftar, LaporanTotal total) async {
    try {
      final isi = await buatPdfLaporan(
        baris: daftar,
        total: total,
        periode: _teksPeriode,
        kategori: _kategori,
        rupiah: _rupiah,
        statusTeks: _statusTeks,
        logo: await _bacaLogo(),
      );
      final nama = _namaFile('pdf');
      final berhasil = await unduhBytes(nama, isi, 'application/pdf');
      if (!mounted) return;
      adminPesan(context, berhasil ? 'Laporan diunduh sebagai $nama' : 'Ekspor PDF hanya tersedia di web admin', galat: !berhasil);
    } catch (_) {
      if (!mounted) return;
      adminPesan(context, 'PDF belum bisa dibuat. Coba lagi.', galat: true);
    }
  }

  Widget _kartu(IconData ikon, Color warna, String label, String nilai, {bool hp = false}) {
    if (hp) return AdminKartuAngkaHp(ikon: ikon, warna: warna, label: label, nilai: nilai);
    return AdminPanel(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(height: 3, color: warna),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: warna.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(ikon, size: 20, color: warna),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppText.small),
                const SizedBox(height: 3),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    nilai,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.textDark),
                  ),
                ),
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

  Widget _ringkasan(LaporanTotal t) {
    List<Widget> buatKartu(bool hp) => [
      _kartu(Icons.event_note_outlined, AppColors.primaryBlue, 'Total event', '${t.event}', hp: hp),
      _kartu(Icons.confirmation_number_outlined, AppColors.ungu, 'Tiket terjual', '${t.tiketTerjual}', hp: hp),
      _kartu(Icons.how_to_reg_outlined, AppColors.success, 'Peserta hadir', '${t.hadir}', hp: hp),
      _kartu(Icons.payments_outlined, AppColors.accentOrange, 'Pendapatan', _rupiah(t.pendapatan), hp: hp),
    ];

    return LayoutBuilder(
      builder: (context, c) {
        const jarak = 12.0;
        final hp = c.maxWidth < 560;
        final kartu = buatKartu(hp);

        // HP: dua kartu per baris dengan tinggi yang sama, seperti Beranda, Penarikan, dan Refund.
        if (hp) {
          return Column(
            children: [
              for (var i = 0; i < kartu.length; i += 2) ...[
                if (i > 0) const SizedBox(height: jarak),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: kartu[i]),
                      const SizedBox(width: jarak),
                      Expanded(child: kartu[i + 1]),
                    ],
                  ),
                ),
              ],
            ],
          );
        }

        final perBaris = c.maxWidth >= 900 ? 4 : 2;
        final lebar = (c.maxWidth - jarak * (perBaris - 1)) / perBaris;

        return Wrap(
          spacing: jarak,
          runSpacing: jarak,
          children: [for (final k in kartu) SizedBox(width: lebar, child: k)],
        );
      },
    );
  }

  String _tglKotak(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  // Isian tanggal: tulisan "Dari" di kiri, lalu kotak berformat dd/mm/yyyy dengan ikon kalender.
  Widget _tombolTanggal(String label, DateTime? nilai, VoidCallback onTap, {bool hp = false}) {
    final kotak = InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            width: hp ? null : 152,
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: adminGaris),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    nilai == null ? 'dd/mm/yyyy' : _tglKotak(nilai),
                    style: TextStyle(fontSize: 13, color: nilai == null ? AppColors.textHint : AppColors.textDark),
                  ),
                ),
                Icon(Icons.calendar_today_rounded, size: 16, color: AppColors.textDark),
              ],
            ),
          ),
        );

    // HP: tulisan di atas kotak, kotak mengisi lebar kolomnya.
    if (hp) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [Text(label, style: AppText.small), const SizedBox(height: 6), kotak],
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [Text(label, style: AppText.small), const SizedBox(width: 8), kotak],
    );
  }

  Widget _filter(List<LaporanBaris> daftar, LaporanTotal total) {
    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth.isFinite && c.maxWidth < 120) return const SizedBox.shrink();
        if (c.maxWidth.isFinite && c.maxWidth < 560) return _filterHp(daftar, total);
        return _filterLebar(daftar, total);
      },
    );
  }

  // Susunan filter di HP.
  Widget _filterHp(List<LaporanBaris> daftar, LaporanTotal total) {
    void kosong() => adminPesan(context, 'Tidak ada data untuk diekspor', galat: true);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _tombolTanggal('Dari', _dari, () => _pilihTanggal(awal: true), hp: true)),
              const SizedBox(width: 10),
              Expanded(child: _tombolTanggal('Sampai', _sampai, () => _pilihTanggal(awal: false), hp: true)),
            ],
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: AdminPilihan(
              nilai: _kategori,
              opsi: _opsiKategori,
              onUbah: (v) {
                setState(() {
                  _kategori = v;
                  _hal = 0;
                });
                _muat();
              },
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: AdminTombolAksi(
                  label: 'Excel',
                  jenis: AdminAksi.setujui,
                  lebar: double.infinity,
                  ikonKustom: const FaIcon(FontAwesomeIcons.solidFileExcel, size: 14),
                  onTap: daftar.isEmpty ? kosong : () => _ekspor(daftar, total),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AdminTombolAksi(
                  label: 'PDF',
                  jenis: AdminAksi.tolak,
                  lebar: double.infinity,
                  ikonKustom: const FaIcon(FontAwesomeIcons.solidFilePdf, size: 14),
                  onTap: daftar.isEmpty ? kosong : () => _eksporPdf(daftar, total),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 40,
            child: OutlinedButton(
              onPressed: _reset,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.textDark,
                side: BorderSide(color: adminGaris),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Reset'),
            ),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: AdminPilihPerHal(
              nilai: _perHal,
              onUbah: (v) => setState(() {
                _perHal = v;
                _hal = 0;
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterLebar(List<LaporanBaris> daftar, LaporanTotal total) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _tombolTanggal('Dari', _dari, () => _pilihTanggal(awal: true)),
                _tombolTanggal('Sampai', _sampai, () => _pilihTanggal(awal: false)),
                AdminPilihan(
                  nilai: _kategori,
                  opsi: _opsiKategori,
                  onUbah: (v) {
                    setState(() {
                      _kategori = v;
                      _hal = 0;
                    });
                    _muat();
                  },
                ),
                SizedBox(
                  height: 40,
                  child: OutlinedButton(
                    onPressed: _reset,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textDark,
                      side: BorderSide(color: adminGaris),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Reset'),
                  ),
                ),
                AdminPilihPerHal(
                  nilai: _perHal,
                  onUbah: (v) => setState(() {
                    _perHal = v;
                    _hal = 0;
                  }),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          AdminTombolAksi(
            label: 'Excel',
            jenis: AdminAksi.setujui,
            lebar: 100,
            ikonKustom: const FaIcon(FontAwesomeIcons.solidFileExcel, size: 14),
            onTap: daftar.isEmpty ? () => adminPesan(context, 'Tidak ada data untuk diekspor', galat: true) : () => _ekspor(daftar, total),
          ),
          const SizedBox(width: 8),
          AdminTombolAksi(
            label: 'PDF',
            jenis: AdminAksi.tolak,
            lebar: 90,
            ikonKustom: const FaIcon(FontAwesomeIcons.solidFilePdf, size: 14),
            onTap: daftar.isEmpty ? () => adminPesan(context, 'Tidak ada data untuk diekspor', galat: true) : () => _eksporPdf(daftar, total),
          ),
        ],
      ),
    );
  }

  AdminBaris _baris(LaporanBaris r, int no) {
    return AdminBaris(
      sel: [
        Text('$no', style: AppText.small),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              r.judul,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textDark),
            ),
            const SizedBox(height: 2),
            Text(r.kategori, style: AppText.small),
          ],
        ),
        Text(r.tanggal == null ? '-' : formatTanggal(r.tanggal!), style: AppText.small),
        Text(r.penyelenggara, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.small),
        Text('${r.tiketTerjual} / ${r.kuota}', style: TextStyle(fontSize: 13, color: AppColors.textDark)),
        Text('${r.hadir}', style: TextStyle(fontSize: 13, color: AppColors.textDark)),
        Text(
          _rupiah(r.pendapatan),
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textDark),
        ),
        _statusTeks(r) == 'Terbit' ? AdminBadge.hijau('Terbit') : AdminBadge.abu(_statusTeks(r)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_memuat) return const Center(child: CircularProgressIndicator());

    final data = _data;
    if (data == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_galat ?? 'Laporan belum bisa dimuat', style: TextStyle(color: AppColors.danger, fontSize: 13)),
            const SizedBox(height: 8),
            TextButton(onPressed: _muat, child: const Text('Coba lagi')),
          ],
        ),
      );
    }

    final semua = _urutkan(data.baris);
    final jumlahHal = adminJumlahHalaman(semua.length, _perHal);
    final hal = _hal >= jumlahHal ? jumlahHal - 1 : _hal;
    final tampil = semua.skip(hal * _perHal).take(_perHal).toList();

    return AdminHalaman(
      children: [
        if (_galat != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                Expanded(child: Text(_galat!, style: TextStyle(color: AppColors.danger, fontSize: 13))),
                TextButton(onPressed: _muat, child: const Text('Coba lagi')),
              ],
            ),
          ),
        _ringkasan(data.total),
        const SizedBox(height: 16),
        AdminTabelBaru(
          atas: _filter(semua, data.total),
          urutKolom: _urut,
          urutNaik: _naik,
          onUrut: _klikUrut,
          kolom: const [
            AdminKol('No', 1, tengah: true),
            AdminKol('Event', 6, urut: true),
            AdminKol('Tanggal', 3, urut: true),
            AdminKol('Penyelenggara', 4),
            AdminKol('Terjual', 2, tengah: true, urut: true),
            AdminKol('Hadir', 2, tengah: true, urut: true),
            AdminKol('Pendapatan', 3, urut: true),
            AdminKol('Status', 3, tengah: true),
          ],
          baris: [for (var i = 0; i < tampil.length; i++) _baris(tampil[i], hal * _perHal + i + 1)],
          kosong: 'Belum ada event pada pilihan ini',
          info: AdminInfoJumlah(
            mulai: semua.isEmpty ? 0 : hal * _perHal + 1,
            sampai: hal * _perHal + tampil.length,
            total: semua.length,
            label: 'event',
          ),
          paging: AdminPaging(halaman: hal, jumlah: jumlahHal, onPilih: (i) => setState(() => _hal = i)),
        ),
      ],
    );
  }
}
