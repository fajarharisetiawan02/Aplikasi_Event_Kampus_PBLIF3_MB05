import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../models/penarikan_model.dart';
import '../../models/refund_model.dart';
import '../../models/ticket_model.dart';
import '../../services/auth_service.dart';
import '../../services/ticket_service.dart';
import '../../utils/app_colors.dart';
import '../../widgets/event_image.dart';
import 'payment_screen.dart';
import '../../utils/app_text.dart';
import '../../widgets/app_dialog.dart';
import 'refund_form.dart';

class TicketDetailScreen extends StatefulWidget {
  final TicketModel ticket;

  const TicketDetailScreen({super.key, required this.ticket});

  @override
  State<TicketDetailScreen> createState() => _TicketDetailScreenState();
}

class _TicketDetailScreenState extends State<TicketDetailScreen> {
  late TicketModel _ticket = widget.ticket;
  bool _cancelling = false;

  // Status dicek berkala supaya hasil scan panitia langsung terlihat.
  static const _jedaCek = Duration(seconds: 3);
  Timer? _timer;
  bool _mengecek = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(_jedaCek, (_) => _cekStatus());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _cekStatus() async {
    // Tetap memeriksa selama tiket aktif, atau selama refund masih menunggu diproses admin.
    final refundMenunggu = _ticket.refund?.status == StatusRefund.menunggu;
    if (_mengecek || (_ticket.status != TicketStatus.aktif && !refundMenunggu)) return;
    _mengecek = true;
    try {
      final baru = await TicketService.status(_ticket.registrationId);
      final statusBerubah = baru.status != _ticket.status;
      final refundBerubah = baru.refund?.status != _ticket.refund?.status;
      if (!mounted || (!statusBerubah && !refundBerubah)) return;
      setState(() => _ticket = baru);
      if (statusBerubah && baru.status == TicketStatus.digunakan) _tampilkanHadir();
    } catch (_) {
      // Pengecekan di latar: kalau gagal, coba lagi pada putaran berikutnya.
    } finally {
      _mengecek = false;
    }
  }

  void _tampilkanHadir() {
    HapticFeedback.mediumImpact();
    tampilPopupBerhasil(
      context,
      judul: 'Kehadiran tercatat',
      pesan: 'Anda sudah check-in di ${_ticket.eventTitle}. Selamat menikmati acara!',
    );
  }

  Color get _statusColor {
    switch (_ticket.status) {
      case TicketStatus.aktif:
        return AppColors.success;
      case TicketStatus.menunggu:
        return AppColors.accentOrange;
      case TicketStatus.digunakan:
        return AppColors.textMuted;
      case TicketStatus.kadaluarsa:
      case TicketStatus.dibatalkan:
        return AppColors.danger;
    }
  }

