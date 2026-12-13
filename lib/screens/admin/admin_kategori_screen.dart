import 'dart:async';

import 'package:flutter/material.dart';
import '../../models/event_model.dart' show formatTanggal;
import '../../models/kategori_model.dart';
import '../../services/event_service.dart';
import '../../services/kategori_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_text.dart';
import '../../utils/event_categories.dart';
import 'admin_widgets.dart';

// Admin mengatur kategori yang bisa dipilih penyelenggara saat membuat event.
// Kategori yang masih dipakai event tidak bisa dihapus; mengganti namanya ikut
// memperbarui event yang memakainya.
class AdminKategoriScreen extends StatefulWidget {
  const AdminKategoriScreen({super.key});

  @override
  State<AdminKategoriScreen> createState() => _AdminKategoriScreenState();
}

class _AdminKategoriScreenState extends State<AdminKategoriScreen> {
  final TextEditingController _searchController = TextEditingController();

  static const _daftarStatus = ['Semua', 'Dipakai event', 'Belum dipakai'];

  List<KategoriEvent> _data = [];
  String _status = 'Semua';
  String _cariAktif = ''; // kata pencarian yang sudah diterapkan (tombol Filter atau Enter)
  int _hal = 0;
  int _perHal = 10;
  int? _urut; // nomor kolom yang dipakai untuk mengurutkan
  bool _naik = true;

  bool _memuat = true;
  String? _galat;
  Timer? _segarOtomatis;
  final Set<int> _sedangDiubah = {};

  @override
  void initState() {
    super.initState();
    _muat();
    _segarOtomatis = Timer.periodic(const Duration(seconds: 20), (_) => _muat(diam: true));
  }

  @override
  void dispose() {
    _segarOtomatis?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _muat({bool diam = false}) async {
    try {
      final hasil = await KategoriService.getAdmin();
      if (!mounted) return;
      terapkanKategori(hasil); // beranda, jelajah, dan form event ikut memakai daftar terbaru
      setState(() {
        _data = hasil;
        _galat = null;
        _memuat = false;
      });
    } catch (e) {
      if (diam || !mounted) return; // saat menyegarkan diam-diam, data lama dibiarkan
      setState(() {
        _galat = '$e';
        _memuat = false;
      });
    }
  }

  Future<void> _bukaForm([KategoriEvent? kategori]) async {
    final pesan = await tampilDialogAdmin<String>(
      context,
      builder: (ctx) => _DialogKategori(awal: kategori),
    );
    if (pesan == null) return;
    await _muat();
    if (mounted) adminPesan(context, pesan);
  }

  // Daftar event yang memakai kategori ini, supaya admin tahu event mana yang membuatnya belum bisa dihapus.
  // Dialog dipusatkan di area konten (di kanan sidebar), bukan di seluruh layar.
  void _lihat(KategoriEvent kategori) {
    Rect? area;
    final kotak = context.findRenderObject();
    if (kotak is RenderBox && kotak.hasSize) {
      area = kotak.localToGlobal(Offset.zero) & kotak.size;
    }

    tampilDialogAdmin<void>(
      context,
      builder: (ctx) => _DialogDetailKategori(kategori: kategori, area: area),
    );
  }

  Future<void> _hapus(KategoriEvent kategori) async {
    if (kategori.jumlahEvent > 0) {
      adminPesan(
        context,
        'Kategori ${kategori.nama} dipakai ${kategori.jumlahEvent} event, jadi belum bisa dihapus. Pindahkan event itu ke kategori lain dulu.',
        galat: true,
      );
      return;
    }

    final yakin = await tampilDialogAdmin<bool>(
      context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus kategori?'),
        content: SizedBox(
          width: 420,
          child: Text('Kategori ${kategori.nama} dihapus dari daftar dan tidak bisa dipilih lagi untuk event baru.'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Hapus', style: TextStyle(color: AppColors.dangerDark)),
          ),
        ],
      ),
    );
    if (yakin != true) return;

    setState(() => _sedangDiubah.add(kategori.id));
    try {
      await KategoriService.delete(kategori.id);
      await _muat();
      if (mounted) adminPesan(context, 'Kategori ${kategori.nama} dihapus');
    } catch (e) {
      if (mounted) adminPesan(context, '$e', galat: true);
    } finally {
      if (mounted) setState(() => _sedangDiubah.remove(kategori.id));
    }
  }

