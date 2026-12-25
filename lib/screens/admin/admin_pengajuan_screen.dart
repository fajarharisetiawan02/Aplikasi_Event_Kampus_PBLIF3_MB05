import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/penarikan_model.dart';
import '../../services/auth_service.dart';
import '../../utils/admin_store.dart';
import '../../utils/admin_alamat.dart';
import '../../utils/app_colors.dart';
import 'admin_widgets.dart';
import '../../utils/app_text.dart';

class AdminPengajuanScreen extends StatefulWidget {
  const AdminPengajuanScreen({super.key});

  @override
  State<AdminPengajuanScreen> createState() => _AdminPengajuanScreenState();
}

class _AdminPengajuanScreenState extends State<AdminPengajuanScreen> {
  final _cari = TextEditingController();
  String _cariAktif = ''; // kata pencarian yang sudah diterapkan (tombol Filter atau Enter)
  int _tab = 0; // 0 semua, 1 menunggu, 2 disetujui, 3 ditolak, 4 dicabut, 5 minta kembali jadi mahasiswa
  // Nama tab di alamat: /penyelenggara/pengajuan?status=menunggu
  static const _namaTab = ['semua', 'menunggu', 'disetujui', 'ditolak', 'dicabut', 'kembali-jadi-mahasiswa'];
  int _hal = 0;
  int _perHal = 10;
  int? _urut; // nomor kolom yang dipakai untuk mengurutkan
  bool _naik = true;

  @override
  void initState() {
    super.initState();
    final t = AdminAlamat.tabDari(JalurAdmin.pengajuan, _namaTab);
    if (t > 0) _tab = t;
    AdminAlamat.sekarang.addListener(_alamatBerubah);
  }

  // Alamat berubah dari browser (back, forward, tautan): tab mengikuti ?status=...
  void _alamatBerubah() {
    final t = AdminAlamat.tabDari(JalurAdmin.pengajuan, _namaTab);
    if (t >= 0 && t != _tab && mounted) {
      setState(() {
        _tab = t;
        _hal = 0;
      });
    }
  }

  @override
  void dispose() {
    AdminAlamat.sekarang.removeListener(_alamatBerubah);
    _cari.dispose();
    super.dispose();
  }

  int _hitung(List<Pengajuan> d, StatusPengajuan s) => d.where((p) => p.status == s).length;

  List<Pengajuan> _saring(List<Pengajuan> d) {
    final q = _cariAktif;
    return d.where((p) {
      final cocokTab = switch (_tab) {
        1 => p.status == StatusPengajuan.menunggu,
        2 => p.status == StatusPengajuan.disetujui,
        3 => p.status == StatusPengajuan.ditolak,
        4 => p.status == StatusPengajuan.dicabut,
        5 => p.permintaanKembali != null,
        _ => true,
      };
      final cocokCari = q.isEmpty ||
          p.nama.toLowerCase().contains(q) ||
          p.email.toLowerCase().contains(q) ||
          p.organisasi.toLowerCase().contains(q);
      return cocokTab && cocokCari;
    }).toList();
  }

  // Menjalankan aksi ke backend lalu menampilkan hasilnya.
  Future<void> _jalankan(Future<void> Function() aksi, String pesan) async {
    try {
      await aksi();
      if (mounted) adminPesan(context, pesan);
    } on AuthException catch (e) {
      if (mounted) adminPesan(context, e.message, galat: true);
    }
  }

