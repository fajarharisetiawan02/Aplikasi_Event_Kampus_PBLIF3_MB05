import 'dart:async';

import 'package:flutter/material.dart';
import '../../models/penarikan_model.dart';
import '../../services/auth_service.dart';
import '../../services/penarikan_service.dart';
import '../../utils/admin_alamat.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_text.dart';
import 'admin_detail_widgets.dart';
import 'admin_widgets.dart';

// Jumlah pengajuan yang menunggu keputusan admin. Dipakai lencana di menu samping.
final ValueNotifier<int> jumlahPenarikanMenunggu = ValueNotifier<int>(0);

// Muat ulang diam-diam hanya untuk lencana menu (dipanggil shell secara berkala).
Future<void> segarkanLencanaPenarikan() async {
  try {
    final d = await PenarikanService.daftarAdmin();
    jumlahPenarikanMenunggu.value = d.menunggu;
  } catch (_) {
    // Lencana tidak penting: kalau gagal, angka lama dibiarkan.
  }
}

// Admin menyetujui atau menolak, lalu menandai dicairkan setelah transfer.
class AdminPenarikanScreen extends StatefulWidget {
  const AdminPenarikanScreen({super.key});

  @override
  State<AdminPenarikanScreen> createState() => _AdminPenarikanScreenState();
}

class _AdminPenarikanScreenState extends State<AdminPenarikanScreen> {
  static const _urutanTab = [
    null,
    StatusPenarikan.menunggu,
    StatusPenarikan.disetujui,
    StatusPenarikan.dicairkan,
    StatusPenarikan.ditolak,
    StatusPenarikan.dibatalkan,
  ];

  // Tab terakhir bukan status, tapi penyaring "melewati tenggat".
  static const _tabTerlambat = 6;

  final _cari = TextEditingController();
  String _cariAktif = '';
  // Nama tab di alamat: /keuangan/penarikan-dana?status=menunggu
  static const _namaTab = ['semua', 'menunggu', 'disetujui', 'dicairkan', 'ditolak', 'dibatalkan', 'terlambat'];

  int _tab = 0;
  int _hal = 0;
  int _perHal = 10;
  int? _urut;
  bool _naik = true;

  DaftarPenarikanAdmin? _data;
  bool _memuat = true;
  String? _galat;
  Timer? _segarOtomatis;

  @override
  void initState() {
    super.initState();
    _muat();
    _segarOtomatis = Timer.periodic(const Duration(seconds: 20), (_) => _muat(diam: true));
    jumlahPenarikanMenunggu.addListener(_lencanaBerubah);
    final t = AdminAlamat.tabDari(JalurAdmin.penarikan, _namaTab);
    if (t > 0) _tab = t;
    AdminAlamat.sekarang.addListener(_alamatBerubah);
  }

  // Alamat berubah dari browser (back, forward, tautan): tab mengikuti ?status=...
  void _alamatBerubah() {
    final t = AdminAlamat.tabDari(JalurAdmin.penarikan, _namaTab);
    if (t >= 0 && t != _tab && mounted) {
      setState(() {
        _tab = t;
        _hal = 0;
      });
    }
  }

  // Muat ulang kalau angka di sidebar beda dengan daftar.
  void _lencanaBerubah() {
    final tampil = _data?.menunggu;
    if (tampil != null && tampil != jumlahPenarikanMenunggu.value) _muat(diam: true);
  }

  @override
  void dispose() {
    jumlahPenarikanMenunggu.removeListener(_lencanaBerubah);
    AdminAlamat.sekarang.removeListener(_alamatBerubah);
    _segarOtomatis?.cancel();
    _cari.dispose();
    super.dispose();
  }