  int _hitung(String status) => switch (status) {
        'Dipakai event' => _data.where((k) => k.jumlahEvent > 0).length,
        'Belum dipakai' => _data.where((k) => k.jumlahEvent == 0).length,
        _ => _data.length,
      };

  List<KategoriEvent> get _disaring {
    return _data.where((k) {
      final cocokStatus = switch (_status) {
        'Dipakai event' => k.jumlahEvent > 0,
        'Belum dipakai' => k.jumlahEvent == 0,
        _ => true,
      };
      return cocokStatus && k.nama.toLowerCase().contains(_cariAktif);
    }).toList();
  }

  void _klikUrut(int i) {
    setState(() {
      if (_urut == i) {
        // naik -> turun -> kembali ke urutan awal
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

  List<KategoriEvent> _urutkan(List<KategoriEvent> d) {
    if (_urut == null) return d;
    int banding(KategoriEvent a, KategoriEvent b) => switch (_urut) {
          1 => a.nama.toLowerCase().compareTo(b.nama.toLowerCase()),
          2 => a.jumlahEvent.compareTo(b.jumlahEvent),
          _ => 0,
        };

    final hasil = [...d]..sort(banding);
    return _naik ? hasil : hasil.reversed.toList();
  }

  AdminBaris _baris(KategoriEvent k, int no) {
    final sibuk = _sedangDiubah.contains(k.id);

    return AdminBaris(
      sel: [
        Text('$no', style: AppText.small),
        Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.primaryBlue.withValues(alpha: 0.14),
              child: Icon(ikonKategoriDari(k.ikon), size: 18, color: AppColors.primaryBlue),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(k.nama, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.itemTitle),
            ),
          ],
        ),
        Text('${k.jumlahEvent}', style: TextStyle(fontSize: 13, color: AppColors.textDark)),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AdminTombolAksi(
              label: 'Detail',
              jenis: AdminAksi.detail,
              onTap: () => _lihat(k),
            ),
            const SizedBox(width: 8),
            AdminTombolAksi(
              label: 'Ubah',
              jenis: AdminAksi.netral,
              onTap: sibuk ? () {} : () => _bukaForm(k),
            ),
            const SizedBox(width: 8),
            AdminTombolAksi(
              label: 'Hapus',
              jenis: AdminAksi.redam,
              ikon: Icons.delete_outline_rounded,
              lebar: 84,
              // Tombol mati selama permintaan ke server berjalan, supaya tidak terkirim dua kali.
              onTap: sibuk ? () {} : () => _hapus(k),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_memuat) return const Center(child: CircularProgressIndicator());

    final semua = _urutkan(_disaring);
    final jumlahHal = adminJumlahHalaman(semua.length, _perHal);
    final hal = _hal >= jumlahHal ? jumlahHal - 1 : _hal;
    final tampil = semua.skip(hal * _perHal).take(_perHal).toList();

    return AdminHalamanDuaKolom(
      atas: [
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
      ],
      rail: (horizontal) => AdminDaftarStatus(
        horizontal: horizontal,
        item: [for (final s in _daftarStatus) AdminStatusItem(s, _hitung(s))],
        terpilih: _daftarStatus.indexOf(_status),
        onPilih: (i) => setState(() {
          _status = _daftarStatus[i];
          _hal = 0;
        }),
      ),
      isi: AdminTabelBaru(
        atas: AdminBarisCari(
          controller: _searchController,
          hint: 'Cari nama kategori',
          onChanged: () => setState(() {}),
          onCari: () => setState(() {
            _cariAktif = _searchController.text.trim().toLowerCase();
            _hal = 0;
          }),
          onReset: () => setState(() {
            _searchController.clear();
            _cariAktif = '';
            _status = 'Semua';
            _urut = null;
            _naik = true;
            _hal = 0;
          }),
          kanan: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AdminPilihPerHal(
                nilai: _perHal,
                onUbah: (v) => setState(() {
                  _perHal = v;
                  _hal = 0;
                }),
              ),
              const SizedBox(width: 12),
              AdminTombol(label: 'Tambah kategori', utama: true, onTap: _bukaForm),
            ],
          ),
        ),
        urutKolom: _urut,
        urutNaik: _naik,
        onUrut: _klikUrut,
        kolom: const [
          AdminKol('No', 1, tengah: true),
          AdminKol('Kategori', 6, urut: true),
          AdminKol('Jumlah event', 3, tengah: true, urut: true),
          AdminKol('Aksi', 7, tengah: true),
        ],
        baris: [for (var i = 0; i < tampil.length; i++) _baris(tampil[i], hal * _perHal + i + 1)],
        kosong: 'Kategori tidak ditemukan',
        info: AdminInfoJumlah(
          mulai: semua.isEmpty ? 0 : hal * _perHal + 1,
          sampai: hal * _perHal + tampil.length,
          total: semua.length,
          label: 'kategori',
        ),
        paging: AdminPaging(halaman: hal, jumlah: jumlahHal, onPilih: (i) => setState(() => _hal = i)),
      ),
    );
  }
}

// Dialog tambah atau ubah kategori: nama dan pilihan ikon. Kalau server menolak
// (misalnya nama kembar), pesannya tampil di dialog dan isian tidak hilang.
class _DialogKategori extends StatefulWidget {
  final KategoriEvent? awal; // kosong = tambah baru