  // Dialog alasan wajib (min. 3 karakter), null kalau batal.
  Future<String?> _tanyaAlasan(String judul, String isi, String tombol, {Widget? tambahan, bool bisa = true}) {
    final c = TextEditingController();
    String? galat;
    return tampilDialogAdmin<String>(
      context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AdminDialog(
          ikon: Icons.block_rounded,
          warna: AppColors.danger,
          title: Text(judul),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(isi),
              if (tambahan != null) ...[
                const SizedBox(height: 12),
                tambahan,
              ],
              const SizedBox(height: 12),
              TextField(
                controller: c,
                maxLines: 3,
                maxLength: 500,
                decoration: InputDecoration(
                  hintText: 'Tulis alasannya (dilihat oleh pemohon)',
                  errorText: galat,
                ),
              ),
            ],
          ),
          actions: [
            adminTombolBatal(() => Navigator.pop(ctx)),
            adminTombolUtama(
              !bisa
                  ? null
                  : () {
                      if (c.text.trim().length < 3) {
                        setD(() => galat = 'Alasan minimal 3 karakter');
                        return;
                      }
                      Navigator.pop(ctx, c.text.trim());
                    },
              tombol,
              warna: AppColors.danger,
            ),
          ],
        ),
      ),
    );
  }

  // Ringkasan yang menghalangi pencabutan: event yang belum selesai dan saldo yang belum ditarik.
  Widget _ringkasanCabut(Pengajuan p) {
    final baris = [
      (p.eventBerjalan == 0, p.eventBerjalan == 0 ? 'Tidak ada event yang belum selesai' : '${p.eventBerjalan} event belum selesai'),
      (p.saldo == 0, p.saldo == 0 ? 'Tidak ada saldo yang belum ditarik' : 'Saldo ${rupiahPenuh(p.saldo)} belum ditarik'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final b in baris)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                Icon(
                  b.$1 ? Icons.check_circle_rounded : Icons.error_outline_rounded,
                  size: 18,
                  color: b.$1 ? AppColors.success : AppColors.accentOrange,
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(b.$2, style: AppText.subtitle)),
              ],
            ),
          ),
        if (!p.bisaDicabut)
          Text('Selesaikan event dan penarikan saldo terlebih dahulu.', style: AppText.caption),
      ],
    );
  }

  Future<void> _tolak(Pengajuan p) async {
    final alasan = await _tanyaAlasan(
      'Tolak pengajuan?',
      'Pengajuan ${p.nama} (${p.organisasi}) akan ditolak.',
      'Tolak',
    );
    if (alasan == null) return;
    await _jalankan(() => tolakPengajuan(p.id, alasan), 'Pengajuan ${p.nama} ditolak');
  }

  Future<void> _cabut(Pengajuan p) async {
    final alasan = await _tanyaAlasan(
      'Cabut peran penyelenggara?',
      '${p.nama} kembali menjadi mahasiswa biasa, dan akun panitia dari event miliknya dinonaktifkan.',
      'Cabut',
      tambahan: _ringkasanCabut(p),
      bisa: p.bisaDicabut,
    );
    if (alasan == null) return;
    await _jalankan(() => cabutPengajuan(p.id, alasan), 'Peran ${p.nama} dicabut');
  }

  // Permintaan penyelenggara untuk kembali jadi mahasiswa.
  Future<void> _setujuiKembali(Pengajuan p) async {
    final minta = p.permintaanKembali!;
    if (!p.bisaDicabut) {
      adminPesan(context, '${p.nama} masih punya event atau saldo yang belum selesai.', peringatan: true);
      return;
    }
    await _jalankan(() => setujuiKembaliMahasiswa(minta.id), '${p.nama} kembali menjadi mahasiswa');
  }

  Future<void> _tolakKembali(Pengajuan p) async {
    final minta = p.permintaanKembali!;
    final alasan = await _tanyaAlasan(
      'Tolak permintaan?',
      'Permintaan ${p.nama} untuk kembali menjadi mahasiswa akan ditolak.',
      'Tolak',
    );
    if (alasan == null) return;
    await _jalankan(() => tolakKembaliMahasiswa(minta.id, alasan), 'Permintaan ${p.nama} ditolak');
  }

  bool _adalahPdf(String url) => url.toLowerCase().split('?').first.endsWith('.pdf');

  // PDF tidak bisa ditampilkan sebagai gambar, jadi dibuka di tab atau aplikasi baru.
  Future<void> _bukaPdf(String url) async {
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok && mounted) adminPesan(context, 'PDF tidak bisa dibuka. Coba lagi.', galat: true);
  }

  // Bukti dibuka besar; bisa dicubit atau digeser untuk memeriksa detailnya.
  void _bukaBukti(String url) {
    tampilDialogAdmin<void>(
      context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(24),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Stack(
          children: [
            InteractiveViewer(
              minScale: 1,
              maxScale: 5,
              child: Image.network(
                url,
                fit: BoxFit.contain,
                webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                errorBuilder: (_, _, _) => const Padding(
                  padding: EdgeInsets.all(40),
                  child: Text('Gambar bukti tidak bisa dimuat.', style: TextStyle(color: Colors.white)),
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                tooltip: 'Tutup',
                onPressed: () => Navigator.pop(ctx),
                icon: const Icon(Icons.close_rounded, color: Colors.white),
                style: IconButton.styleFrom(backgroundColor: Colors.black54),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _detail(Pengajuan p) {
    final lencana = _status(p.status);
    final alasan = p.alasan ?? '';
    final ringkas = p.jabatan.isEmpty ? p.organisasi : '${p.jabatan} di ${p.organisasi}';

    tampilDialogAdmin<void>(
      context,
      builder: (ctx) => AdminDialogDetail(
        lebar: 560,
        judul: p.nama,
        subjudul: p.email,
        lencana: lencana,
        depan: AdminAvatar(nama: p.nama, radius: 24),
        aksi: [
          if (p.status == StatusPengajuan.menunggu) ...[
            AdminTombolAksi(
              label: 'Tolak',
              jenis: AdminAksi.tolak,
              onTap: () {
                Navigator.pop(ctx);
                _tolak(p);
              },
            ),
            AdminTombolAksi(
              label: 'Setujui',
              jenis: AdminAksi.setujui,
              onTap: () {
                Navigator.pop(ctx);
                _jalankan(() => setujuiPengajuan(p.id), '${p.nama} kini menjadi penyelenggara');
              },
            ),
          ],
          if (p.permintaanKembali != null) ...[
            AdminTombolAksi(
              label: 'Tolak',
              jenis: AdminAksi.tolak,
              onTap: () {
                Navigator.pop(ctx);
                _tolakKembali(p);
              },
            ),
            AdminTombolAksi(
              label: 'Setujui',
              jenis: AdminAksi.setujui,
              onTap: () {
                Navigator.pop(ctx);
                _setujuiKembali(p);
              },
            ),
          ],
          if (p.status == StatusPengajuan.disetujui)
            AdminTombolAksi(
              label: 'Cabut',
              jenis: AdminAksi.tolak,
              ikon: Icons.block_rounded,
              onTap: () {
                Navigator.pop(ctx);
                _cabut(p);
              },
            ),
        ],
        isi: [
          Row(
            children: [
              Icon(Icons.groups_outlined, size: 18, color: AppColors.textMuted),
              const SizedBox(width: 8),
              Expanded(child: Text(ringkas, style: AppText.subtitle)),
            ],
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 26),
            child: Text('Diajukan ${p.tanggal}', style: AppText.small),
          ),
          if (p.permintaanKembali != null) ...[
            const SizedBox(height: 14),
            AdminKotakAlasan(
              judul: 'Ingin kembali jadi mahasiswa (${p.permintaanKembali!.tanggal})',
              isi: p.permintaanKembali!.alasan,
            ),
          ],
          if (alasan.isNotEmpty) ...[
            const SizedBox(height: 14),
            AdminKotakAlasan(
              judul: p.status == StatusPengajuan.dicabut ? 'Alasan pencabutan' : 'Alasan penolakan',
              isi: alasan,
            ),
          ],
          const SizedBox(height: 18),
          Row(
            children: [
              Icon(Icons.attach_file_rounded, size: 16, color: AppColors.textMuted),
              const SizedBox(width: 6),
              Text('Bukti pendukung', style: AppText.label),
              const SizedBox(width: 8),
              Expanded(
                child: p.buktiUrl != null && !_adalahPdf(p.buktiUrl!)
                    ? Text('Klik gambar untuk memperbesar', textAlign: TextAlign.end, style: AppText.tiny)
                    : const SizedBox.shrink(),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (p.buktiUrl == null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: adminGaris),
              ),
              child: Column(
                children: [
                  Icon(Icons.image_not_supported_outlined, size: 24, color: AppColors.iconSoft),
                  SizedBox(height: 4),
                  Text('Tidak ada bukti yang diunggah.', style: AppText.small),
                ],
              ),
            )
          else if (_adalahPdf(p.buktiUrl!))
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: adminGaris),
              ),
              // Di dialog yang sempit, tombol turun ke bawah supaya tulisannya tidak terjepit.
              child: LayoutBuilder(
                builder: (context, c) {
                  final ikon = Icon(Icons.picture_as_pdf_rounded, size: 28, color: AppColors.iconSoft);
                  final teks = Expanded(child: Text('Bukti berupa dokumen PDF.', style: AppText.small));
                  final tombol = OutlinedButton.icon(
                    onPressed: () => _bukaPdf(p.buktiUrl!),
                    icon: const Icon(Icons.open_in_new_rounded, size: 16),
                    label: const Text('Buka PDF'),
                  );
                  if (c.maxWidth >= 360) {
                    return Row(children: [ikon, const SizedBox(width: 12), teks, tombol]);
                  }
                  return Column(
                    children: [
                      Row(children: [ikon, const SizedBox(width: 12), teks]),
                      const SizedBox(height: 10),
                      SizedBox(width: double.infinity, child: tombol),
                    ],
                  );
                },
              ),
            )
          else
            MouseRegion(
              cursor: SystemMouseCursors.zoomIn,
              child: GestureDetector(
                onTap: () => _bukaBukti(p.buktiUrl!),
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: adminGaris),
                  ),
                  clipBehavior: Clip.antiAlias,
                  constraints: const BoxConstraints(maxHeight: 380),
                  child: Image.network(
                    p.buktiUrl!,
                    fit: BoxFit.contain,
                    webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                    errorBuilder: (_, _, _) => Padding(
                      padding: EdgeInsets.all(26),
                      child: Text('Gambar bukti tidak bisa dimuat.', style: AppText.small),
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  void _klikUrut(int i) {
    setState(() {
      if (_urut == i) {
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

  List<Pengajuan> _urutkan(List<Pengajuan> d) {
    if (_urut == null) return d;
    int banding(Pengajuan a, Pengajuan b) {
      switch (_urut) {
        case 1:
          return a.nama.toLowerCase().compareTo(b.nama.toLowerCase());
        case 2:
          return a.organisasi.toLowerCase().compareTo(b.organisasi.toLowerCase());
        case 3:
          return adminParseTanggal(a.tanggal).compareTo(adminParseTanggal(b.tanggal));
        case 4:
          return a.status.index.compareTo(b.status.index);
        default:
          return 0;
      }
    }

    final hasil = [...d]..sort(banding);
    return _naik ? hasil : hasil.reversed.toList();
  }

  Widget _status(StatusPengajuan s) {
    return switch (s) {
      StatusPengajuan.menunggu => AdminBadge.kuning('Menunggu'),
      StatusPengajuan.disetujui => AdminBadge.hijau('Disetujui'),
      StatusPengajuan.ditolak => AdminBadge.merah('Ditolak'),
      StatusPengajuan.dicabut => AdminBadge.abu('Dicabut'),
    };
  }

  List<Widget> _aksi(Pengajuan p) {
    final detail = AdminTombolAksi(label: 'Detail', jenis: AdminAksi.detail, onTap: () => _detail(p));
    switch (p.status) {
      case StatusPengajuan.menunggu:
        return [
          detail,
          AdminTombolAksi(
            label: 'Setujui',
            jenis: AdminAksi.setujui,
            onTap: () => _jalankan(() => setujuiPengajuan(p.id), '${p.nama} kini menjadi penyelenggara'),
          ),
          AdminTombolAksi(label: 'Tolak', jenis: AdminAksi.tolak, onTap: () => _tolak(p)),
        ];
      case StatusPengajuan.disetujui:
        // Penyelenggara yang meminta kembali jadi mahasiswa: keputusan langsung di baris.
        if (p.permintaanKembali != null && _tab == 5) {
          return [
            detail,
            AdminTombolAksi(label: 'Setujui', jenis: AdminAksi.setujui, onTap: () => _setujuiKembali(p)),
            AdminTombolAksi(label: 'Tolak', jenis: AdminAksi.tolak, onTap: () => _tolakKembali(p)),
          ];
        }
        return [
          detail,
          AdminTombolAksi(label: 'Cabut', jenis: AdminAksi.tolak, ikon: Icons.block_rounded, onTap: () => _cabut(p)),
        ];
      case StatusPengajuan.ditolak:
      case StatusPengajuan.dicabut:
        return [detail];
    }
  }

  Widget _orang(Pengajuan p) {
    return Row(
      children: [
        AdminAvatar(nama: p.nama),
        const SizedBox(width: 10),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(p.nama, overflow: TextOverflow.ellipsis,
                  style: AppText.itemTitle),
              Text(p.email, overflow: TextOverflow.ellipsis,
                  style: AppText.tiny),
            ],
          ),
        ),
      ],
    );
  }

  Widget _organisasi(Pengajuan p) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _teks(p.organisasi),
        if (p.jabatan.isNotEmpty) Text(p.jabatan, style: AppText.tiny),
      ],
    );
  }

  Widget _teks(String t) => Text(t, style: TextStyle(fontSize: 13, color: AppColors.textDark));

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<Pengajuan>>(
      valueListenable: daftarPengajuan,
      builder: (context, data, _) {
        final semua = _urutkan(_saring(data));
        final jumlahHal = adminJumlahHalaman(semua.length, _perHal);
        final hal = _hal >= jumlahHal ? jumlahHal - 1 : _hal;
        final tampil = semua.skip(hal * _perHal).take(_perHal).toList();
        final menunggu = _hitung(data, StatusPengajuan.menunggu);

        return AdminHalamanDuaKolom(
              rail: (horizontal) => AdminDaftarStatus(
                horizontal: horizontal,
                item: [
                  AdminStatusItem('Semua', data.length),
                  AdminStatusItem('Menunggu', menunggu, sorot: true),
                  AdminStatusItem('Disetujui', _hitung(data, StatusPengajuan.disetujui)),
                  AdminStatusItem('Ditolak', _hitung(data, StatusPengajuan.ditolak)),
                  AdminStatusItem('Dicabut', _hitung(data, StatusPengajuan.dicabut)),
                  AdminStatusItem('Kembali mahasiswa', data.where((p) => p.permintaanKembali != null).length, sorot: true),
                ],
                terpilih: _tab,
                onPilih: (i) {
                  setState(() {
                    _tab = i;
                    _hal = 0;
                  });
                  AdminAlamat.setStatus(JalurAdmin.pengajuan, _namaTab, i);
                },
              ),
              isi: AdminTabelBaru(
                atas: AdminBarisCari(
                  controller: _cari,
                  hint: 'Cari nama, email, atau organisasi',
                  onChanged: () => setState(() {}),
                  onCari: () => setState(() {
                    _cariAktif = _cari.text.trim().toLowerCase();
                    _hal = 0;
                  }),
                  onReset: () {
                    setState(() {
                      _cari.clear();
                      _cariAktif = '';
                      _tab = 0;
                      _urut = null;
                      _naik = true;
                      _hal = 0;
                    });
                    AdminAlamat.setStatus(JalurAdmin.pengajuan, _namaTab, 0);
                  },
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
                  AdminKol('Pemohon', 5, urut: true),
                  AdminKol('Organisasi', 3, urut: true),
                  AdminKol('Tanggal', 2, urut: true),
                  AdminKol('Status', 2, tengah: true, urut: true),
                  AdminKol('Aksi', 5, tengah: true),
                ],
                baris: [
                  for (var i = 0; i < tampil.length; i++)
                    AdminBaris(
                      sorot: tampil[i].status == StatusPengajuan.menunggu,
                      sel: [
                        Text('${hal * _perHal + i + 1}', style: AppText.small),
                        _orang(tampil[i]),
                        _organisasi(tampil[i]),
                        _teks(tampil[i].tanggal),
                        _status(tampil[i].status),
                        Wrap(spacing: 6, runSpacing: 6, alignment: WrapAlignment.center, children: _aksi(tampil[i])),
                      ],
                    ),
                ],
                kosong: pengajuanDimuat ? 'Tidak ada pengajuan.' : 'Memuat...',
                info: AdminInfoJumlah(
                  mulai: semua.isEmpty ? 0 : hal * _perHal + 1,
                  sampai: hal * _perHal + tampil.length,
                  total: semua.length,
                  label: 'pengajuan',
                ),
                paging: AdminPaging(halaman: hal, jumlah: jumlahHal, onPilih: (i) => setState(() => _hal = i)),
              ),
        );
      },
    );
  }
}
