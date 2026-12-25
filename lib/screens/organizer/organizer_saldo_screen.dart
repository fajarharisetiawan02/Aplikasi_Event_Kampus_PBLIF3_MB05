import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/penarikan_model.dart';
import '../../services/auth_service.dart';
import '../../services/penarikan_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_text.dart';
import '../../widgets/app_input.dart';
import '../../widgets/state_views.dart';
import '../../widgets/app_dialog.dart';

// Saldo hasil penjualan tiket milik penyelenggara dan riwayat penarikannya.
// Penyelenggara mengajukan penarikan, lalu admin menyetujui dan mentransfernya.
class OrganizerSaldoScreen extends StatefulWidget {
  const OrganizerSaldoScreen({super.key});

  @override
  State<OrganizerSaldoScreen> createState() => _OrganizerSaldoScreenState();
}

class _OrganizerSaldoScreenState extends State<OrganizerSaldoScreen> {
  RingkasanSaldo? _data;
  bool _memuat = true;
  String? _galat;
  Timer? _segarOtomatis;

  @override
  void initState() {
    super.initState();
    _muat();
    // Status pengajuan (disetujui, dicairkan) berubah di sisi admin, jadi dicek berkala.
    _segarOtomatis = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) _muat(diam: true);
    });
  }

  @override
  void dispose() {
    _segarOtomatis?.cancel();
    super.dispose();
  }

  Future<void> _muat({bool diam = false}) async {
    if (!diam && mounted) setState(() => _memuat = _data == null);

    try {
      final hasil = await PenarikanService.saldoSaya();
      if (!mounted) return;
      setState(() {
        _data = hasil;
        _galat = null;
        _memuat = false;
      });
    } on AuthException catch (e) {
      if (!mounted || (diam && _data != null)) return; // pembaruan diam-diam: data lama dipertahankan
      setState(() {
        _galat = e.message;
        _memuat = false;
      });
    }
  }

  void _pesan(String teks, {bool galat = false, bool peringatan = false}) {
    if (!mounted) return;
    tampilPesan(context, teks, galat: galat, peringatan: peringatan);
  }

  Future<void> _ajukan(SaldoPenjualan saldo) async {
    final berhasil = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _FormTarik(saldo: saldo),
    );
    if (berhasil != true || !mounted) return;
    _pesan('Pengajuan penarikan dikirim. Menunggu persetujuan admin.');
    _muat(diam: true);
  }

  Future<void> _batalkan(Penarikan p) async {
    final yakin = await tampilKonfirmasi(
      context,
      judul: 'Batalkan pengajuan?',
      isi: 'Pengajuan ${rupiahPenuh(p.nominal)} akan dibatalkan dan saldonya kembali.',
      ikon: Icons.cancel_outlined,
      warna: AppColors.danger,
      labelYa: 'Batalkan',
      labelBatal: 'Tidak',
    );
    if (yakin != true) return;

    try {
      await PenarikanService.batalkan(p.id);
      if (!mounted) return;
      _pesan('Pengajuan dibatalkan', peringatan: true);
    } on AuthException catch (e) {
      if (!mounted) return;
      _pesan(e.message, galat: true);
    }
    _muat(diam: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Saldo penjualan')),
      body: SafeArea(child: _isi()),
    );
  }

  Widget _isi() {
    if (_memuat) return const Center(child: CircularProgressIndicator());

    final data = _data;
    if (data == null) {
      return EmptyState(
        icon: Icons.cloud_off_rounded,
        title: _galat ?? 'Saldo belum bisa dimuat',
        action: TextButton(onPressed: _muat, child: const Text('Coba lagi')),
      );
    }

    final s = data.saldo;

    return RefreshIndicator(
      onRefresh: () => _muat(diam: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          _kartuSaldo(s),
          const SizedBox(height: 14),
          _rincian(s),
          const SizedBox(height: 12),
          _aturan(s),
          const SizedBox(height: 22),
          Text('Riwayat penarikan', style: AppText.sectionTitle),
          const SizedBox(height: 12),
          if (data.riwayat.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
              decoration: _dekor(),
              child: Column(
                children: [
                  Icon(Icons.receipt_long_outlined, size: 40, color: AppColors.iconSoft),
                  const SizedBox(height: 8),
                  Text('Belum ada penarikan', style: AppText.subtitle),
                  const SizedBox(height: 2),
                  Text(
                    'Pengajuan penarikan akan muncul di sini.',
                    textAlign: TextAlign.center,
                    style: AppText.caption,
                  ),
                ],
              ),
            )
          else
            for (final p in data.riwayat)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _kartuRiwayat(p),
              ),
        ],
      ),
    );
  }

  BoxDecoration _dekor() => BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      );

  Widget _kartuSaldo(SaldoPenjualan s) {
    final bisaTarik = s.saldoTersedia >= s.minimumPenarikan && s.saldoTersedia > 0;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.biruTua, AppColors.primaryBlue],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.cahaya(AppColors.primaryBlue, 0.25),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.account_balance_wallet_outlined, size: 18, color: Colors.white.withValues(alpha: 0.85)),
              const SizedBox(width: 8),
              const Text('Saldo yang bisa ditarik', style: TextStyle(fontSize: 13, color: Colors.white70)),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              rupiahPenuh(s.saldoTersedia),
              style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: Colors.white),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton.icon(
              onPressed: bisaTarik ? () => _ajukan(s) : null,
              icon: const Icon(Icons.south_west_rounded, size: 18),
              label: const Text('Tarik saldo', style: TextStyle(fontWeight: FontWeight.w700)),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.primaryBlue,
                disabledBackgroundColor: Colors.white.withValues(alpha: 0.3),
                disabledForegroundColor: Colors.white70,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          if (!bisaTarik) ...[
            const SizedBox(height: 8),
            Text(
              s.saldoTersedia > 0
                  ? 'Saldo minimal untuk menarik ${rupiahPenuh(s.minimumPenarikan)}.'
                  : s.tertahan > 0
                      ? 'Belum ada saldo yang bisa ditarik. Dana dari event yang belum selesai baru bisa ditarik setelah eventnya selesai.'
                      : 'Belum ada saldo. Saldo bertambah saat tiket dari event yang sudah selesai terbayar.',
              style: const TextStyle(fontSize: 12, color: Colors.white70),
            ),
          ],
        ],
      ),
    );
  }

  Widget _barisRincian(String label, String nilai, {bool tebal = false, Color? warna}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(child: Text(label, style: AppText.small)),
          Text(
            nilai,
            style: TextStyle(
              fontSize: 13,
              fontWeight: tebal ? FontWeight.w800 : FontWeight.w600,
              color: warna ?? AppColors.textDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _rincian(SaldoPenjualan s) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: _dekor(),
      child: Column(
        children: [
          _barisRincian('Penjualan event yang sudah selesai', rupiahPenuh(s.pendapatanKotor)),
          if (s.adaBiaya)
            _barisRincian(
              'Biaya layanan (${s.biayaPersen.toStringAsFixed(s.biayaPersen % 1 == 0 ? 0 : 1)}%)',
              '-${rupiahPenuh(s.biayaLayanan)}',
              warna: AppColors.danger,
            ),
          _barisRincian('Sedang diproses', s.dalamProses == 0 ? rupiahPenuh(0) : '-${rupiahPenuh(s.dalamProses)}'),
          _barisRincian('Sudah dicairkan', s.sudahDicairkan == 0 ? rupiahPenuh(0) : '-${rupiahPenuh(s.sudahDicairkan)}'),
          Divider(height: 14, color: AppColors.divider),
          _barisRincian('Saldo tersedia', rupiahPenuh(s.saldoTersedia), tebal: true),
          if (s.tertahan > 0) ...[
            const SizedBox(height: 4),
            _barisRincian('Tertahan (event belum selesai)', rupiahPenuh(s.tertahan), warna: AppColors.warningDark),
          ],
        ],
      ),
    );
  }

  // Penjelasan aturan penarikan, supaya penyelenggara tahu kapan uangnya bisa ditarik dan cair.
  Widget _aturan(SaldoPenjualan s) {
    Widget baris(String teks) => Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.check_rounded, size: 16, color: AppColors.primaryBlue),
              const SizedBox(width: 6),
              Expanded(child: Text(teks, style: TextStyle(fontSize: 12, color: AppColors.textBody))),
            ],
          ),
        );

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: BoxDecoration(color: AppColors.infoSoft, borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline_rounded, size: 18, color: AppColors.primaryBlue),
              const SizedBox(width: 6),
              Text('Aturan penarikan', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textDark)),
            ],
          ),
          baris('Dana dari penjualan tiket bisa ditarik setelah event selesai.'),
          baris('Admin mencairkan paling lambat ${s.hariKerjaCair} hari kerja setelah pengajuan.'),
          baris('Minimal penarikan ${rupiahPenuh(s.minimumPenarikan)}.'),
        ],
      ),
    );
  }

  (String, Color, Color) _gayaStatus(StatusPenarikan s) {
    return switch (s) {
      StatusPenarikan.menunggu => ('Menunggu', AppColors.warningDark, AppColors.warningSoft),
      StatusPenarikan.disetujui => ('Disetujui', AppColors.primaryBlue, AppColors.infoSoft),
      StatusPenarikan.dicairkan => ('Dicairkan', AppColors.successDark, AppColors.successSoft),
      StatusPenarikan.ditolak => ('Ditolak', AppColors.dangerDark, AppColors.dangerSoft),
      StatusPenarikan.dibatalkan => ('Dibatalkan', AppColors.textBody, AppColors.surfaceMuted),
    };
  }

  String _keteranganStatus(Penarikan p) {
    switch (p.status) {
      case StatusPenarikan.menunggu:
        return 'Menunggu persetujuan admin';
      case StatusPenarikan.disetujui:
        return 'Disetujui, dana segera ditransfer';
      case StatusPenarikan.dicairkan:
        return p.referensi == null
            ? 'Ditransfer ${waktuPenarikan(p.dicairkan)}'
            : 'Ditransfer ${waktuPenarikan(p.dicairkan)}\nRef. transfer: ${p.referensi}';
      case StatusPenarikan.ditolak:
        return p.catatanAdmin == null ? 'Ditolak admin' : 'Ditolak: ${p.catatanAdmin}';
      case StatusPenarikan.dibatalkan:
        return 'Anda membatalkan pengajuan ini';
    }
  }

  Widget _kartuRiwayat(Penarikan p) {
    final (label, warna, latar) = _gayaStatus(p.status);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _dekor(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  rupiahPenuh(p.nominal),
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.textDark),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(color: latar, borderRadius: BorderRadius.circular(99)),
                child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: warna)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${p.bank} ${rekeningTerbaca(p.nomorRekening)} · a.n. ${p.atasNama}',
            style: AppText.small,
          ),
          const SizedBox(height: 4),
          Text(_keteranganStatus(p), style: AppText.caption),
          const SizedBox(height: 4),
          Text('Diajukan ${waktuPenarikan(p.dibuat)}', style: AppText.tiny),
          if (p.punyaTenggat && p.tenggat != null) ...[
            const SizedBox(height: 4),
            Text(
              p.terlambat
                  ? 'Melewati batas cair (${tanggalSingkat(p.tenggat)}). Hubungi admin jika belum diterima.'
                  : 'Maks. cair ${tanggalSingkat(p.tenggat)}',
              style: TextStyle(
                fontSize: 11,
                fontWeight: p.terlambat ? FontWeight.w600 : FontWeight.w400,
                color: p.terlambat ? AppColors.danger : AppColors.textHint,
              ),
            ),
          ],
          if (p.bisaDibatalkan) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => _batalkan(p),
                icon: Icon(Icons.close_rounded, size: 16, color: AppColors.dangerDark),
                label: Text('Batalkan', style: TextStyle(color: AppColors.dangerDark, fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// Formulir pengajuan penarikan di lembar bawah. Menutup dengan true kalau pengajuan terkirim.
class _FormTarik extends StatefulWidget {
  final SaldoPenjualan saldo;

  const _FormTarik({required this.saldo});

  @override
  State<_FormTarik> createState() => _FormTarikState();
}

class _FormTarikState extends State<_FormTarik> {
  static const _daftarBank = [
    'BCA', 'BNI', 'BRI', 'Mandiri', 'BSI', 'CIMB Niaga', 'Permata', 'BTN', 'SeaBank', 'Jago',
    'GoPay', 'OVO', 'DANA', 'ShopeePay', 'LinkAja',
  ];

  final _kunci = GlobalKey<FormState>();
  final _nominal = TextEditingController();
  final _rekening = TextEditingController();
  final _namaPemilik = TextEditingController();
  String? _bank;
  bool _kirim = false;
  String? _galat;

  @override
  void initState() {
    super.initState();
    // Nama pemilik rekening biasanya sama dengan nama akun.
    _namaPemilik.text = AuthService.currentUser?.nama ?? '';
  }

  @override
  void dispose() {
    _nominal.dispose();
    _rekening.dispose();
    _namaPemilik.dispose();
    super.dispose();
  }

  int get _angka => int.tryParse(_nominal.text.replaceAll('.', '')) ?? 0;

  void _isiSemua() {
    final teks = widget.saldo.saldoTersedia.toString();
    _nominal.text = teks.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');
    setState(() {});
  }

  String? _cekNominal(String? v) {
    final n = _angka;
    if (n == 0) return 'Isi nominal penarikan';
    if (n < widget.saldo.minimumPenarikan) return 'Minimal ${rupiahPenuh(widget.saldo.minimumPenarikan)}';
    if (n > widget.saldo.saldoTersedia) return 'Melebihi saldo (${rupiahPenuh(widget.saldo.saldoTersedia)})';
    return null;
  }

  Future<void> _kirimForm() async {
    if (!(_kunci.currentState?.validate() ?? false)) return;

    setState(() {
      _kirim = true;
      _galat = null;
    });

    try {
      await PenarikanService.ajukan(
        nominal: _angka,
        bank: _bank!,
        nomorRekening: _rekening.text.trim(),
        atasNama: _namaPemilik.text.trim(),
      );
      if (mounted) Navigator.pop(context, true);
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _kirim = false;
        _galat = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bawah = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 8, 20, 20 + bawah),
      child: SingleChildScrollView(
        child: Form(
          key: _kunci,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(color: AppColors.divider, borderRadius: BorderRadius.circular(4)),
                ),
              ),
              Text('Tarik saldo', style: AppText.title),
              const SizedBox(height: 2),
              Text('Saldo tersedia ${rupiahPenuh(widget.saldo.saldoTersedia)}', style: AppText.small),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nominal,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, _FormatRibuan()],
                decoration: appInput(
                  label: 'Nominal penarikan',
                  hint: '0',
                  icon: Icons.payments_outlined,
                  suffix: TextButton(onPressed: _isiSemua, child: const Text('Semua')),
                ),
                validator: _cekNominal,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _bank,
                isExpanded: true,
                menuMaxHeight: 320,
                decoration: appInput(label: 'Bank atau e-wallet', icon: Icons.account_balance_outlined),
                items: [for (final b in _daftarBank) DropdownMenuItem(value: b, child: Text(b))],
                onChanged: (v) => setState(() => _bank = v),
                validator: (v) => v == null ? 'Pilih bank atau e-wallet tujuan' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _rekening,
                keyboardType: TextInputType.number,
                maxLength: 25,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: appInput(
                  label: 'Nomor rekening atau e-wallet',
                  icon: Icons.numbers_rounded,
                  sembunyikanCounter: true,
                ),
                validator: (v) {
                  final t = (v ?? '').trim();
                  if (t.isEmpty) return 'Isi nomor rekening';
                  if (t.length < 5) return 'Nomor terlalu pendek';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _namaPemilik,
                textCapitalization: TextCapitalization.words,
                maxLength: 80,
                decoration: appInput(
                  label: 'Atas nama',
                  icon: Icons.person_outline_rounded,
                  sembunyikanCounter: true,
                ),
                validator: (v) => (v ?? '').trim().length < 2 ? 'Isi nama pemilik rekening' : null,
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.infoSoft, borderRadius: BorderRadius.circular(12)),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline_rounded, size: 18, color: AppColors.primaryBlue),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Pastikan data rekening benar. Admin memeriksa lalu mentransfer dananya paling lambat ${widget.saldo.hariKerjaCair} hari kerja.',
                        style: TextStyle(fontSize: 12, color: AppColors.textBody),
                      ),
                    ),
                  ],
                ),
              ),
              if (_galat != null) ...[
                const SizedBox(height: 10),
                Text(_galat!, style: TextStyle(fontSize: 13, color: AppColors.danger)),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _kirim ? null : _kirimForm,
                  child: _kirim
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                        )
                      : const Text('Ajukan penarikan', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Menulis angka dengan titik ribuan saat diketik: 1500000 menjadi 1.500.000.
class _FormatRibuan extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue lama, TextEditingValue baru) {
    final angka = baru.text.replaceAll('.', '');
    if (angka.isEmpty) return baru.copyWith(text: '');

    final teks = angka.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');
    return TextEditingValue(text: teks, selection: TextSelection.collapsed(offset: teks.length));
  }
}
