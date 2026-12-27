import 'package:flutter/material.dart';
import '../../models/kembali_mahasiswa_model.dart';
import '../../models/penarikan_model.dart';
import '../../services/auth_service.dart';
import '../../services/kembali_mahasiswa_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_text.dart';
import '../../widgets/app_dialog.dart';
import '../../widgets/app_input.dart';

// Penyelenggara meminta kembali menjadi mahasiswa. Hanya admin yang mencabut perannya.
class KembaliMahasiswaScreen extends StatefulWidget {
  const KembaliMahasiswaScreen({super.key});

  @override
  State<KembaliMahasiswaScreen> createState() => _KembaliMahasiswaScreenState();
}

class _KembaliMahasiswaScreenState extends State<KembaliMahasiswaScreen> {
  final _form = GlobalKey<FormState>();
  final _alasan = TextEditingController();

  RingkasanKembali? _data;
  String? _galat;
  bool _memuat = true;
  bool _kirim = false;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    _alasan.dispose();
    super.dispose();
  }

  Future<void> _muat() async {
    setState(() {
      _memuat = true;
      _galat = null;
    });
    try {
      final data = await KembaliMahasiswaService.ringkasan();
      if (!mounted) return;
      setState(() {
        _data = data;
        _memuat = false;
      });
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _galat = e.message;
        _memuat = false;
      });
    }
  }

  Future<void> _ajukan() async {
    if (!(_form.currentState?.validate() ?? false)) return;

    final yakin = await tampilKonfirmasi(
      context,
      judul: 'Kirim permintaan?',
      isi: 'Setelah disetujui admin, akun Anda kembali menjadi mahasiswa dan tidak bisa mengelola event.',
      labelYa: 'Kirim',
    );
    if (!yakin || !mounted) return;

    setState(() => _kirim = true);
    try {
      await KembaliMahasiswaService.ajukan(_alasan.text.trim());
      if (!mounted) return;
      _alasan.clear();
      tampilPesan(context, 'Permintaan dikirim. Menunggu keputusan admin.');
      await _muat();
    } on AuthException catch (e) {
      if (mounted) tampilPesan(context, e.message);
    } finally {
      if (mounted) setState(() => _kirim = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Kembali jadi mahasiswa')),
      body: SafeArea(child: _isi()),
    );
  }

  Widget _isi() {
    if (_memuat) return const Center(child: CircularProgressIndicator());
    if (_galat != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_galat!, textAlign: TextAlign.center, style: TextStyle(color: AppColors.textMuted)),
              const SizedBox(height: 12),
              ElevatedButton(onPressed: _muat, child: const Text('Coba lagi')),
            ],
          ),
        ),
      );
    }

    final d = _data!;
    final menunggu = d.permintaan?.menunggu ?? false;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Syarat sebelum kembali', style: AppText.pageTitle),
            const SizedBox(height: 4),
            Text(
              'Event yang sudah berjalan dan saldo harus beres lebih dulu. Data event lama tetap tersimpan.',
              style: AppText.caption,
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16)),
              child: Column(
                children: [
                  _syarat(
                    d.eventBerjalan == 0,
                    d.eventBerjalan == 0
                        ? 'Tidak ada event yang belum selesai'
                        : '${d.eventBerjalan} event belum selesai',
                  ),
                  const SizedBox(height: 12),
                  _syarat(
                    d.saldo == 0,
                    d.saldo == 0 ? 'Tidak ada saldo yang belum ditarik' : 'Saldo ${rupiahPenuh(d.saldo)} belum ditarik',
                  ),
                ],
              ),
            ),
            if (d.permintaan != null && !menunggu) ...[
              const SizedBox(height: 14),
              _hasilTerakhir(d.permintaan!),
            ],
            const SizedBox(height: 20),
            if (menunggu)
              _kotak(
                Icons.hourglass_empty_rounded,
                'Permintaan Anda sedang diperiksa admin.',
                AppColors.warningSoft,
                AppColors.warningDark,
              )
            else ...[
              Text('Alasan', style: AppText.itemTitle),
              const SizedBox(height: 8),
              TextFormField(
                controller: _alasan,
                maxLines: 4,
                maxLength: 500,
                textCapitalization: TextCapitalization.sentences,
                decoration: appInput(hint: 'Tulis alasan Anda kembali menjadi mahasiswa'),
                validator: (v) => (v ?? '').trim().length < 3 ? 'Isi alasan minimal 3 karakter' : null,
              ),
              if (!d.bisaDiajukan) ...[
                const SizedBox(height: 4),
                Text('Selesaikan event dan tarik saldo terlebih dahulu.', style: AppText.caption),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: (!d.bisaDiajukan || _kirim) ? null : _ajukan,
                  child: _kirim
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                        )
                      : const Text('Kirim permintaan', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _syarat(bool beres, String teks) {
    final warna = beres ? AppColors.success : AppColors.accentOrange;
    return Row(
      children: [
        Icon(beres ? Icons.check_circle_rounded : Icons.error_outline_rounded, size: 20, color: warna),
        const SizedBox(width: 10),
        Expanded(child: Text(teks, style: AppText.subtitle)),
      ],
    );
  }

  Widget _hasilTerakhir(PermintaanKembali p) {
    final disetujui = p.status == 'disetujui';
    final alasan = p.alasanAdmin == null ? '' : ' Alasan: ${p.alasanAdmin}';
    return _kotak(
      disetujui ? Icons.check_circle_outline_rounded : Icons.info_outline_rounded,
      disetujui ? 'Permintaan terakhir disetujui.' : 'Permintaan terakhir ditolak.$alasan',
      disetujui ? AppColors.infoSoft : AppColors.warningSoft,
      disetujui ? AppColors.primaryBlue : AppColors.warningDark,
    );
  }

  Widget _kotak(IconData ikon, String teks, Color latar, Color warna) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: latar, borderRadius: BorderRadius.circular(12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ikon, size: 18, color: warna),
          const SizedBox(width: 8),
          Expanded(child: Text(teks, style: TextStyle(fontSize: 12, color: warna, height: 1.4))),
        ],
      ),
    );
  }
}
