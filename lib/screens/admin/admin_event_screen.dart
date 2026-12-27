
import 'dart:async';

import 'package:flutter/material.dart';
import '../../models/event_model.dart';
import '../../services/event_service.dart';
import '../../utils/admin_alamat.dart';
import '../../utils/app_colors.dart';
import '../../widgets/event_image.dart';
import 'admin_widgets.dart';
import '../../utils/app_text.dart';

class AdminEventScreen extends StatefulWidget {
  const AdminEventScreen({super.key});

  @override
  State<AdminEventScreen> createState() => _AdminEventScreenState();
}

class _AdminEventScreenState extends State<AdminEventScreen> {
  final TextEditingController _searchController =
      TextEditingController();

  String _filter = 'Semua';
  String _kategori = 'Semua kategori';
  String _cariAktif = ''; // kata pencarian yang sudah diterapkan (tombol Filter atau Enter)
  int _hal = 0;
  int _perHal = 10;
  int? _urut; // nomor kolom yang dipakai untuk mengurutkan
  bool _naik = true;

  List<Map<String, dynamic>> _events = [];
  bool _memuat = true;
  String? _galat;

  static const _warna = [0xFF7C3AED, 0xFF2563EB, 0xFF059669, 0xFFEA580C, 0xFFDB2777];

  // Daftar event disegarkan otomatis selama halaman ini terbuka.
  Timer? _segarOtomatis;
  int _menungguTerakhir = -1;

  @override
  void initState() {
    super.initState();
    final t = AdminAlamat.tabDari(JalurAdmin.event, _namaTab);
    if (t > 0) _filter = _daftarFilter[t];
    AdminAlamat.sekarang.addListener(_alamatBerubah);
    _muat();
    _segarOtomatis = Timer.periodic(const Duration(seconds: 20), (_) => _muat(diam: true));
  }

  // Alamat berubah dari browser (back, forward, tautan): tab mengikuti ?status=...
  void _alamatBerubah() {
    final t = AdminAlamat.tabDari(JalurAdmin.event, _namaTab);
    if (t >= 0 && t != _daftarFilter.indexOf(_filter) && mounted) {
      setState(() {
        _filter = _daftarFilter[t];
        _hal = 0;
      });
    }
  }

  Future<void> _muat({bool diam = false}) async {
    try {
      final data = await EventService.getMine();
      final hasil = <Map<String, dynamic>>[];
      for (final e in data) {
        final status = _labelStatus(e['status'] as String?);
        if (status == null) continue; // draft penyelenggara belum perlu dilihat admin
        hasil.add({
          'id': e['id'],
          'judul': e['judul'] ?? '',
          'deskripsi': e['deskripsi'] ?? '',
          'kategori': e['kategori'] ?? '',
          'tanggal': formatTanggal(DateTime.parse(e['tanggal'] as String)),
          'tglRaw': e['tanggal'],
          'lokasi': e['lokasi'] ?? '',
          'harga': e['harga'] ?? 0,
          'kuota': e['kuota'] ?? 0,
          'tipe': e['tipe'],
          'terjual': e['kuota_terjual'] ?? 0,
          'jenisTiket': e['jenis_tiket'] is List ? e['jenis_tiket'] : const [],
          'banner': e['banner_url'],
          'status': status,
          'penyelenggara': (e['organizer'] is Map ? e['organizer']['nama'] : null) ?? '-',
          'alasan': e['alasan_penolakan'],
          'alasanBatal': e['alasan_pembatalan'],
          'warna': _warna[(e['id'] as int) % _warna.length],
        });
      }
      if (!mounted) return;
      final menunggu = hasil.where((e) => e['status'] == 'Menunggu Verifikasi').length;
      final baru = diam && _menungguTerakhir >= 0 && menunggu > _menungguTerakhir;
      _menungguTerakhir = menunggu;
      setState(() {
        _events = hasil;
        _galat = null;
        _memuat = false;
      });
      if (baru) adminPesan(context, 'Ada event baru yang menunggu persetujuan');
    } catch (e) {
      if (diam || !mounted) return;
      setState(() {
        _galat = '$e';
        _memuat = false;
      });
    }
  }

  String? _labelStatus(String? status) {
    switch (status) {
      case 'published':
        return 'Dipublikasikan';
      case 'pending':
        return 'Menunggu Verifikasi';
      case 'rejected':
        return 'Ditolak';
      case 'cancelled':
        return 'Dibatalkan';
      default:
        return null;
    }
  }