  const _DialogKategori({this.awal});

  @override
  State<_DialogKategori> createState() => _DialogKategoriState();
}

class _DialogKategoriState extends State<_DialogKategori> {
  late final TextEditingController _nama = TextEditingController(text: widget.awal?.nama ?? '');
  late String _ikon = widget.awal?.ikon ?? 'category';
  bool _menyimpan = false;
  String? _galat;

  @override
  void dispose() {
    _nama.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    final nama = _nama.text.trim();
    if (nama.length < 2) {
      setState(() => _galat = 'Nama kategori minimal 2 karakter.');
      return;
    }

    setState(() {
      _menyimpan = true;
      _galat = null;
    });

    try {
      final awal = widget.awal;
      if (awal == null) {
        final baru = await KategoriService.create(nama, _ikon);
        if (mounted) Navigator.pop(context, 'Kategori ${baru.nama} ditambahkan');
      } else {
        final ubah = await KategoriService.update(awal.id, nama, _ikon);
        if (mounted) Navigator.pop(context, 'Kategori ${ubah.nama} diperbarui');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _galat = '$e';
        _menyimpan = false;
      });
    }
  }

  Widget _pilihIkon(String kunci) {
    final dipilih = _ikon == kunci;

    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: _menyimpan ? null : () => setState(() => _ikon = kunci),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: dipilih ? AppColors.infoSoft : AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: dipilih ? AppColors.primaryBlue : AppColors.border,
            width: dipilih ? 1.6 : 1,
          ),
        ),
        child: Icon(
          ikonKategori[kunci],
          size: 21,
          color: dipilih ? AppColors.primaryBlue : AppColors.textMuted,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tambah = widget.awal == null;

    return AlertDialog(
      title: Text(tambah ? 'Tambah kategori' : 'Ubah kategori'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Nama kategori', style: AppText.itemTitle),
              const SizedBox(height: 8),
              TextField(
                controller: _nama,
                autofocus: true,
                enabled: !_menyimpan,
                maxLength: 40,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(hintText: 'Contoh: Kuliner', counterText: ''),
                onSubmitted: (_) => _simpan(),
              ),
              const SizedBox(height: 16),
              Text('Ikon', style: AppText.itemTitle),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [for (final k in ikonKategori.keys) _pilihIkon(k)]),
              if (_galat != null) ...[
                const SizedBox(height: 14),
                Text(_galat!, style: TextStyle(color: AppColors.danger, fontSize: 13)),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: _menyimpan ? null : () => Navigator.pop(context), child: const Text('Batal')),
        TextButton(
          onPressed: _menyimpan ? null : _simpan,
          child: Text(_menyimpan ? 'Menyimpan...' : 'Simpan'),
        ),
      ],
    );
  }
}

// Detail kategori: tabel event yang memakai kategori ini, dari yang paling baru tanggalnya.
// Dialog di tengah layar, 8 event per halaman supaya seluruh baris langsung terlihat tanpa menggulir.
class _DialogDetailKategori extends StatefulWidget {
  final KategoriEvent kategori;
  final Rect? area;

  const _DialogDetailKategori({required this.kategori, this.area});

