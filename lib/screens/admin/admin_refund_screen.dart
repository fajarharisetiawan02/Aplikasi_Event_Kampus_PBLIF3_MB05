import 'dart:async';

import 'package:flutter/material.dart';
import '../../models/penarikan_model.dart';
import '../../models/refund_model.dart';
import '../../services/auth_service.dart';
import '../../services/refund_service.dart';
import '../../utils/admin_alamat.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_text.dart';
import 'admin_detail_widgets.dart';
import 'admin_widgets.dart';

// Jumlah refund yang menunggu diproses. Dipakai lencana di menu samping.
final ValueNotifier<int> jumlahRefundMenunggu = ValueNotifier<int>(0);

// Muat ulang diam-diam hanya untuk lencana menu (dipanggil shell secara berkala).
Future<void> segarkanLencanaRefund() async {
  try {
    final d = await RefundService.daftarAdmin();
    jumlahRefundMenunggu.value = d.where((r) => r.status == StatusRefund.menunggu).length;
  } catch (_) {
    // Lencana tidak penting: kalau gagal, angka lama dibiarkan.
  }
}

// Transfer dilakukan manual, lalu admin mengisi nomor referensinya.
class AdminRefundScreen extends StatefulWidget {
  const AdminRefundScreen({super.key});

  @override
  State<AdminRefundScreen> createState() => _AdminRefundScreenState();
}

class _AdminRefundScreenState extends State<AdminRefundScreen> {
  static const _urutanTab = [null, StatusRefund.menunggu, StatusRefund.selesai, StatusRefund.ditolak];

  final _cari = TextEditingController();
  String _cariAktif = '';
  // Nama tab di alamat: /keuangan/refund?status=menunggu
  static const _namaTab = ['semua', 'menunggu', 'selesai', 'ditolak'];

  int _tab = 0;
  int _hal = 0;
  int _perHal = 10;
  int? _urut;
  bool _naik = true;

  List<Refund>? _data;
  bool _memuat = true;
  String? _galat;
  Timer? _segarOtomatis;

  @override
  void initState() {
    super.initState();
    _muat();
    _segarOtomatis = Timer.periodic(const Duration(seconds: 20), (_) => _muat(diam: true));
    jumlahRefundMenunggu.addListener(_lencanaBerubah);
    final t = AdminAlamat.tabDari(JalurAdmin.refund, _namaTab);
    if (t > 0) _tab = t;
    AdminAlamat.sekarang.addListener(_alamatBerubah);
  }

  // Alamat berubah dari browser (back, forward, tautan): tab mengikuti ?status=...
  void _alamatBerubah() {
    final t = AdminAlamat.tabDari(JalurAdmin.refund, _namaTab);
    if (t >= 0 && t != _tab && mounted) {
      setState(() {
        _tab = t;
        _hal = 0;
      });
    }
  }

  // Muat ulang kalau angka di sidebar beda dengan daftar.
  void _lencanaBerubah() {
    final tampil = _data?.where((r) => r.status == StatusRefund.menunggu).length;
    if (tampil != null && tampil != jumlahRefundMenunggu.value) _muat(diam: true);
  }

  @override
  void dispose() {
    jumlahRefundMenunggu.removeListener(_lencanaBerubah);
    AdminAlamat.sekarang.removeListener(_alamatBerubah);
    _segarOtomatis?.cancel();
    _cari.dispose();
    super.dispose();
  }

  Future<void> _muat({bool diam = false}) async {
    if (!diam && mounted) setState(() => _memuat = _data == null);

    try {
      final hasil = await RefundService.daftarAdmin();
      jumlahRefundMenunggu.value = hasil.where((r) => r.status == StatusRefund.menunggu).length;
      if (!mounted) return;
      setState(() {
        _data = hasil;
        _galat = null;
        _memuat = false;
      });
    } on AuthException catch (e) {
      if (diam || !mounted) return;
      setState(() {
        _galat = e.message;
        _memuat = false;
      });
    }
  }

  Future<void> _jalankan(Future<void> Function() aksi, String pesan, {String? popupJudul, bool peringatan = false}) async {
    try {
      await aksi();
      if (!mounted) return;
      if (popupJudul != null) {
        adminPopupBerhasil(context, judul: popupJudul, pesan: pesan);
      } else {
        adminPesan(context, pesan, peringatan: peringatan);
      }
    } on AuthException catch (e) {
      if (mounted) adminPesan(context, e.message, galat: true);
    }
    await _muat(diam: true);
  }

