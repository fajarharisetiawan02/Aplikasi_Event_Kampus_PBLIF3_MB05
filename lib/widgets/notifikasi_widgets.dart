import 'package:flutter/material.dart';
import '../models/event_model.dart' show formatTanggal;
import '../models/notifikasi_model.dart';
import '../services/auth_service.dart';
import '../services/notifikasi_service.dart';
import '../utils/app_colors.dart';
import '../utils/app_text.dart';
import '../utils/notifikasi_store.dart';
import 'state_views.dart';
import 'app_dialog.dart';

// Membungkus lonceng dengan badge angka merah. Angka diambil dari NotifikasiStore.
class LencanaNotifikasi extends StatelessWidget {
  final Widget child;

  const LencanaNotifikasi({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: NotifikasiStore.belumDibaca,
      builder: (_, n, _) {
        return Stack(
          clipBehavior: Clip.none,
          children: [
            child,
            if (n > 0)
              Positioned(
                top: -5,
                right: -5,
                child: IgnorePointer(
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 19, minHeight: 19),
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.merahLencana,
                      shape: n > 9 ? BoxShape.rectangle : BoxShape.circle,
                      borderRadius: n > 9 ? BorderRadius.circular(12) : null,
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    child: Text(
                      n > 99 ? '99+' : '$n',
                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

// Ikon dan warna tiap jenis notifikasi.
({IconData ikon, Color warna, Color latar}) _gayaJenis(String jenis) {
  switch (jenis) {
    case 'jadwal_berubah':
      return (ikon: Icons.event_repeat_rounded, warna: AppColors.warningDark, latar: AppColors.warningSoft);
    case 'event_menunggu':
    case 'menunggu_pembayaran':
      return (ikon: Icons.hourglass_top_rounded, warna: AppColors.warningDark, latar: AppColors.warningSoft);
    case 'event_disetujui':
    case 'pengajuan_disetujui':
      return (ikon: Icons.check_circle_rounded, warna: AppColors.successDark, latar: AppColors.successSoft);
    case 'event_ditolak':
    case 'pengajuan_ditolak':
      return (ikon: Icons.cancel_rounded, warna: AppColors.dangerDark, latar: AppColors.dangerSoft);
    case 'event_dibatalkan':
      return (ikon: Icons.event_busy_rounded, warna: AppColors.dangerDark, latar: AppColors.dangerSoft);
    case 'akses_dicabut':
      return (ikon: Icons.block_rounded, warna: AppColors.dangerDark, latar: AppColors.dangerSoft);
    case 'pesanan_kedaluwarsa':
      return (ikon: Icons.timer_off_rounded, warna: AppColors.dangerDark, latar: AppColors.dangerSoft);
    case 'tiket_aktif':
      return (ikon: Icons.confirmation_num_rounded, warna: AppColors.successDark, latar: AppColors.successSoft);
    case 'pembayaran_lunas':
    case 'pembayaran_masuk':
      return (ikon: Icons.payments_rounded, warna: AppColors.successDark, latar: AppColors.successSoft);
    case 'hadir':
      return (ikon: Icons.how_to_reg_rounded, warna: AppColors.successDark, latar: AppColors.successSoft);
    case 'pendaftar_baru':
      return (ikon: Icons.person_add_alt_1_rounded, warna: AppColors.primaryBlue, latar: AppColors.infoSoft);
    case 'pendaftaran_batal':
    case 'pendaftaran_dibatalkan':
      return (ikon: Icons.person_remove_rounded, warna: AppColors.textBody, latar: AppColors.surfaceMuted);
    case 'pengajuan_baru':
      return (ikon: Icons.assignment_ind_rounded, warna: AppColors.primaryBlue, latar: AppColors.infoSoft);
    case 'penarikan_baru':
      return (ikon: Icons.account_balance_wallet_rounded, warna: AppColors.primaryBlue, latar: AppColors.infoSoft);
    case 'penarikan_disetujui':
      return (ikon: Icons.send_rounded, warna: AppColors.primaryBlue, latar: AppColors.infoSoft);
    case 'penarikan_dicairkan':
      return (ikon: Icons.paid_rounded, warna: AppColors.successDark, latar: AppColors.successSoft);
    case 'penarikan_ditolak':
    case 'refund_ditolak':
    case 'kembali_mahasiswa_ditolak':
      return (ikon: Icons.money_off_rounded, warna: AppColors.dangerDark, latar: AppColors.dangerSoft);
    case 'refund_baru':
      return (ikon: Icons.currency_exchange_rounded, warna: AppColors.primaryBlue, latar: AppColors.infoSoft);
    case 'refund_selesai':
      return (ikon: Icons.paid_rounded, warna: AppColors.successDark, latar: AppColors.successSoft);
    case 'permintaan_kembali':
      return (ikon: Icons.school_rounded, warna: AppColors.primaryBlue, latar: AppColors.infoSoft);
    case 'kembali_mahasiswa_disetujui':
      return (ikon: Icons.check_circle_rounded, warna: AppColors.successDark, latar: AppColors.successSoft);
    default:
      return (ikon: Icons.notifications_rounded, warna: AppColors.primaryBlue, latar: AppColors.infoSoft);
  }
}

// Daftar notifikasi, layar penuh di mobile dan panel di web admin.
class NotifikasiDaftar extends StatefulWidget {
  // Dipanggil saat satu notifikasi diketuk (sudah ditandai dibaca).
  final void Function(Notifikasi notifikasi) onBuka;

  // mobile: geser untuk hapus. web: tombol hapus.
  final bool sentuh;

  final EdgeInsets padding;

  const NotifikasiDaftar({
    super.key,
    required this.onBuka,
    this.sentuh = true,
    this.padding = const EdgeInsets.fromLTRB(16, 4, 16, 24),
  });

  @override
  State<NotifikasiDaftar> createState() => _NotifikasiDaftarState();
}

class _NotifikasiDaftarState extends State<NotifikasiDaftar> {
  List<Notifikasi> _item = [];
  bool _memuat = true;
  bool _memuatLagi = false;
  bool _adaLagi = false;
  bool _hanyaBelum = false;
  String? _galat;

  // Kalau badge lebih besar, muat ulang daftarnya.
  int _belumServer = 0;

  @override
  void initState() {
    super.initState();
    NotifikasiStore.belumDibaca.addListener(_badgeBerubah);
    _muat();
  }

  @override
  void dispose() {
    NotifikasiStore.belumDibaca.removeListener(_badgeBerubah);
    super.dispose();
  }

  void _badgeBerubah() {
    if (!mounted || _memuat) return;
    if (NotifikasiStore.belumDibaca.value > _belumServer) _muat(diam: true);
  }

  String _pesanGalat(Object e) => e is AuthException ? e.message : 'Notifikasi belum bisa dimuat.';

  Future<void> _muat({bool diam = false}) async {
    if (!diam) {
      setState(() {
        _memuat = true;
        _galat = null;
      });
    }

    try {
      final h = await NotifikasiService.daftar(hanyaBelumDibaca: _hanyaBelum);
      if (!mounted) return;
      setState(() {
        _item = h.item;
        _adaLagi = h.adaLagi;
        _belumServer = h.belumDibaca;
        _memuat = false;
        _galat = null;
      });
      NotifikasiStore.setel(h.belumDibaca);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _memuat = false;
        if (!diam || _item.isEmpty) _galat = _pesanGalat(e);
      });
    }
  }

  Future<void> _muatLagi() async {
    if (_memuatLagi || _item.isEmpty) return;
    setState(() => _memuatLagi = true);

    try {
      final h = await NotifikasiService.daftar(hanyaBelumDibaca: _hanyaBelum, sebelumId: _item.last.id);
      if (!mounted) return;
      setState(() {
        _item = [..._item, ...h.item];
        _adaLagi = h.adaLagi;
        _memuatLagi = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _memuatLagi = false);
      _pesan(_pesanGalat(e));
    }
  }

  void _pesan(String teks) {
    tampilPesan(context, teks);
  }

  void _ganti(Notifikasi baru) {
    _item = [for (final n in _item) n.id == baru.id ? baru : n];
  }

  Future<void> _buka(Notifikasi n) async {
    if (!n.dibaca) {
      setState(() {
        _ganti(n.sudahDibaca());
        if (_belumServer > 0) _belumServer--;
      });
      NotifikasiStore.kurangi();
      try {
        await NotifikasiService.baca(n.id);
      } catch (_) {
        // status baca hanya kenyamanan; kalau gagal, angka akan dikoreksi pada pemuatan berikutnya
      }
    }
    if (mounted) widget.onBuka(n);
  }

  Future<void> _bacaSemua() async {
    try {
      await NotifikasiService.bacaSemua();
      if (!mounted) return;
      setState(() {
        _item = [for (final n in _item) n.sudahDibaca()];
        _belumServer = 0;
      });
      NotifikasiStore.setel(0);
    } catch (e) {
      _pesan(_pesanGalat(e));
    }
  }

  Future<void> _hapus(Notifikasi n) async {
    setState(() {
      _item = _item.where((x) => x.id != n.id).toList();
      if (!n.dibaca && _belumServer > 0) _belumServer--;
    });
    if (!n.dibaca) NotifikasiStore.kurangi();

    try {
      await NotifikasiService.hapus(n.id);
    } catch (e) {
      _pesan(_pesanGalat(e));
      _muat(diam: true);
    }
  }

  Future<void> _bersihkan() async {
    try {
      await NotifikasiService.hapusYangDibaca();
      await _muat(diam: true);
    } catch (e) {
      _pesan(_pesanGalat(e));
    }
  }

  void _ubahSaring(bool hanyaBelum) {
    if (_hanyaBelum == hanyaBelum) return;
    setState(() => _hanyaBelum = hanyaBelum);
    _muat();
  }

  Widget _chip(String label, bool aktif, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: aktif ? AppColors.primaryBlue : AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: aktif ? Colors.white : AppColors.textBody,
          ),
        ),
      ),
    );
  }

  Widget _kepala() {
    final belum = NotifikasiStore.belumDibaca.value;

    return Padding(
      padding: EdgeInsets.fromLTRB(widget.padding.left, 8, widget.padding.right - 8 < 0 ? 0.0 : widget.padding.right - 8, 8),
      child: Row(
        children: [
          _chip('Semua', !_hanyaBelum, () => _ubahSaring(false)),
          const SizedBox(width: 8),
          _chip(belum > 0 ? 'Belum dibaca ($belum)' : 'Belum dibaca', _hanyaBelum, () => _ubahSaring(true)),
          const Spacer(),
          PopupMenuButton<String>(
            tooltip: 'Lainnya',
            icon: Icon(Icons.more_vert_rounded, color: AppColors.textBody),
            color: AppColors.surface,
            surfaceTintColor: Colors.transparent,
            onSelected: (v) {
              if (v == 'semua') _bacaSemua();
              if (v == 'bersihkan') _bersihkan();
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'semua',
                enabled: belum > 0,
                child: const Text('Tandai semua dibaca'),
              ),
              const PopupMenuItem(value: 'bersihkan', child: Text('Hapus yang sudah dibaca')),
            ],
          ),
        ],
      ),
    );
  }

  String _kelompok(DateTime t) {
    final sekarang = DateTime.now();
    final hariIni = DateTime(sekarang.year, sekarang.month, sekarang.day);
    final hari = DateTime(t.year, t.month, t.day);
    final selisih = hariIni.difference(hari).inDays;
    if (selisih <= 0) return 'Hari ini';
    if (selisih == 1) return 'Kemarin';
    return formatTanggal(t);
  }

  Widget _judulKelompok(String teks) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 14, 4, 6),
      child: Text(teks, style: AppText.label),
    );
  }

  Widget _baris(Notifikasi n) {
    final gaya = _gayaJenis(n.jenis);

    final isi = InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => _buka(n),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: n.dibaca ? Colors.transparent : AppColors.primaryBlue.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: gaya.latar, shape: BoxShape.circle),
              child: Icon(gaya.ikon, size: 20, color: gaya.warna),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          n.judul,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.itemTitle.copyWith(fontWeight: n.dibaca ? FontWeight.w600 : FontWeight.bold),
                        ),
                      ),
                      if (!n.dibaca)
                        Container(
                          width: 9,
                          height: 9,
                          margin: const EdgeInsets.only(left: 8),
                          decoration: BoxDecoration(color: AppColors.primaryBlue, shape: BoxShape.circle),
                        ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(n.pesan, maxLines: 3, overflow: TextOverflow.ellipsis, style: AppText.small),
                  const SizedBox(height: 5),
                  Text(n.waktuRelatif, style: AppText.caption),
                ],
              ),
            ),
            if (!widget.sentuh)
              IconButton(
                tooltip: 'Hapus',
                visualDensity: VisualDensity.compact,
                onPressed: () => _hapus(n),
                icon: Icon(Icons.close_rounded, size: 18, color: AppColors.textHint),
              ),
          ],
        ),
      ),
    );

    if (!widget.sentuh) return isi;

    return Dismissible(
      key: ValueKey('notifikasi-${n.id}'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => _hapus(n),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(color: AppColors.danger, borderRadius: BorderRadius.circular(12)),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
      ),
      child: isi,
    );
  }

  Widget _daftar() {
    final anak = <Widget>[];
    String? kelompokTerakhir;

    for (final n in _item) {
      final k = _kelompok(n.dibuat);
      if (k != kelompokTerakhir) {
        anak.add(_judulKelompok(k));
        kelompokTerakhir = k;
      }
      anak.add(_baris(n));
    }

    if (_adaLagi) {
      anak.add(
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Center(
            child: _memuatLagi
                ? const Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator(strokeWidth: 2.5))
                : TextButton(onPressed: _muatLagi, child: const Text('Muat lebih banyak')),
          ),
        ),
      );
    }

    final daftar = ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: widget.padding,
      children: anak,
    );

    return widget.sentuh ? RefreshIndicator(onRefresh: () => _muat(diam: true), child: daftar) : daftar;
  }

  Widget _isi() {
    if (_memuat && _item.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_galat != null && _item.isEmpty) {
      return ErrorState(message: _galat!, onRetry: _muat);
    }
    if (_item.isEmpty) {
      return EmptyState(
        icon: Icons.notifications_none_rounded,
        title: _hanyaBelum ? 'Semua sudah dibaca' : 'Belum ada notifikasi',
        subtitle: _hanyaBelum
            ? 'Tidak ada notifikasi yang belum dibaca.'
            : 'Kabar tentang event dan tiket akan muncul di sini.',
      );
    }
    return _daftar();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ValueListenableBuilder<int>(
          valueListenable: NotifikasiStore.belumDibaca,
          builder: (_, _, _) => _kepala(),
        ),
        Expanded(child: _isi()),
      ],
    );
  }
}