  @override
  void dispose() {
    AdminAlamat.sekarang.removeListener(_alamatBerubah);
    _segarOtomatis?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> get _filteredEvents {
    final keyword = _cariAktif;

    return _events.where((event) {
      final cocokNama =
          event['judul'].toString().toLowerCase().contains(keyword) ||
          event['kategori'].toString().toLowerCase().contains(keyword);

      final cocokStatus =
          _filter == 'Semua' || event['status'] == _filter;

      final cocokKategori =
          _kategori == 'Semua kategori' || event['kategori'] == _kategori;

      return cocokNama && cocokStatus && cocokKategori;
    }).toList();
  }

  List<String> get _opsiKategori {
    final k = _events
        .map((e) => e['kategori'].toString())
        .where((s) => s.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    return ['Semua kategori', ...k];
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

  List<Map<String, dynamic>> _urutkan(List<Map<String, dynamic>> d) {
    if (_urut == null) return d;
    int banding(Map<String, dynamic> a, Map<String, dynamic> b) {
      switch (_urut) {
        case 1:
          return a['judul'].toString().toLowerCase().compareTo(b['judul'].toString().toLowerCase());
        case 2:
          return DateTime.parse(a['tglRaw'] as String).compareTo(DateTime.parse(b['tglRaw'] as String));
        case 3:
          return (a['terjual'] as num).toInt().compareTo((b['terjual'] as num).toInt());
        case 4:
          return a['status'].toString().compareTo(b['status'].toString());
        default:
          return 0;
      }
    }

    final hasil = [...d]..sort(banding);
    return _naik ? hasil : hasil.reversed.toList();
  }

  int _count(String status) {
    if (status == 'Semua') return _events.length;
    return _events.where((e) => e['status'] == status).length;
  }

  // Event dengan beberapa jenis tiket yang harganya berbeda tampil sebagai "Mulai Rp...".
  String _hargaTampil(Map<String, dynamic> event) {
    final jenis = (event['jenisTiket'] as List?) ?? const [];
    final harga = event['harga'] as int;
    final beda = jenis.map((j) => (j as Map)['harga']).toSet().length > 1;
    return beda ? 'Mulai ${_rupiah(harga)}' : _rupiah(harga);
  }

  Widget _daftarJenisTiket(List jenis) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Jenis tiket', style: AppText.label),
        const SizedBox(height: 6),
        for (final item in jenis)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                Expanded(child: Text('${(item as Map)['nama']}', style: AppText.small)),
                Text(_rupiah((item['harga'] as num?)?.toInt() ?? 0), style: AppText.label),
                SizedBox(
                  width: 84,
                  child: Text(
                    '${item['terjual'] ?? 0} / ${item['kuota'] ?? 0}',
                    textAlign: TextAlign.right,
                    style: AppText.caption,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  String _rupiah(int harga) {
    if (harga == 0) return 'Gratis';
    final angka = harga.toString();
    final hasil = StringBuffer();

    for (int i = 0; i < angka.length; i++) {
      if (i > 0 && (angka.length - i) % 3 == 0) {
        hasil.write('.');
      }
      hasil.write(angka[i]);
    }

    return 'Rp$hasil';
  }

  static const _daftarFilter = ['Semua', 'Menunggu Verifikasi', 'Dipublikasikan', 'Ditolak', 'Dibatalkan'];
  // Nama tab di alamat (urutan sama dengan _daftarFilter): /event/daftar-event?status=terbit
  static const _namaTab = ['semua', 'menunggu', 'terbit', 'ditolak', 'dibatalkan'];

  static const _labelStatus2 = {
    'Semua': 'Semua',
    'Menunggu Verifikasi': 'Menunggu',
    'Dipublikasikan': 'Terbit',
    'Ditolak': 'Ditolak',
    'Dibatalkan': 'Dibatalkan',
  };

  @override
  Widget build(BuildContext context) {
    if (_memuat) return const Center(child: CircularProgressIndicator());

    final events = _urutkan(_filteredEvents);
    final jumlahHal = adminJumlahHalaman(events.length, _perHal);
    final hal = _hal >= jumlahHal ? jumlahHal - 1 : _hal;
    final tampil = events.skip(hal * _perHal).take(_perHal).toList();

    return AdminHalamanDuaKolom(
      atas: [
        if (_galat != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _galat!,
                    style: TextStyle(color: AppColors.danger, fontSize: 13),
                  ),
                ),
                TextButton(onPressed: _muat, child: const Text('Coba lagi')),
              ],
            ),
          ),
      ],
          rail: (horizontal) => AdminDaftarStatus(
            horizontal: horizontal,
            item: [
              for (final f in _daftarFilter)
                AdminStatusItem(_labelStatus2[f]!, _count(f), sorot: f == 'Menunggu Verifikasi'),
            ],
            terpilih: _daftarFilter.indexOf(_filter),
            onPilih: (i) {
              setState(() {
                _filter = _daftarFilter[i];
                _hal = 0;
              });
              AdminAlamat.setStatus(JalurAdmin.event, _namaTab, i);
            },
          ),
          isi: AdminTabelBaru(
            atas: AdminBarisCari(
              controller: _searchController,
              hint: 'Cari judul atau kategori',
              onChanged: () => setState(() {}),
              onCari: () => setState(() {
                _cariAktif = _searchController.text.trim().toLowerCase();
                _hal = 0;
              }),
              onReset: () {
                setState(() {
                  _searchController.clear();
                  _cariAktif = '';
                  _kategori = 'Semua kategori';
                  _filter = 'Semua';
                  _urut = null;
                  _naik = true;
                  _hal = 0;
                });
                AdminAlamat.setStatus(JalurAdmin.event, _namaTab, 0);
              },
              filter: [
                AdminPilihan(
                  nilai: _kategori,
                  opsi: _opsiKategori,
                  onUbah: (v) => setState(() {
                    _kategori = v;
                    _hal = 0;
                  }),
                ),
              ],
              kanan: AdminPilihPerHal(
                nilai: _perHal,
                onUbah: (v) => setState(() {
                  _perHal = v;
                  _hal = 0;
                }),
              ),
            ),
            urutKolom: _urut,
            urutNaik: _naik,
            onUrut: _klikUrut,
            kolom: const [
              AdminKol('No', 1, tengah: true),
              AdminKol('Event', 6, urut: true),
              AdminKol('Tanggal & harga', 4, urut: true),
              AdminKol('Peserta', 3, tengah: true, urut: true),
              AdminKol('Status', 3, tengah: true, urut: true),
              AdminKol('Aksi', 3, tengah: true),
            ],
            baris: [
              for (var i = 0; i < tampil.length; i++) _baris(tampil[i], hal * _perHal + i + 1),
            ],
            kosong: 'Event tidak ditemukan',
            info: AdminInfoJumlah(
              mulai: events.isEmpty ? 0 : hal * _perHal + 1,
              sampai: hal * _perHal + tampil.length,
              total: events.length,
              label: 'event',
            ),
            paging: AdminPaging(halaman: hal, jumlah: jumlahHal, onPilih: (i) => setState(() => _hal = i)),
          ),
    );
  }

  Widget _thumb(Map<String, dynamic> event) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: EventImage(url: event['banner'] as String?, kategori: event['kategori'] as String?, width: 40, height: 40),
    );
  }

  Widget _badgeStatus(String status, [Object? tanggal]) {
    switch (status) {
      case 'Dipublikasikan':
        return adminEventSudahLewat(tanggal) ? AdminBadge.abu('Selesai') : AdminBadge.hijau('Terbit');
      case 'Ditolak':
        return AdminBadge.merah('Ditolak');
      case 'Dibatalkan':
        return AdminBadge.abu('Dibatalkan');
      default:
        return AdminBadge.kuning('Menunggu');
    }
  }

  AdminBaris _baris(Map<String, dynamic> event, int no) {
    final status = event['status'] as String;
    final menunggu = status == 'Menunggu Verifikasi';
    final terjual = (event['terjual'] as num?)?.toInt() ?? 0;
    final kuota = (event['kuota'] as num?)?.toInt() ?? 0;

    final aksi = <Widget>[];
    if (menunggu) {
      aksi.add(AdminTombolAksi(label: 'Setujui', jenis: AdminAksi.setujui, onTap: () => _ubahStatus(event, 'Dipublikasikan')));
      aksi.add(AdminTombolAksi(label: 'Tolak', jenis: AdminAksi.tolak, onTap: () => _ubahStatus(event, 'Ditolak')));
    } else if (status == 'Ditolak') {
      aksi.add(AdminTombolAksi(label: 'Setujui', jenis: AdminAksi.setujui, onTap: () => _ubahStatus(event, 'Dipublikasikan')));
    } else {
      aksi.add(AdminTombolAksi(label: 'Detail', jenis: AdminAksi.detail, onTap: () => _showDetail(event)));
    }

    return AdminBaris(
      sorot: menunggu,
      onTap: () => _showDetail(event),
      sel: [
        Text('$no', style: AppText.small),
        Row(
          children: [
            _thumb(event),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event['judul'] as String,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.itemTitle,
                  ),
                  Text(
                    '${event['kategori']} · ${_jenis(event['tipe'] as String?)}, ${event['lokasi']}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption,
                  ),
                  Text(
                    'Oleh ${event['penyelenggara']}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption,
                  ),
                ],
              ),
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              adminTanggalPendek(DateTime.parse(event['tglRaw'] as String)),
              style: TextStyle(fontSize: 13, color: AppColors.textDark),
            ),
            Text(_hargaTampil(event), style: AppText.caption),
          ],
        ),
        SizedBox(
          width: 90,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$terjual / $kuota', style: TextStyle(fontSize: 13, color: AppColors.textDark)),
              const SizedBox(height: 5),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: kuota > 0 ? (terjual / kuota).clamp(0.0, 1.0) : 0,
                  minHeight: 5,
                  backgroundColor: adminGaris,
                  color: AppColors.primaryBlue,
                ),
              ),
            ],
          ),
        ),
        _badgeStatus(status, event['tglRaw']),
        Wrap(spacing: 6, runSpacing: 6, alignment: WrapAlignment.center, children: aksi),
      ],
    );
  }

  Future<String?> _tanyaAlasan({
    String judul = 'Tolak event',
    String hint = 'Alasan penolakan (akan dilihat penyelenggara)',
    String tombol = 'Tolak',
    String? catatan,
  }) {
    final kontrol = TextEditingController();
    return tampilDialogAdmin<String>(
      context,
      builder: (dialogContext) => AdminDialog(
        ikon: Icons.block_rounded,
        warna: AppColors.danger,
        title: Text(judul),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (catatan != null) ...[
              Text(catatan, style: AppText.small),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: kontrol,
              maxLines: 3,
              maxLength: 500,
              decoration: InputDecoration(hintText: hint),
            ),
          ],
        ),
        actions: [
          adminTombolBatal(() => Navigator.pop(dialogContext)),
          adminTombolUtama(() {
            final teks = kontrol.text.trim();
            if (teks.length >= 3) Navigator.pop(dialogContext, teks);
          }, tombol, warna: AppColors.danger),
        ],
      ),
    );
  }

  // Admin membatalkan event yang sudah terbit (alasan wajib). Tiket yang sudah dibayar tidak diubah.
  Future<void> _batalkan(Map<String, dynamic> event) async {
    final alasan = await _tanyaAlasan(
      judul: 'Batalkan event',
      hint: 'Alasan pembatalan (akan dilihat penyelenggara)',
      tombol: 'Batalkan event',
      catatan: 'Event akan hilang dari daftar mahasiswa dan tidak bisa didaftar lagi. '
          'Tiket yang sudah dibayar tidak dikembalikan otomatis; penyelenggara yang mengurus pengembalian dana.',
    );
    if (alasan == null) return;

    try {
      final hasil = await EventService.cancel(event['id'] as int, alasan);
      await _muat();
      if (!mounted) return;
      final dibayar = (hasil['tiket_sudah_dibayar'] as num?)?.toInt() ?? 0;
      adminPesan(
        context,
        dibayar > 0
            ? '${event['judul']} dibatalkan. $dibayar tiket berbayar perlu diurus penyelenggara'
            : '${event['judul']} dibatalkan',
        peringatan: true,
      );
    } catch (e) {
      if (!mounted) return;
      adminPesan(context, '$e', galat: true);
    }
  }

  // Setujui / tolak langsung ke server; daftar dimuat ulang dari database.
  Future<void> _ubahStatus(Map<String, dynamic> event, String statusBaru) async {
    final id = event['id'] as int;
    try {
      if (statusBaru == 'Dipublikasikan') {
        await EventService.approve(id);
      } else {
        final alasan = await _tanyaAlasan();
        if (alasan == null) return;
        await EventService.reject(id, alasan);
      }
      await _muat();
      if (!mounted) return;
      if (statusBaru == 'Dipublikasikan') {
        adminPopupBerhasil(context, judul: 'Event dipublikasikan', pesan: '${event['judul']} kini tampil untuk mahasiswa.');
      } else {
        adminPesan(context, '${event['judul']} ditolak', peringatan: true);
      }
    } catch (e) {
      if (!mounted) return;
      adminPesan(context, '$e', galat: true);
    }
  }

  String _jenis(String? tipe) => switch (tipe) {
        'tiket' => 'Tiket',
        'tim' => 'Tim',
        _ => 'Daftar',
      };

  Widget _info(IconData ikon, String teks) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(ikon, size: 16, color: AppColors.textMuted),
        const SizedBox(width: 6),
        Flexible(child: Text(teks, style: AppText.small)),
      ],
    );
  }

  void _showDetail(Map<String, dynamic> event) {
    final alasan = (event['alasan'] ?? '').toString();
    final alasanBatal = (event['alasanBatal'] ?? '').toString();
    final deskripsi = (event['deskripsi'] ?? '').toString().trim();
    final status = event['status'] as String;
    final terjual = (event['terjual'] as num?)?.toInt() ?? 0;
    final kuota = (event['kuota'] as num?)?.toInt() ?? 0;
    final satuan = switch (event['tipe']) { 'tim' => 'tim', 'tiket' => 'tiket', _ => 'peserta' };

    tampilDialogAdmin<void>(
      context,
      builder: (dialogContext) => AdminDialogDetail(
        lebar: 560,
        banner: EventImage(url: event['banner'] as String?, kategori: event['kategori'] as String?, height: 190, width: double.infinity),
        judul: event['judul'] as String,
        subjudul: 'Oleh ${event['penyelenggara']}',
        lencana: _badgeStatus(status, event['tglRaw']),
        aksi: [
          if (status == 'Menunggu Verifikasi')
            AdminTombolAksi(
              label: 'Tolak',
              jenis: AdminAksi.tolak,
              onTap: () {
                Navigator.pop(dialogContext);
                _ubahStatus(event, 'Ditolak');
              },
            ),
          if (status == 'Dipublikasikan')
            AdminTombolAksi(
              label: 'Batalkan event',
              jenis: AdminAksi.redam,
              lebar: 140,
              onTap: () {
                Navigator.pop(dialogContext);
                _batalkan(event);
              },
            ),
          if (status == 'Menunggu Verifikasi' || status == 'Ditolak')
            AdminTombolAksi(
              label: 'Setujui',
              jenis: AdminAksi.setujui,
              onTap: () {
                Navigator.pop(dialogContext);
                _ubahStatus(event, 'Dipublikasikan');
              },
            ),
        ],
        isi: [
          Text('Deskripsi event', style: AppText.label),
          const SizedBox(height: 6),
          deskripsi.isEmpty
              ? Text('Penyelenggara belum menulis deskripsi.', style: AppText.small)
              : SelectableText(deskripsi, style: AppText.body),
          const SizedBox(height: 16),
          Wrap(
            spacing: 18,
            runSpacing: 8,
            children: [
              _info(Icons.sell_outlined, '${event['kategori']} · ${_jenis(event['tipe'] as String?)}'),
              _info(Icons.event_outlined, event['tanggal'].toString()),
              _info(Icons.place_outlined, event['lokasi'].toString()),
              _info(Icons.payments_outlined, _hargaTampil(event)),
              _info(Icons.groups_outlined, 'Kuota $kuota $satuan, terisi $terjual'),
            ],
          ),
          if (((event['jenisTiket'] as List?) ?? const []).isNotEmpty) ...[
            const SizedBox(height: 14),
            _daftarJenisTiket(event['jenisTiket'] as List),
          ],
          if (kuota > 0) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: (terjual / kuota).clamp(0.0, 1.0),
                minHeight: 6,
                color: AppColors.primaryBlue,
                backgroundColor: AppColors.divider,
              ),
            ),
          ],
          if (alasan.isNotEmpty) ...[
            const SizedBox(height: 14),
            AdminKotakAlasan(judul: 'Alasan penolakan', isi: alasan),
          ],
          if (status == 'Dibatalkan' && alasanBatal.isNotEmpty) ...[
            const SizedBox(height: 14),
            AdminKotakAlasan(judul: 'Alasan pembatalan', isi: alasanBatal),
          ],
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}