  int _hitung(List<Refund> d, StatusRefund s) => d.where((r) => r.status == s).length;

  int _nominal(List<Refund> d, StatusRefund s) => d.where((r) => r.status == s).fold(0, (a, r) => a + r.nominal);

  List<Refund> _saring(List<Refund> d) {
    final q = _cariAktif;
    final status = _urutanTab[_tab];

    return d.where((r) {
      final cocokTab = status == null || r.status == status;
      final cocokCari = q.isEmpty ||
          r.pesertaNama.toLowerCase().contains(q) ||
          r.pesertaEmail.toLowerCase().contains(q) ||
          r.eventJudul.toLowerCase().contains(q) ||
          r.kode.toLowerCase().contains(q) ||
          r.bank.toLowerCase().contains(q) ||
          r.atasNama.toLowerCase().contains(q) ||
          r.nomorRekening.contains(q);
      return cocokTab && cocokCari;
    }).toList();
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

  List<Refund> _urutkan(List<Refund> d) {
    final u = _urut;
    if (u == null) return d;

    int banding(Refund a, Refund b) {
      switch (u) {
        case 1:
          return a.pesertaNama.toLowerCase().compareTo(b.pesertaNama.toLowerCase());
        case 3:
          return a.nominal.compareTo(b.nominal);
        case 4:
          return (a.dibuat ?? DateTime(1970)).compareTo(b.dibuat ?? DateTime(1970));
        default:
          return 0;
      }
    }

    final hasil = [...d]..sort(banding);
    return _naik ? hasil : hasil.reversed.toList();
  }

  Future<void> _tolak(Refund r) async {
    final c = TextEditingController();
    String? galat;

    final alasan = await tampilDialogAdmin<String>(
      context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AdminDialog(
          ikon: Icons.block_rounded,
          warna: AppColors.danger,
          title: const Text('Tolak refund?'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Refund ${r.nominalLabel} untuk ${r.pesertaNama} akan ditolak.',
                  style: const TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: c,
                  maxLines: 3,
                  maxLength: 200,
                  decoration: InputDecoration(
                    hintText: 'Tulis alasannya (dilihat oleh peserta)',
                    errorText: galat,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            adminTombolBatal(() => Navigator.pop(ctx)),
            adminTombolUtama(() {
              if (c.text.trim().length < 3) {
                setD(() => galat = 'Alasan minimal 3 karakter');
                return;
              }
              Navigator.pop(ctx, c.text.trim());
            }, 'Tolak', warna: AppColors.danger),
          ],
        ),
      ),
    );
    c.dispose();
    if (alasan == null) return;
    await _jalankan(() => RefundService.tolak(r.id, alasan), 'Refund ${r.pesertaNama} ditolak', peringatan: true);
  }

  // Konfirmasi dulu karena uang dianggap sudah dikirim.
  Future<void> _selesai(Refund r) async {
    final c = TextEditingController();
    String? galat;

    final referensi = await tampilDialogAdmin<String>(
      context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AdminDialog(
          ikon: Icons.send_rounded,
          warna: AppColors.success,
          title: const Text('Tandai sudah ditransfer?'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pastikan Anda sudah mengirim ${r.nominalLabel} ke rekening di bawah. Status tidak bisa diubah lagi.',
                  style: const TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 12),
                AdminInfoTile(
                  ikon: Icons.account_balance_outlined,
                  label: r.bank,
                  nilai: '${rekeningTerbaca(r.nomorRekening)}\na.n. ${r.atasNama}',
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: c,
                  maxLength: 60,
                  decoration: InputDecoration(
                    labelText: 'Nomor referensi transfer',
                    hintText: 'Kode transaksi dari bukti transfer',
                    errorText: galat,
                    prefixIcon: const Icon(Icons.receipt_long_outlined),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            adminTombolBatal(() => Navigator.pop(ctx), label: 'Belum'),
            adminTombolUtama(() {
              if (c.text.trim().length < 3) {
                setD(() => galat = 'Isi nomor referensi (minimal 3 karakter)');
                return;
              }
              Navigator.pop(ctx, c.text.trim());
            }, 'Sudah ditransfer', warna: AppColors.success),
          ],
        ),
      ),
    );
    c.dispose();
    if (referensi == null) return;
    await _jalankan(
      () => RefundService.selesai(r.id, referensi),
      'Refund ${r.pesertaNama} ditandai selesai',
      popupJudul: 'Refund selesai',
    );
  }

  Widget _lencana(StatusRefund s) {
    return switch (s) {
      StatusRefund.menunggu => AdminBadge.kuning('Menunggu'),
      StatusRefund.selesai => AdminBadge.hijau('Selesai'),
      StatusRefund.ditolak => AdminBadge.merah('Ditolak'),
    };
  }

  void _detail(Refund r) {
    tampilDialogAdmin<void>(
      context,
      builder: (ctx) => AdminDialogDetail(
        lebar: 720,
        judul: r.nominalLabel,
        subjudul: 'Refund untuk ${r.pesertaNama}',
        lencana: _lencana(r.status),
        depan: AdminAvatar(nama: r.pesertaNama, radius: 24),
        aksi: [..._aksi(r, dariDialog: ctx).skip(1)],
        isi: [
          AdminDuaKolomDetail(
            kiri: [
              AdminKelompokInfo(
                judul: 'Tiket',
                baris: [
                  AdminBarisInfo(label: 'Peserta', nilai: r.pesertaNama),
                  AdminBarisInfo(label: 'Email', nilai: r.pesertaEmail, salin: r.pesertaEmail),
                  AdminBarisInfo(label: 'Event', nilai: r.eventJudul),
                  AdminBarisInfo(label: 'Kode tiket', nilai: r.kode, salin: r.kode),
                ],
              ),
            ],
            kanan: [
              AdminKelompokInfo(
                judul: 'Rekening tujuan',
                baris: [
                  AdminBarisInfo(label: 'Bank', nilai: r.bank),
                  AdminBarisInfo(
                    label: 'Nomor rekening',
                    nilai: rekeningTerbaca(r.nomorRekening),
                    salin: r.nomorRekening,
                  ),
                  AdminBarisInfo(label: 'Atas nama', nilai: r.atasNama),
                ],
              ),
              AdminRiwayat(
                item: [
                  if (r.status != StatusRefund.menunggu)
                    AdminRiwayatItem(
                      judul: r.status == StatusRefund.selesai ? 'Diproses' : 'Ditolak',
                      keterangan: waktuPenarikan(r.diproses),
                      rincian: r.referensi != null ? 'Referensi transfer: ${r.referensi}' : null,
                      warna: r.status == StatusRefund.selesai ? AppColors.success : AppColors.danger,
                    ),
                  AdminRiwayatItem(
                    judul: 'Diajukan',
                    keterangan: waktuPenarikan(r.dibuat),
                    warna: AppColors.textMuted,
                  ),
                ],
              ),
            ],
          ),
          if (r.catatanAdmin != null && r.status == StatusRefund.ditolak) ...[
            const SizedBox(height: 14),
            AdminKotakAlasan(judul: 'Alasan penolakan', isi: r.catatanAdmin!),
          ],
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  // Detail selalu pertama.
  List<Widget> _aksi(Refund r, {BuildContext? dariDialog}) {
    void lalu(VoidCallback f) {
      if (dariDialog != null) Navigator.pop(dariDialog);
      f();
    }

    final detail = AdminTombolAksi(label: 'Detail', jenis: AdminAksi.detail, onTap: () => _detail(r));

    if (r.status != StatusRefund.menunggu) return [detail];

    final tolak = AdminTombolAksi(label: 'Tolak', jenis: AdminAksi.tolak, onTap: () => lalu(() => _tolak(r)));
    final selesai = AdminTombolAksi(
      label: 'Selesai',
      jenis: AdminAksi.setujui,
      ikon: Icons.send_rounded,
      onTap: () => lalu(() => _selesai(r)),
    );
    return dariDialog != null ? [detail, tolak, selesai] : [detail, selesai, tolak];
  }

  Widget _kartu(IconData ikon, Color warna, String label, String nilai, String keterangan,
      {bool hp = false}) {
    if (hp) {
      return AdminKartuAngkaHp(ikon: ikon, warna: warna, label: label, nilai: nilai, keterangan: keterangan);
    }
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
                      Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.small),
                      const SizedBox(height: 3),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          nilai,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(keterangan, style: AppText.tiny),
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

  Widget _ringkasan(List<Refund> d) {
    List<Widget> buatKartu(bool hp) => [
      _kartu(Icons.hourglass_top_rounded, AppColors.accentOrange, 'Menunggu diproses',
          rupiahPenuh(_nominal(d, StatusRefund.menunggu)), '${_hitung(d, StatusRefund.menunggu)} pengajuan',
          hp: hp),
      _kartu(Icons.check_circle_outline_rounded, AppColors.success, 'Sudah dikembalikan',
          rupiahPenuh(_nominal(d, StatusRefund.selesai)), '${_hitung(d, StatusRefund.selesai)} pengajuan',
          hp: hp),
    ];

    return LayoutBuilder(
      builder: (context, c) {
        const jarak = 12.0;
        final hp = c.maxWidth < 560;
        final kartu = buatKartu(hp);

        if (hp) return _duaPerBaris(kartu, jarak);

        final lebar = (c.maxWidth - jarak) / 2;

        return Wrap(
          spacing: jarak,
          runSpacing: jarak,
          children: [for (final k in kartu) SizedBox(width: lebar, child: k)],
        );
      },
    );
  }

  Widget _duaPerBaris(List<Widget> kartu, double jarak) {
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

  Widget _orang(Refund r) {
    return Row(
      children: [
        AdminAvatar(nama: r.pesertaNama),
        const SizedBox(width: 10),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(r.pesertaNama, overflow: TextOverflow.ellipsis, style: AppText.itemTitle),
              Text(r.eventJudul, overflow: TextOverflow.ellipsis, style: AppText.tiny),
            ],
          ),
        ),
      ],
    );
  }

  Widget _tujuan(Refund r) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${r.bank} ${rekeningTerbaca(r.nomorRekening)}',
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 13, color: AppColors.textDark),
        ),
        Text('a.n. ${r.atasNama}', overflow: TextOverflow.ellipsis, style: AppText.tiny),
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
            Text(_galat ?? 'Data refund belum bisa dimuat', style: TextStyle(color: AppColors.danger, fontSize: 13)),
            const SizedBox(height: 8),
            TextButton(onPressed: _muat, child: const Text('Coba lagi')),
          ],
        ),
      );
    }

    final semua = _urutkan(_saring(data));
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
        _ringkasan(data),
        const SizedBox(height: 16),
      ],
      rail: (horizontal) => AdminDaftarStatus(
        horizontal: horizontal,
        item: [
          AdminStatusItem('Semua', data.length),
          AdminStatusItem('Menunggu', _hitung(data, StatusRefund.menunggu), sorot: true),
          AdminStatusItem('Selesai', _hitung(data, StatusRefund.selesai)),
          AdminStatusItem('Ditolak', _hitung(data, StatusRefund.ditolak)),
        ],
        terpilih: _tab,
        onPilih: (i) {
          setState(() {
            _tab = i;
            _hal = 0;
          });
          AdminAlamat.setStatus(JalurAdmin.refund, _namaTab, i);
        },
      ),
      isi: AdminTabelBaru(
        atas: AdminBarisCari(
          controller: _cari,
          hint: 'Cari peserta, event, kode tiket, atau rekening',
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
            AdminAlamat.setStatus(JalurAdmin.refund, _namaTab, 0);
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
          AdminKol('Peserta', 6, urut: true),
          AdminKol('Tujuan transfer', 5),
          AdminKol('Nominal', 3, urut: true),
          AdminKol('Diajukan', 4, urut: true),
          AdminKol('Status', 3, tengah: true),
          AdminKol('Aksi', 4, tengah: true),
        ],
        baris: [
          for (var i = 0; i < tampil.length; i++)
            AdminBaris(
              sorot: tampil[i].status == StatusRefund.menunggu,
              sel: [
                Text('${hal * _perHal + i + 1}', style: AppText.small),
                _orang(tampil[i]),
                _tujuan(tampil[i]),
                Text(
                  tampil[i].nominalLabel,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textDark),
                ),
                Text(waktuPenarikan(tampil[i].dibuat), style: AppText.small),
                _lencana(tampil[i].status),
                Wrap(spacing: 6, runSpacing: 6, alignment: WrapAlignment.center, children: _aksi(tampil[i])),
              ],
            ),
        ],
        kosong: 'Belum ada pengajuan refund.',
        info: AdminInfoJumlah(
          mulai: semua.isEmpty ? 0 : hal * _perHal + 1,
          sampai: hal * _perHal + tampil.length,
          total: semua.length,
          label: 'pengajuan',
        ),
        paging: AdminPaging(halaman: hal, jumlah: jumlahHal, onPilih: (i) => setState(() => _hal = i)),
      ),
    );
  }
}
