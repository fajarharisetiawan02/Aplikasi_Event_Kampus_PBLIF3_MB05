import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_text.dart';
import 'bantuan_screen.dart';
import '../../widgets/app_dialog.dart';

class TentangAplikasiScreen extends StatelessWidget {
  const TentangAplikasiScreen({super.key});

  static const _versi = '3.0.0';

  static const _fitur = <(IconData, String, String)>[
    (Icons.confirmation_number_outlined, 'Daftar dan beli tiket', 'Cari event lalu daftar langsung dari HP.'),
    (Icons.qr_code_2_rounded, 'Bayar dengan QRIS', 'Scan sekali, tiket aktif sendiri.'),
    (Icons.qr_code_scanner_rounded, 'Check-in QR', 'Tunjukkan QR, kehadiran langsung tercatat.'),
    (Icons.groups_2_outlined, 'Event tim', 'Daftarkan satu tim beserta anggotanya.'),
    (Icons.insights_outlined, 'Dashboard', 'Pantau pendaftar, kehadiran, dan pendapatan.'),
    (Icons.sync_rounded, 'Data langsung', 'Perubahan muncul tanpa perlu refresh.'),
  ];

  static const _keunggulan = <String>[
    'Data peserta dan kehadiran muncul langsung, tanpa refresh.',
    'Pendaftaran, pembayaran, dan check-in ada di satu aplikasi.',
    'Tiket tersimpan di HP dan tidak mudah hilang.',
  ];

  Future<void> _email(BuildContext context) async {
    try {
      final ok = await launchUrl(
        Uri(scheme: 'mailto', path: kontakEmail, queryParameters: {'subject': 'Pertanyaan tentang EventIn'}),
        mode: LaunchMode.externalApplication,
      );
      if (!ok && context.mounted) tampilPesan(context, 'Tidak dapat membuka aplikasi email.', galat: true);
    } catch (_) {
      if (!context.mounted) return;
      tampilPesan(context, 'Tidak dapat membuka aplikasi email.', galat: true);
    }
  }

  Widget _judul(String teks) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(teks, style: AppText.title),
      );

  BoxDecoration get _kartu => BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      );

  // Bagian atas: judul sambutan tanpa blok latar.
  Widget _kepala() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Selamat Datang di EventIn!',
          style: TextStyle(fontSize: 26, height: 1.2, fontWeight: FontWeight.bold, color: AppColors.primaryBlue),
        ),
        const SizedBox(height: 6),
        Text('Versi $_versi', style: AppText.small),
      ],
    );
  }

  Widget _kotakFitur((IconData, String, String) f) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _kartu,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.primaryBlue.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(f.$1, size: 20, color: AppColors.primaryBlue),
          ),
          const SizedBox(height: 12),
          Text(f.$2, style: AppText.subtitle),
          const SizedBox(height: 4),
          Text(f.$3, style: AppText.small.copyWith(height: 1.4)),
        ],
      ),
    );
  }

  // Dua kotak per baris dengan tinggi sama, walau jumlah baris teksnya berbeda.
  Widget _gridFitur() {
    final baris = <Widget>[];
    for (var i = 0; i < _fitur.length; i += 2) {
      if (i > 0) baris.add(const SizedBox(height: 12));
      baris.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _kotakFitur(_fitur[i])),
              const SizedBox(width: 12),
              Expanded(child: i + 1 < _fitur.length ? _kotakFitur(_fitur[i + 1]) : const SizedBox()),
            ],
          ),
        ),
      );
    }
    return Column(children: baris);
  }

  Widget _tujuan() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.primaryBlue.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(Icons.flag_rounded, size: 20, color: AppColors.primaryBlue),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Supaya event kampus berjalan lebih rapi. Peserta tidak perlu antre mendaftar, panitia tidak perlu '
              'mencatat di kertas, dan penyelenggara bisa melihat kondisi acaranya kapan saja.',
              style: AppText.body.copyWith(color: AppColors.textDark),
            ),
          ),
        ],
      ),
    );
  }

  Widget _keunggulanBaris(String teks) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(color: AppColors.successSoft, shape: BoxShape.circle),
            child: Icon(Icons.check_rounded, size: 16, color: AppColors.successDark),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(teks, style: AppText.body.copyWith(color: AppColors.textDark)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _kontak(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _kartu,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ada pertanyaan atau kendala? Lihat dulu halaman Bantuan. Kalau belum terjawab, kirim email ke kami.',
            style: AppText.body,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Icon(Icons.mail_outline_rounded, size: 18, color: AppColors.primaryBlue),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  kontakEmail,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textDark),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const BantuanScreen()),
                  ),
                  icon: const Icon(Icons.help_outline_rounded, size: 18),
                  label: const Text('Buka Bantuan'),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _email(context),
                  icon: const Icon(Icons.send_rounded, size: 16),
                  label: const Text('Kirim Email'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(46),
                    foregroundColor: AppColors.primaryBlue,
                    side: BorderSide(color: AppColors.primaryBlue),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tentang Aplikasi')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          children: [
            _kepala(),
            const SizedBox(height: 28),
            _judul('Deskripsi'),
            Text(
              'EventIn membantu mahasiswa menemukan event kampus, mendaftar, membayar, dan hadir dengan tiket digital. '
              'Penyelenggara bisa mengelola event dan melihat pesertanya tanpa pencatatan manual.',
              style: AppText.body,
            ),
            const SizedBox(height: 28),
            _judul('Fitur'),
            _gridFitur(),
            const SizedBox(height: 28),
            _judul('Tujuan Aplikasi'),
            _tujuan(),
            const SizedBox(height: 28),
            _judul('Keunggulan'),
            for (final k in _keunggulan) _keunggulanBaris(k),
            const SizedBox(height: 28),
            _judul('Kontak dan Dukungan'),
            _kontak(context),
            const SizedBox(height: 28),
            Center(
              child: Column(
                children: [
                  Text('Dibuat oleh tim PBLIF3-MB05', style: AppText.small),
                  const SizedBox(height: 2),
                  Text('Flutter, Laravel, dan MySQL', style: AppText.caption),
                  const SizedBox(height: 10),
                  Text('© 2026 EventIn', style: AppText.caption),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