  Future<void> _muat({bool diam = false}) async {
    if (!diam && mounted) setState(() => _memuat = _data == null);

    try {
      final hasil = await PenarikanService.daftarAdmin();
      jumlahPenarikanMenunggu.value = hasil.menunggu;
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

  int _hitung(List<Penarikan> d, StatusPenarikan s) => d.where((p) => p.status == s).length;

  List<Penarikan> _saring(List<Penarikan> d) {
    final q = _cariAktif;
    final status = _tab < _urutanTab.length ? _urutanTab[_tab] : null;

    return d.where((p) {
      final cocokTab = _tab == _tabTerlambat ? p.terlambat : (status == null || p.status == status);
      final cocokCari = q.isEmpty ||
          p.penyelenggaraNama.toLowerCase().contains(q) ||
          p.penyelenggaraEmail.toLowerCase().contains(q) ||
          p.bank.toLowerCase().contains(q) ||
          p.atasNama.toLowerCase().contains(q) ||
          p.nomorRekening.contains(q);
      return cocokTab && cocokCari;
    }).toList();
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

  List<Penarikan> _urutkan(List<Penarikan> d) {
    final u = _urut;
    if (u == null) return d;

    int banding(Penarikan a, Penarikan b) {
      switch (u) {
        case 1:
          return a.penyelenggaraNama.toLowerCase().compareTo(b.penyelenggaraNama.toLowerCase());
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

  Future<String?> _tanyaAlasan(Penarikan p) {
    final c = TextEditingController();
    String? galat;

    return tampilDialogAdmin<String>(
      context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AdminDialog(
          ikon: Icons.block_rounded,
          warna: AppColors.danger,
          title: const Text('Tolak penarikan?'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pengajuan ${rupiahPenuh(p.nominal)} dari ${p.penyelenggaraNama} akan ditolak dan saldonya kembali.',
                  style: const TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: c,
                  maxLines: 3,
                  maxLength: 200,
                  decoration: InputDecoration(
                    hintText: 'Tulis alasannya (dilihat oleh penyelenggara)',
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
  }

  Future<void> _tolak(Penarikan p) async {
    final alasan = await _tanyaAlasan(p);
    if (alasan == null) return;
    await _jalankan(() => PenarikanService.tolak(p.id, alasan), 'Penarikan ${p.penyelenggaraNama} ditolak', peringatan: true);
  }

  Future<void> _setujui(Penarikan p) {
    return _jalankan(
      () => PenarikanService.setujui(p.id),
      'Penarikan ${rupiahPenuh(p.nominal)} disetujui. Jangan lupa transfer dananya.',
    );
  }

  // Konfirmasi dulu karena uang dianggap sudah dikirim.
  Future<void> _cairkan(Penarikan p) async {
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
                  'Pastikan Anda sudah mengirim ${rupiahPenuh(p.nominal)} ke rekening di bawah. Status tidak bisa diubah lagi.',
                  style: const TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 12),
                AdminInfoTile(
                  ikon: Icons.account_balance_outlined,
                  label: p.bank,
                  nilai: '${rekeningTerbaca(p.nomorRekening)}\na.n. ${p.atasNama}',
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
      () => PenarikanService.cairkan(p.id, referensi),
      'Penarikan ${p.penyelenggaraNama} ditandai dicairkan',
      popupJudul: 'Dana dicairkan',
    );
  }

  Widget _lencana(StatusPenarikan s) {
    return switch (s) {
      StatusPenarikan.menunggu => AdminBadge.kuning('Menunggu'),
      StatusPenarikan.disetujui => AdminBadge.biru('Disetujui'),
      StatusPenarikan.dicairkan => AdminBadge.hijau('Dicairkan'),
      StatusPenarikan.ditolak => AdminBadge.merah('Ditolak'),
      StatusPenarikan.dibatalkan => AdminBadge.abu('Dibatalkan'),
    };
  }

  void _detail(Penarikan p) {
    tampilDialogAdmin<void>(
      context,
      builder: (ctx) => AdminDialogDetail(
        lebar: 720,
        judul: rupiahPenuh(p.nominal),
        subjudul: 'Penarikan dari ${p.penyelenggaraNama}',
        lencana: _lencana(p.status),
        depan: AdminAvatar(nama: p.penyelenggaraNama, radius: 24),
        aksi: [..._aksi(p, dariDialog: ctx).skip(1)],
        isi: [
          AdminDuaKolomDetail(
            kiri: [
              AdminKelompokInfo(
                judul: 'Penyelenggara',
                baris: [
                  AdminBarisInfo(label: 'Nama', nilai: p.penyelenggaraNama),
                  AdminBarisInfo(label: 'Email', nilai: p.penyelenggaraEmail, salin: p.penyelenggaraEmail),
                  AdminBarisInfo(label: 'No. HP', nilai: p.penyelenggaraHp, salin: p.penyelenggaraHp),
                ],
              ),
              if (p.tenggat != null)
                AdminKelompokInfo(
                  judul: 'Pencairan',
                  baris: [AdminBarisInfo(label: 'Batas pencairan', nilai: tanggalSingkat(p.tenggat))],
                ),
            ],
            kanan: [
              AdminKelompokInfo(
                judul: 'Rekening tujuan',
                baris: [
                  AdminBarisInfo(label: 'Bank', nilai: p.bank),
                  AdminBarisInfo(
                    label: 'Nomor rekening',
                    nilai: rekeningTerbaca(p.nomorRekening),
                    salin: p.nomorRekening,
                  ),
                  AdminBarisInfo(label: 'Atas nama', nilai: p.atasNama),
                ],
              ),
              AdminRiwayat(
                item: [
                  if (p.status == StatusPenarikan.dicairkan)
                    AdminRiwayatItem(
                      judul: 'Ditransfer',
                      keterangan: waktuPenarikan(p.dicairkan),
                      rincian: p.referensi != null ? 'Referensi transfer: ${p.referensi}' : null,
                      warna: AppColors.success,
                    ),
                  if (p.status != StatusPenarikan.menunggu && p.diproses != null)
                    AdminRiwayatItem(
                      judul: switch (p.status) {
                        StatusPenarikan.ditolak => 'Ditolak',
                        StatusPenarikan.dibatalkan => 'Dibatalkan',
                        _ => 'Disetujui',
                      },
                      keterangan: waktuPenarikan(p.diproses),
                      warna: switch (p.status) {
                        StatusPenarikan.ditolak => AppColors.danger,
                        StatusPenarikan.dibatalkan => AppColors.textMuted,
                        _ => AppColors.primaryBlue,
                      },
                    ),
                  AdminRiwayatItem(
                    judul: 'Diajukan',
                    keterangan: waktuPenarikan(p.dibuat),
                    warna: AppColors.textMuted,
                  ),
                ],
              ),
            ],
          ),
          if (p.terlambat) ...[
            const SizedBox(height: 14),
            AdminKotakAlasan(
              judul: 'Melewati tenggat',
              isi: 'Pengajuan ini melewati batas pencairan ${tanggalSingkat(p.tenggat)}. Segera transfer dananya.',
            ),
          ],
          if (p.catatanAdmin != null && p.status == StatusPenarikan.ditolak) ...[
            const SizedBox(height: 14),
            AdminKotakAlasan(judul: 'Alasan penolakan', isi: p.catatanAdmin!),
          ],
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  // Detail selalu pertama.
  List<Widget> _aksi(Penarikan p, {BuildContext? dariDialog}) {
    void lalu(VoidCallback f) {
      if (dariDialog != null) Navigator.pop(dariDialog);
      f();
    }

    final detail = AdminTombolAksi(label: 'Detail', jenis: AdminAksi.detail, onTap: () => _detail(p));

    switch (p.status) {
      case StatusPenarikan.menunggu:
        final tolak = AdminTombolAksi(label: 'Tolak', jenis: AdminAksi.tolak, onTap: () => lalu(() => _tolak(p)));
        final setujui = AdminTombolAksi(label: 'Setujui', jenis: AdminAksi.setujui, onTap: () => lalu(() => _setujui(p)));
        // Urutan sama dengan halaman Pengajuan: di tabel Setujui lalu Tolak, di dialog Tolak lalu Setujui.
        return dariDialog != null ? [detail, tolak, setujui] : [detail, setujui, tolak];
      case StatusPenarikan.disetujui:
        return [
          detail,
          AdminTombolAksi(
            label: 'Cairkan',
            jenis: AdminAksi.setujui,
            ikon: Icons.send_rounded,
            onTap: () => lalu(() => _cairkan(p)),
          ),
        ];
      case StatusPenarikan.dicairkan:
      case StatusPenarikan.ditolak:
      case StatusPenarikan.dibatalkan:
        return [detail];
    }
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

  Widget _ringkasan(DaftarPenarikanAdmin d) {
    List<Widget> buatKartu(bool hp) => [
      _kartu(Icons.hourglass_top_rounded, AppColors.accentOrange, 'Menunggu keputusan',
          rupiahPenuh(d.nominalMenunggu), '${d.menunggu} pengajuan', hp: hp),
      _kartu(Icons.send_rounded, AppColors.primaryBlue, 'Belum ditransfer',
          rupiahPenuh(d.nominalDisetujui), '${d.disetujui} pengajuan', hp: hp),
      _kartu(Icons.check_circle_outline_rounded, AppColors.success, 'Sudah dicairkan',
          rupiahPenuh(d.nominalDicairkan), '${d.dicairkan} pengajuan', hp: hp),
      _kartu(Icons.alarm_rounded, AppColors.danger, 'Melewati tenggat', '${d.terlambat}',
          d.terlambat == 0 ? 'Semua tepat waktu' : 'Segera proses', hp: hp),
    ];

    return LayoutBuilder(
      builder: (context, c) {
        const jarak = 12.0;
        final hp = c.maxWidth < 560;
        final kartu = buatKartu(hp);

        // HP: dua kartu per baris, tinggi tiap baris disamakan (sama seperti Beranda).
        if (hp) return _duaPerBaris(kartu, jarak);

        final perBaris = c.maxWidth >= 1000 ? 4 : 2;
        final lebar = (c.maxWidth - jarak * (perBaris - 1)) / perBaris;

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

  Widget _orang(Penarikan p) {
    return Row(
      children: [
        AdminAvatar(nama: p.penyelenggaraNama),
        const SizedBox(width: 10),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(p.penyelenggaraNama, overflow: TextOverflow.ellipsis, style: AppText.itemTitle),
              Text(p.penyelenggaraEmail, overflow: TextOverflow.ellipsis, style: AppText.tiny),
            ],
          ),
        ),
      ],
    );
  }

  Widget _tujuan(Penarikan p) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${p.bank} ${rekeningTerbaca(p.nomorRekening)}',
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 13, color: AppColors.textDark),
        ),
        Text('a.n. ${p.atasNama}', overflow: TextOverflow.ellipsis, style: AppText.tiny),
      ],
    );
  }

  // Waktu pengajuan, dan batas cair selama uangnya belum dikirim (merah kalau sudah lewat).
  Widget _diajukan(Penarikan p) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(waktuPenarikan(p.dibuat), style: AppText.small),
        if (p.punyaTenggat && p.tenggat != null)
          Text(
            p.terlambat ? 'Terlambat, tenggat ${tanggalSingkat(p.tenggat)}' : 'Maks. cair ${tanggalSingkat(p.tenggat)}',
            style: TextStyle(
              fontSize: 11,
              fontWeight: p.terlambat ? FontWeight.w700 : FontWeight.w400,
              color: p.terlambat ? AppColors.danger : AppColors.textHint,
            ),
          ),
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
            Text(_galat ?? 'Data penarikan belum bisa dimuat', style: TextStyle(color: AppColors.danger, fontSize: 13)),
            const SizedBox(height: 8),
            TextButton(onPressed: _muat, child: const Text('Coba lagi')),
          ],
        ),
      );
    }

    final semua = _urutkan(_saring(data.baris));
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
          AdminStatusItem('Semua', data.baris.length),
          AdminStatusItem('Menunggu', _hitung(data.baris, StatusPenarikan.menunggu), sorot: true),
          AdminStatusItem('Disetujui', _hitung(data.baris, StatusPenarikan.disetujui)),
          AdminStatusItem('Dicairkan', _hitung(data.baris, StatusPenarikan.dicairkan)),
          AdminStatusItem('Ditolak', _hitung(data.baris, StatusPenarikan.ditolak)),
          AdminStatusItem('Dibatalkan', _hitung(data.baris, StatusPenarikan.dibatalkan)),
          AdminStatusItem('Terlambat', data.baris.where((p) => p.terlambat).length, sorot: true),
        ],
        terpilih: _tab,
        onPilih: (i) {
          setState(() {
            _tab = i;
            _hal = 0;
          });
          AdminAlamat.setStatus(JalurAdmin.penarikan, _namaTab, i);
        },
      ),
      isi: AdminTabelBaru(
        atas: AdminBarisCari(
          controller: _cari,
          hint: 'Cari nama, email, bank, atau rekening',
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
            AdminAlamat.setStatus(JalurAdmin.penarikan, _namaTab, 0);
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
          AdminKol('Penyelenggara', 6, urut: true),
          AdminKol('Tujuan transfer', 5),
          AdminKol('Nominal', 3, urut: true),
          AdminKol('Diajukan', 4, urut: true),
          AdminKol('Status', 3, tengah: true),
          AdminKol('Aksi', 4, tengah: true),
        ],
        baris: [
          for (var i = 0; i < tampil.length; i++)
            AdminBaris(
              sorot: tampil[i].status == StatusPenarikan.menunggu,
              sel: [
                Text('${hal * _perHal + i + 1}', style: AppText.small),
                _orang(tampil[i]),
                _tujuan(tampil[i]),
                Text(
                  rupiahPenuh(tampil[i].nominal),
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textDark),
                ),
                _diajukan(tampil[i]),
                _lencana(tampil[i].status),
                Wrap(spacing: 6, runSpacing: 6, alignment: WrapAlignment.center, children: _aksi(tampil[i])),
              ],
            ),
        ],
        kosong: 'Belum ada pengajuan penarikan.',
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