  @override
  State<_DialogDetailKategori> createState() => _DialogDetailKategoriState();
}

class _DialogDetailKategoriState extends State<_DialogDetailKategori> {
  static const _perHal = 8;

  List<Map<String, dynamic>> _event = [];
  bool _memuat = true;
  String? _galat;
  int _hal = 0;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() {
      _memuat = true;
      _galat = null;
    });

    try {
      // Admin menerima semua event, termasuk draft, sama dengan hitungan di tabel kategori.
      final semua = await EventService.getMine();
      final milik = semua.where((e) => e['kategori'] == widget.kategori.nama).toList()
        ..sort((a, b) => '${b['tanggal']}'.compareTo('${a['tanggal']}'));
      if (!mounted) return;
      setState(() {
        _event = milik;
        _memuat = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _galat = '$e';
        _memuat = false;
      });
    }
  }

  Widget _badgeStatus(String? status) {
    switch (status) {
      case 'published':
        return AdminBadge.hijau('Terbit');
      case 'pending':
        return AdminBadge.kuning('Menunggu');
      case 'rejected':
        return AdminBadge.merah('Ditolak');
      case 'cancelled':
        return AdminBadge.abu('Dibatalkan');
      default:
        return AdminBadge.abu('Draft');
    }
  }

  AdminBaris _baris(Map<String, dynamic> e, int no) {
    final tanggal = DateTime.tryParse('${e['tanggal']}');
    final penyelenggara = (e['organizer'] is Map ? e['organizer']['nama'] : null) ?? '-';

    return AdminBaris(
      sel: [
        Text('$no', style: AppText.small),
        Text('${e['judul']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.itemTitle),
        Text(tanggal == null ? '-' : formatTanggal(tanggal), style: AppText.small),
        Text('$penyelenggara', maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.small),
        _badgeStatus(e['status'] as String?),
      ],
    );
  }

  Widget _kepala() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 16, 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Detail kategori ${widget.kategori.nama}',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.textDark),
                ),
                const SizedBox(height: 2),
                Text(
                  _memuat ? 'Memuat event…' : '${_event.length} event memakai kategori ini',
                  style: AppText.caption,
                ),
              ],
            ),
          ),
          if (_galat != null) ...[
            AdminTombol(label: 'Coba lagi', onTap: _muat),
            const SizedBox(width: 8),
          ],
          AdminTombol(label: 'Tutup', onTap: () => Navigator.pop(context)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final layar = MediaQuery.of(context).size;

    final jumlahHal = adminJumlahHalaman(_event.length, _perHal);
    final hal = _hal >= jumlahHal ? jumlahHal - 1 : _hal;
    final tampil = _event.skip(hal * _perHal).take(_perHal).toList();

    // Area konten: kanan sidebar dan di bawah bilah atas. Tanpa area (layar sempit) dipakai seluruh layar.
    final a = widget.area;
    final kiri = (a != null && layar.width >= 1000) ? a.left : 0.0;
    final atas = (a != null && layar.width >= 1000) ? a.top : 0.0;

    return Padding(
      padding: EdgeInsets.only(left: kiri, top: atas),
      child: Align(
        alignment: const Alignment(0, -0.15),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 860, maxHeight: layar.height - atas - 48),
          child: AdminTabelBaru(
            atas: _kepala(),
            kolom: const [
              AdminKol('No', 1, tengah: true),
              AdminKol('Judul Event', 6),
              AdminKol('Tanggal', 3),
              AdminKol('Penyelenggara', 4),
              AdminKol('Status', 2, tengah: true),
            ],
            baris: [for (var i = 0; i < tampil.length; i++) _baris(tampil[i], hal * _perHal + i + 1)],
            kosong: _memuat ? 'Memuat event…' : (_galat ?? 'Belum ada event di kategori ini'),
            info: AdminInfoJumlah(
              mulai: _event.isEmpty ? 0 : hal * _perHal + 1,
              sampai: hal * _perHal + tampil.length,
              total: _event.length,
              label: 'event',
            ),
            paging: jumlahHal > 1
                ? AdminPaging(halaman: hal, jumlah: jumlahHal, onPilih: (i) => setState(() => _hal = i))
                : null,
          ),
        ),
        ),
      ),
    );
  }
}