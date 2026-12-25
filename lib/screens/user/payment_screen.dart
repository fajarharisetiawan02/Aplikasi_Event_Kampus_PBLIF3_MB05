import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../models/ticket_model.dart';
import '../../services/auth_service.dart';
import '../../services/ticket_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_text.dart';
import '../../widgets/app_dialog.dart';

// QRIS: tampilkan QR, hitung mundur, dan cek status berkala.
class PaymentScreen extends StatefulWidget {
  final TicketModel ticket;

  const PaymentScreen({super.key, required this.ticket});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  late TicketModel _ticket = widget.ticket;
  Timer? _poll;
  Timer? _tick;
  Duration _sisa = Duration.zero;
  bool _memeriksa = false; // ada pemeriksaan berjalan (otomatis atau manual)
  bool _cekManual = false;
  bool _membatalkan = false;

  bool get _menunggu => _ticket.status == TicketStatus.menunggu;

  @override
  void initState() {
    super.initState();
    _hitungSisa();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => _detik());
    _poll = Timer.periodic(const Duration(seconds: 4), (_) => _periksa());
  }

  @override
  void dispose() {
    _poll?.cancel();
    _tick?.cancel();
    super.dispose();
  }

  void _hitungSisa() {
    final batas = _ticket.expiresAt;
    _sisa = batas == null ? Duration.zero : batas.difference(DateTime.now());
    if (_sisa.isNegative) _sisa = Duration.zero;
  }

  void _detik() {
    if (!mounted) return;
    setState(_hitungSisa);
  }

  void _berhentiKalauSelesai() {
    if (_menunggu) return;
    _poll?.cancel();
    _tick?.cancel();
  }

  Future<void> _periksa({bool manual = false}) async {
    if (!_menunggu || (_memeriksa && !manual)) return;
    _memeriksa = true;
    if (manual) setState(() => _cekManual = true);

    try {
      final baru = await TicketService.status(_ticket.registrationId);
      if (!mounted) return;
      setState(() {
        _ticket = baru;
        _hitungSisa();
      });
      _berhentiKalauSelesai();
      if (manual && _menunggu) {
        tampilPesan(context, 'Pembayaran belum terdeteksi. Coba lagi sebentar lagi.', peringatan: true);
      }
    } on AuthException catch (e) {
      if (manual && mounted) {
        tampilPesan(context, e.message, galat: true);
      }
    } finally {
      _memeriksa = false;
      if (manual && mounted) setState(() => _cekManual = false);
    }
  }

  Future<void> _batalkan() async {
    final yakin = await tampilKonfirmasi(
      context,
      judul: 'Batalkan pesanan?',
      isi: 'Pesanan ini akan dibatalkan dan kuota dikembalikan. Lanjutkan?',
      ikon: Icons.cancel_outlined,
      warna: AppColors.danger,
      labelYa: 'Batalkan',
      labelBatal: 'Tidak',
    );
    if (yakin != true) return;

    setState(() => _membatalkan = true);
    try {
      final baru = await TicketService.cancel(_ticket.registrationId);
      if (!mounted) return;
      setState(() => _ticket = baru);
      _berhentiKalauSelesai();
    } on AuthException catch (e) {
      if (!mounted) return;
      tampilPesan(context, e.message, galat: true);
    } finally {
      if (mounted) setState(() => _membatalkan = false);
    }
  }

  String get _waktuLabel {
    final m = _sisa.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = _sisa.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final Widget isi;
    if (_menunggu && _ticket.qris != null) {
      isi = _tampilQris();
    } else if (_ticket.status == TicketStatus.dibatalkan) {
      isi = _tampilHasil(
        ikon: Icons.priority_high_rounded,
        warna: AppColors.danger,
        judul: 'Pesanan dibatalkan',
        keterangan: 'Waktu pembayaran habis atau pesanan dibatalkan. Kuota sudah dikembalikan.\nAnda bisa mendaftar lagi selama kuota masih ada.',
        tombol: 'Kembali ke event',
        hasil: false,
      );
    } else if (_menunggu) {
      isi = _tampilHasil(
        ikon: Icons.hourglass_top_rounded,
        warna: AppColors.accentOrange,
        judul: 'Menunggu pembayaran',
        keterangan: 'Data pembayaran belum tersedia. Buka lagi dari halaman tiket.',
        tombol: 'Kembali',
        hasil: false,
      );
    } else {
      isi = _tampilHasil(
        ikon: Icons.check_rounded,
        warna: AppColors.success,
        judul: 'Pembayaran berhasil',
        keterangan: 'Tiket sudah aktif dan siap dipindai panitia.',
        tombol: 'Lihat tiket',
        hasil: true,
        rincian: true,
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text(_menunggu ? 'Scan untuk Bayar' : 'Pembayaran')),
      body: SafeArea(child: isi),
    );
  }

  bool _menyimpanQr = false;

  // QR digambar ulang dengan tepi putih agar mudah dibaca saat diunggah ke e-wallet.
  Future<Uint8List> _gambarQr() async {
    const ukuran = 800.0;
    const tepi = 80.0;
    const total = ukuran + tepi * 2;
    final painter = QrPainter(
      data: _ticket.qris!,
      version: QrVersions.auto,
      errorCorrectionLevel: QrErrorCorrectLevel.M,
      eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: Colors.black),
      dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: Colors.black),
    );
    final rekam = ui.PictureRecorder();
    final kanvas = Canvas(rekam);
    kanvas.drawRect(const Rect.fromLTWH(0, 0, total, total), Paint()..color = Colors.white);
    kanvas.translate(tepi, tepi);
    painter.paint(kanvas, const Size(ukuran, ukuran));
    final gambar = await rekam.endRecording().toImage(total.toInt(), total.toInt());
    final data = await gambar.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  }

  Future<void> _simpanQr() async {
    if (_menyimpanQr) return;
    setState(() => _menyimpanQr = true);
    try {
      if (!await Gal.hasAccess() && !await Gal.requestAccess()) {
        if (mounted) tampilPesan(context, 'Izin ke galeri ditolak. Aktifkan lewat pengaturan HP.', galat: true);
        return;
      }
      final bytes = await _gambarQr();
      await Gal.putImageBytes(bytes, name: 'qris_eventin_${DateTime.now().millisecondsSinceEpoch}');
      if (mounted) {
        tampilPesan(context, 'QR tersimpan di galeri. Di e-wallet, pilih unggah QR dari galeri.');
      }
    } on GalException {
      if (mounted) tampilPesan(context, 'QR gagal disimpan. Coba lagi.', galat: true);
    } catch (_) {
      if (mounted) tampilPesan(context, 'QR gagal disimpan. Coba lagi.', galat: true);
    } finally {
      if (mounted) setState(() => _menyimpanQr = false);
    }
  }

  Widget _tampilQris() {
    final habis = _sisa == Duration.zero;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(color: AppColors.warningSoft, borderRadius: BorderRadius.circular(16)),
            child: Text(
              habis ? 'Memeriksa pembayaran...' : 'Bayar dalam $_waktuLabel',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.warningDark),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 14, offset: const Offset(0, 4))],
            ),
            child: Column(
              children: [
                Text('Total pembayaran', style: AppText.caption),
                const SizedBox(height: 4),
                Text(
                  _ticket.payAmountLabel,
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.textDark),
                ),
                const SizedBox(height: 14),
                QrImageView(
                  data: _ticket.qris!,
                  version: QrVersions.auto,
                  size: 230,
                  backgroundColor: Colors.white,
                  errorCorrectionLevel: QrErrorCorrectLevel.M,
                ),
                const SizedBox(height: 8),
                Text(
                  _ticket.eventTitle,
                  textAlign: TextAlign.center,
                  style: AppText.caption,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.warningSoft, borderRadius: BorderRadius.circular(12)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline_rounded, size: 18, color: AppColors.warningDark),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Bayar satu kali saja. QR ini hanya untuk pesanan ini. Jangan bayar ulang '
                    'setelah status berubah menjadi lunas, karena uang yang terbayar dua kali '
                    'tidak kembali otomatis.',
                    style: TextStyle(fontSize: 12, height: 1.5, color: AppColors.warningDark),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '1. Buka aplikasi e-wallet atau m-banking\n'
              '2. Pilih Scan atau QRIS, lalu arahkan ke kode di atas\n'
              '3. Bayar sesuai nominal yang tertera. Status berubah otomatis setelah pembayaran terdeteksi.',
              style: TextStyle(fontSize: 12, height: 1.6, color: AppColors.textBody),
            ),
          ),
          if (!kIsWeb) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                onPressed: _menyimpanQr ? null : _simpanQr,
                icon: _menyimpanQr
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.5))
                    : const Icon(Icons.download_rounded, size: 20),
                label: Text(_menyimpanQr ? 'Menyimpan...' : 'Simpan QR ke galeri'),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Membayar dari HP ini? Simpan QR, lalu unggah dari galeri di e-wallet. Bayar satu kali saja.',
              textAlign: TextAlign.center,
              style: AppText.tiny,
            ),
          ],
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton(
              onPressed: _cekManual ? null : () => _periksa(manual: true),
              child: _cekManual
                  ? const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.5)),
                        SizedBox(width: 10),
                        Text('Memeriksa...'),
                      ],
                    )
                  : const Text('Cek status pembayaran'),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tiket yang sudah dibayar tidak dapat dikembalikan jika dibatalkan sendiri.',
            textAlign: TextAlign.center,
            style: AppText.tiny,
          ),
          const SizedBox(height: 6),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            onPressed: _membatalkan ? null : _batalkan,
            child: _membatalkan
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Batalkan pesanan'),
          ),
        ],
      ),
    );
  }

  Widget _tampilHasil({
    required IconData ikon,
    required Color warna,
    required String judul,
    required String keterangan,
    required String tombol,
    required bool hasil,
    bool rincian = false,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 40, 20, 20),
      child: Column(
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(color: warna.withValues(alpha: 0.12), shape: BoxShape.circle),
            child: Icon(ikon, size: 44, color: warna),
          ),
          const SizedBox(height: 16),
          Text(judul, style: AppText.title),
          const SizedBox(height: 6),
          Text(
            keterangan,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, height: 1.5, color: AppColors.textMuted),
          ),
          if (rincian) ...[
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16)),
              child: Column(
                children: [
                  _baris('Event', _ticket.eventTitle),
                  _baris('Total', _ticket.payAmountLabel),
                  _baris('Metode', 'QRIS'),
                  _baris('Status', 'Lunas'),
                  _baris('Kode tiket', _ticket.id),
                ],
              ),
            ),
          ],
          const Spacer(),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context, hasil),
              child: Text(tombol, style: const TextStyle(fontSize: 16)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _baris(String label, String nilai) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppText.small),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              nilai,
              textAlign: TextAlign.right,
              style: AppText.itemTitle,
            ),
          ),
        ],
      ),
    );
  }
}