  Future<void> _lanjutkanPembayaran() async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => PaymentScreen(ticket: _ticket)),
    );
    if (!mounted) return;

    try {
      final baru = await TicketService.status(_ticket.registrationId);
      if (mounted) setState(() => _ticket = baru);
    } on AuthException {
      // Tetap tampilkan data terakhir kalau pembaruan gagal.
    }
  }

  Future<void> _ajukanRefund() async {
    final berhasil = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => FormRefund(ticket: _ticket),
    );
    if (berhasil != true || !mounted) return;
    tampilPesan(context, 'Pengajuan refund dikirim. Menunggu diproses admin.');

    try {
      final baru = await TicketService.status(_ticket.registrationId);
      if (mounted) setState(() => _ticket = baru);
    } on AuthException {
      // Tetap tampilkan data terakhir kalau pembaruan gagal.
    }
  }

  Future<void> _cancel() async {
    final yakin = await tampilKonfirmasi(
      context,
      judul: 'Batalkan pendaftaran?',
      isi: 'Pendaftaran ini akan dibatalkan dan kuota dikembalikan. Lanjutkan?',
      ikon: Icons.cancel_outlined,
      warna: AppColors.danger,
      labelYa: 'Batalkan',
      labelBatal: 'Tidak',
    );

    if (yakin != true) return;

    setState(() => _cancelling = true);

    try {
      final updated = await TicketService.cancel(_ticket.registrationId);
      if (!mounted) return;
      setState(() => _ticket = updated);
      tampilPesan(context, 'Pendaftaran dibatalkan', peringatan: true);
    } on AuthException catch (e) {
      if (!mounted) return;
      tampilPesan(context, e.message, galat: true);
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ticket = _ticket;
    final aktif = ticket.status == TicketStatus.aktif;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Detail Tiket')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 16, offset: const Offset(0, 6)),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  EventImage(url: ticket.eventImage, kategori: ticket.eventKategori, height: 150, width: double.infinity),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Text(
                          ticket.eventTitle,
                          textAlign: TextAlign.center,
                          style: AppText.title,
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: _statusColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            ticket.statusLabel,
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _statusColor),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            border: Border.all(color: AppColors.divider),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Opacity(
                            opacity: aktif ? 1 : 0.3,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                QrImageView(
                                  data: ticket.id,
                                  version: 4,
                                  size: 190,
                                  backgroundColor: Colors.white,
                                  errorCorrectionLevel: QrErrorCorrectLevel.H,
                                ),
                                Container(
                                  width: 44,
                                  height: 44,
                                  padding: const EdgeInsets.all(5),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: AppColors.divider),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.12),
                                        blurRadius: 4,
                                        offset: const Offset(0, 1),
                                      ),
                                    ],
                                  ),
                                  child: Image.asset('assets/images/logo_ikon.png'),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          ticket.id,
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, letterSpacing: 1, color: AppColors.textDark),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _hint(ticket),
                          textAlign: TextAlign.center,
                          style: AppText.caption,
                        ),
                        const SizedBox(height: 24),
                        const Divider(),
                        const SizedBox(height: 16),
                        _infoRow(Icons.calendar_today_outlined, 'Tanggal', ticket.eventDate),
                        const SizedBox(height: 12),
                        _infoRow(Icons.access_time_outlined, 'Waktu', ticket.eventTime),
                        const SizedBox(height: 12),
                        _infoRow(Icons.location_on_outlined, 'Lokasi', ticket.eventLocation),
                        const SizedBox(height: 12),
                        if (ticket.jenis != null) ...[
                          _infoRow(Icons.sell_outlined, 'Jenis Tiket', ticket.jenis!),
                          const SizedBox(height: 12),
                        ],
                        if (ticket.isTim) ...[
                          _infoRow(Icons.groups_2_outlined, 'Nama Tim', ticket.namaTim ?? '-'),
                          const SizedBox(height: 12),
                          _anggotaList(ticket),
                          const SizedBox(height: 12),
                        ],
                        if (ticket.metode == 'gratis')
                          _infoRow(Icons.payments_outlined, 'Biaya', 'Gratis')
                        else ...[
                          _infoRow(Icons.payments_outlined, 'Total', ticket.totalLabel),
                          const SizedBox(height: 12),
                          _infoRow(
                            Icons.account_balance_wallet_outlined,
                            'Pembayaran',
                            ticket.metodeLabel,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (ticket.menungguQris) ...[
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: _lanjutkanPembayaran,
                  icon: const Icon(Icons.qr_code_2_rounded),
                  label: const Text('Lanjutkan pembayaran QRIS'),
                ),
              ),
            ],
            if (ticket.refund != null) ...[
              const SizedBox(height: 16),
              _kartuRefund(ticket.refund!),
            ],
            if (ticket.bisaRefund) ...[
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: _ajukanRefund,
                  icon: const Icon(Icons.currency_exchange_rounded),
                  label: const Text('Ajukan refund'),
                ),
              ),
            ],
            if (ticket.bisaDibatalkan) ...[
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    side: BorderSide(color: AppColors.danger),
                  ),
                  onPressed: _cancelling ? null : _cancel,
                  child: _cancelling
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5))
                      : const Text('Batalkan Pendaftaran'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _hint(TicketModel ticket) {
    switch (ticket.status) {
      case TicketStatus.aktif:
        return 'Tunjukkan QR ini ke panitia saat check-in';
      case TicketStatus.menunggu:
        return ticket.metode == 'qris'
            ? 'Selesaikan pembayaran QRIS. QR tiket aktif setelah pembayaran terdeteksi'
            : 'Menunggu pembayaran. QR aktif setelah pembayaran dikonfirmasi';
      case TicketStatus.digunakan:
        return 'Tiket ini sudah digunakan untuk check-in';
      case TicketStatus.kadaluarsa:
        return 'Acara sudah lewat';
      case TicketStatus.dibatalkan:
        return ticket.eventDibatalkan
            ? 'Event ini dibatalkan oleh admin${(ticket.alasanBatal ?? '').trim().isEmpty ? '' : ': ${ticket.alasanBatal!.trim()}'}.${ticket.totalHarga == 0 ? '' : ticket.metode == 'qris' ? ' Tiket QRIS yang sudah dibayar bisa diajukan refund.' : ' Hubungi penyelenggara untuk pengembalian dana.'}'
            : 'Pendaftaran ini sudah dibatalkan';
    }
  }

  // Status pengajuan refund: menunggu, selesai (dengan referensi transfer), atau ditolak (dengan alasan).
  Widget _kartuRefund(Refund r) {
    final warna = switch (r.status) {
      StatusRefund.menunggu => AppColors.accentOrange,
      StatusRefund.selesai => AppColors.success,
      StatusRefund.ditolak => AppColors.danger,
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('Refund ${r.nominalLabel}', style: AppText.itemTitle)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: warna.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
                child: Text(
                  r.statusLabel,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: warna),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text('${r.bank} ${r.nomorRekening} a.n. ${r.atasNama}', style: AppText.small),
          Text('Diajukan ${waktuPenarikan(r.dibuat)}', style: AppText.small),
          if (r.status == StatusRefund.menunggu) ...[
            const SizedBox(height: 6),
            Text('Admin akan memeriksa lalu mentransfer dananya.', style: AppText.caption),
          ],
          if (r.status == StatusRefund.selesai && r.referensi != null) ...[
            const SizedBox(height: 6),
            Text('Referensi transfer: ${r.referensi}', style: AppText.caption),
          ],
          if (r.status == StatusRefund.ditolak && r.catatanAdmin != null) ...[
            const SizedBox(height: 6),
            Text('Alasan: ${r.catatanAdmin}', style: AppText.caption),
          ],
        ],
      ),
    );
  }

  // Daftar anggota tim, satu baris per orang. Anggota pertama adalah ketua.
  Widget _anggotaList(TicketModel ticket) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Anggota (${ticket.anggota.length})',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textMuted),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < ticket.anggota.length; i++)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : 6),
              child: Row(
                children: [
                  SizedBox(
                    width: 20,
                    child: Text('${i + 1}.', style: AppText.small),
                  ),
                  Expanded(
                    child: Text(
                      ticket.anggota[i].nama,
                      style: AppText.itemTitle,
                    ),
                  ),
                  if (i == 0) _penanda('Ketua'),
                  if (ticket.anggota[i].keterangan != null) ...[
                    if (i == 0) const SizedBox(width: 6),
                    _penanda(ticket.anggota[i].keterangan!),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _penanda(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.primaryBlue.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.primaryBlue),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppColors.primaryBlue),
        const SizedBox(width: 10),
        Text('$label  ', style: AppText.small),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: AppText.itemTitle,
          ),
        ),
      ],
    );
  }
}