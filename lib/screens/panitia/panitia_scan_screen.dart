import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../models/panitia_model.dart';
import '../../services/auth_service.dart';
import '../../services/panitia_service.dart';
import '../../utils/app_colors.dart';
import '../auth/login_screen.dart';
import '../../utils/app_text.dart';
import '../../widgets/app_dialog.dart';
import '../../widgets/floating_bottom_nav.dart';

// Layar akun panitia: Scan dan Daftar Hadir.
class PanitiaScanScreen extends StatefulWidget {
  const PanitiaScanScreen({super.key});

  @override
  State<PanitiaScanScreen> createState() => _PanitiaScanScreenState();
}

class _PanitiaScanScreenState extends State<PanitiaScanScreen> {
  static Color get _hijau => AppColors.successDark;
  static Color get _hijauMuda => AppColors.successSoft;
  static Color get _merah => AppColors.dangerDark;
  static Color get _merahMuda => AppColors.dangerSoft;
  static Color get _kuning => AppColors.warningDark;
  static Color get _kuningMuda => AppColors.warningSoft;

  // Hanya membaca QR dan memeriksa lebih sering, supaya kode cepat terbaca.
  final MobileScannerController _controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
    detectionTimeoutMs: 100,
  );
  final AudioPlayer _suara = AudioPlayer();

  // Menu bawah: 0 = Scan, 1 = Daftar Hadir.
  static const _menu = [
    NavItemData(Icons.qr_code_scanner_rounded, Icons.qr_code_scanner_rounded, 'Scan'),
    NavItemData(Icons.fact_check_outlined, Icons.fact_check_rounded, 'Daftar Hadir'),
  ];

  int _tab = 0;
  bool _sibuk = false;
  bool _memeriksa = false; // tampil selama menunggu jawaban server
  PanitiaRingkasan? _ringkasan;
  String? _galatMuat;

  @override
  void initState() {
    super.initState();
    _muatRingkasan();
  }

  @override
  void dispose() {
    _controller.dispose();
    _suara.dispose();
    super.dispose();
  }

  Future<void> _muatRingkasan() async {
    try {
      final data = await PanitiaService.infoEvent();
      if (mounted) {
        setState(() {
          _ringkasan = data;
          _galatMuat = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _galatMuat = '$e');
    }
  }

  Future<void> _keluar() async {
    final yakin = await tampilKonfirmasi(
      context,
      judul: 'Keluar dari akun?',
      isi: 'Anda perlu masuk lagi untuk memindai tiket.',
      ikon: Icons.logout_rounded,
      warna: AppColors.danger,
      labelYa: 'Keluar',
    );
    if (yakin != true) return;

    await AuthService.logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  void _onDetect(BarcodeCapture capture) {
    if (_sibuk) return;

    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue;
      if (value != null && value.isNotEmpty) {
        _proses(value);
        break;
      }
    }
  }

  Future<void> _proses(String kode) async {
    if (_sibuk) return;
    _sibuk = true;
    _controller.stop().catchError((_) {});
    // Tanda langsung begitu QR terbaca.
    HapticFeedback.selectionClick();
    if (mounted) setState(() => _memeriksa = true);

    HasilScan? hasil;
    String? galat;
    try {
      hasil = await PanitiaService.scan(kode);
      final baru = hasil.ringkasan;
      if (baru != null && mounted) setState(() => _ringkasan = baru);
    } catch (e) {
      galat = '$e';
    }

    if (mounted) setState(() => _memeriksa = false);

    if (mounted) {
      _umpanBalik(hasil?.jenis == JenisScan.berhasil);
      await _tampilkan(hasil, galat);
    }

    _sibuk = false;
    if (mounted) _controller.start().catchError((_) {});
  }

  // Bunyi "tit" saat berhasil dan "tit-tit" rendah saat gagal.
  Future<void> _bunyi(bool berhasil) async {
    try {
      await _suara.stop();
      await _suara.play(AssetSource(berhasil ? 'suara/scan_berhasil.wav' : 'suara/scan_gagal.wav'));
    } catch (_) {
      // Tanpa bunyi pun check-in tetap berjalan.
    }
  }

  // Bunyi dan getar beda untuk berhasil dan gagal.
  Future<void> _umpanBalik(bool berhasil) async {
    unawaited(_bunyi(berhasil));
    try {
      if (berhasil) {
        await HapticFeedback.mediumImpact();
        return;
      }
      await HapticFeedback.vibrate();
      await Future.delayed(const Duration(milliseconds: 250));
      await HapticFeedback.vibrate();
    } catch (_) {
      // Perangkat tanpa getar: abaikan saja.
    }
  }

  Future<void> _kodeManual() async {
    // Controller dimiliki dialog sendiri supaya dibuang setelah dialog benar-benar tertutup.
    final kode = await showDialog<String>(
      context: context,
      builder: (_) => const _DialogKodeManual(),
    );

    if (kode != null && kode.trim().isNotEmpty) _proses(kode.trim());
  }

  // Kamera dimatikan saat di tab Daftar Hadir dan dinyalakan lagi saat kembali ke Scan.
  void _pindahTab(int i) {
    if (i == _tab) return;
    setState(() => _tab = i);
    if (i == 0) {
      _muatRingkasan();
      if (!_sibuk) _controller.start().catchError((_) {});
    } else {
      _controller.stop().catchError((_) {});
    }
  }

  ({IconData ikon, Color warna, Color latar, String judul}) _gaya(JenisScan j) {
    switch (j) {
      case JenisScan.berhasil:
        return (ikon: Icons.check_rounded, warna: _hijau, latar: _hijauMuda, judul: 'Check-in berhasil');
      case JenisScan.sudahDipakai:
        return (ikon: Icons.error_outline_rounded, warna: _kuning, latar: _kuningMuda, judul: 'Tiket sudah dipakai');
      case JenisScan.belumLunas:
        return (ikon: Icons.payments_outlined, warna: _kuning, latar: _kuningMuda, judul: 'Belum lunas');
      case JenisScan.eventLain:
        return (ikon: Icons.event_busy_outlined, warna: _kuning, latar: _kuningMuda, judul: 'Tiket event lain');
      case JenisScan.bukanHariEvent:
        return (ikon: Icons.event_busy_outlined, warna: _kuning, latar: _kuningMuda, judul: 'Bukan hari event');
      case JenisScan.dibatalkan:
        return (ikon: Icons.close_rounded, warna: _merah, latar: _merahMuda, judul: 'Tiket dibatalkan');
      case JenisScan.tidakDikenali:
        return (ikon: Icons.close_rounded, warna: _merah, latar: _merahMuda, judul: 'QR tidak dikenali');
    }
  }

  Future<void> _tampilkan(HasilScan? h, String? galat) {
    final gaya = h == null
        ? (ikon: Icons.cloud_off_rounded, warna: _merah, latar: _merahMuda, judul: 'Gagal memproses')
        : _gaya(h.jenis);
    final pesan = h?.pesan ?? galat ?? '';
    final baris = <MapEntry<String, String>>[
      if (h?.nama != null) MapEntry('Nama', h!.nama!),
      if (h?.nim != null && h!.nim!.isNotEmpty) MapEntry('NIM', h.nim!),
      if (h?.namaJenis != null) MapEntry('Jenis', h!.namaJenis!),
      if (h?.kode != null) MapEntry('Tiket', h!.kode!),
    ];
    final r = h?.jenis == JenisScan.berhasil ? h!.ringkasan : null;

    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(color: AppColors.divider, borderRadius: BorderRadius.circular(2)),
              ),
              const SizedBox(height: 16),
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(color: gaya.latar, shape: BoxShape.circle),
                child: Icon(gaya.ikon, size: 28, color: gaya.warna),
              ),
              const SizedBox(height: 12),
              Text(gaya.judul, style: AppText.title),
              const SizedBox(height: 4),
              Text(pesan, textAlign: TextAlign.center, style: AppText.caption),
              if (baris.isNotEmpty) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(16)),
                  child: Column(
                    children: [
                      for (final b in baris)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              SizedBox(width: 52, child: Text(b.key, style: AppText.caption)),
                              Expanded(
                                child: Text(
                                  b.value,
                                  textAlign: TextAlign.right,
                                  style: AppText.itemTitle,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              if (r != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(16)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${r.hadir} dari ${r.total} peserta sudah check-in',
                        style: AppText.label,
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: r.total == 0 ? 0 : r.hadir / r.total,
                          minHeight: 6,
                          backgroundColor: AppColors.infoSoft,
                          valueColor: AlwaysStoppedAnimation(AppColors.primaryBlue),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Scan berikutnya', style: TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = _ringkasan;

    return PopScope(
      // Tombol kembali di tab Daftar Hadir mengembalikan ke tab Scan, bukan keluar dari aplikasi.
      canPop: _tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _pindahTab(0);
      },
      child: Scaffold(
      backgroundColor: _tab == 0 ? Colors.black : AppColors.background,
      // Keyboard dari dialog kode manual tidak boleh mengubah ukuran area kamera.
      resizeToAvoidBottomInset: false,
      bottomNavigationBar: FloatingBottomNav(items: _menu, currentIndex: _tab, onTap: _pindahTab),
      body: IndexedStack(
        index: _tab,
        sizing: StackFit.expand,
        children: [
      Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            errorBuilder: (context, error) {
              return Container(
                color: AppColors.surfaceMuted,
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.no_photography_outlined, size: 60, color: Colors.blueGrey),
                      const SizedBox(height: 16),
                      const Text('Kamera tidak dapat dibuka', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Text(error.errorCode.message, textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      ElevatedButton(onPressed: () => _controller.start(), child: const Text('Coba Lagi')),
                      TextButton(onPressed: _kodeManual, child: const Text('Masukkan kode manual')),
                    ],
                  ),
                ),
              );
            },
          ),

          if (_memeriksa)
            Positioned.fill(
              child: ColoredBox(
                color: Colors.black.withValues(alpha: 0.55),
                child: const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(color: Colors.white),
                      SizedBox(height: 14),
                      Text('Memeriksa tiket...', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ),
            ),

          IgnorePointer(
            child: Center(
              child: Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.lightBlue, width: 3),
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            ),
          ),

          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 12, 8, 14),
              color: Colors.black.withValues(alpha: 0.6),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Scan tiket', style: TextStyle(fontSize: 12, color: Colors.white70)),
                        const SizedBox(height: 2),
                        Text(
                          r?.judul ?? AuthService.currentUser?.panitiaEvent ?? 'Memuat event...',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                        if (r != null) ...[
                          const SizedBox(height: 4),
                          GestureDetector(
                            onTap: () => _pindahTab(1),
                            child: Text(
                              '${r.hadir} dari ${r.total} peserta sudah check-in',
                              style: const TextStyle(fontSize: 12, color: Colors.white70),
                            ),
                          ),
                        ] else if (_galatMuat != null) ...[
                          const SizedBox(height: 4),
                          GestureDetector(
                            onTap: _muatRingkasan,
                            child: const Text('Gagal memuat event. Ketuk untuk coba lagi.', style: TextStyle(fontSize: 12, color: Colors.white70)),
                          ),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Keluar',
                    icon: const Icon(Icons.logout_rounded, color: Colors.white),
                    onPressed: _keluar,
                  ),
                ],
              ),
            ),
          ),

          Positioned(
            left: 20,
            right: 20,
            bottom: 20,
            child: SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.65), borderRadius: BorderRadius.circular(16)),
                    child: const Text(
                      'Arahkan kamera ke QR tiket di HP peserta untuk check-in',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white, fontSize: 13),
                    ),
                  ),
                  TextButton(
                    onPressed: _kodeManual,
                    child: const Text('Masukkan kode manual', style: TextStyle(color: Colors.white70, fontSize: 12)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
          // Tab dibuang saat ditinggalkan supaya refresh otomatisnya berhenti.
          _tab == 1 ? _DaftarHadirScreen(onKeluar: _keluar) : const SizedBox.shrink(),
        ],
      ),
      ),
    );
  }
}

// Daftar peserta yang sudah check-in (tab kedua layar panitia).
class _DaftarHadirScreen extends StatefulWidget {
  final VoidCallback onKeluar;

  const _DaftarHadirScreen({required this.onKeluar});

  @override
  State<_DaftarHadirScreen> createState() => _DaftarHadirScreenState();
}

class _DaftarHadirScreenState extends State<_DaftarHadirScreen> {
  List<PesertaHadir> _data = [];
  bool _memuat = true;
  String? _galat;

  // Daftar hadir dimuat ulang diam-diam supaya check-in dari panitia lain ikut tampil.
  static const _jedaSegar = Duration(seconds: 10);
  Timer? _segarOtomatis;
  bool _sedangSegar = false;

  @override
  void initState() {
    super.initState();
    _muat();
    _segarOtomatis = Timer.periodic(_jedaSegar, (_) => _segarkanDiam());
  }

  @override
  void dispose() {
    _segarOtomatis?.cancel();
    super.dispose();
  }

  // Pembaruan di latar: tanpa indikator memuat, galat diabaikan dan data lama tetap tampil.
  Future<void> _segarkanDiam() async {
    if (_sedangSegar || _memuat || !mounted) return;
    _sedangSegar = true;
    try {
      final data = await PanitiaService.daftarHadir();
      if (mounted) setState(() => _data = data);
    } catch (_) {
      // Diabaikan, dicoba lagi nanti.
    } finally {
      _sedangSegar = false;
    }
  }

  Future<void> _muat() async {
    setState(() {
      _memuat = true;
      _galat = null;
    });
    try {
      final data = await PanitiaService.daftarHadir();
      if (mounted) setState(() => _data = data);
    } catch (e) {
      if (mounted) setState(() => _galat = '$e');
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        // Warna dibuat eksplisit karena bawaan tema putih.
        foregroundColor: AppColors.textDark,
        iconTheme: IconThemeData(color: AppColors.textDark),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            tooltip: 'Keluar',
            icon: Icon(Icons.logout_rounded, color: AppColors.textDark),
            onPressed: widget.onKeluar,
          ),
        ],
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          'Sudah check-in (${_data.length})',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textDark),
        ),
      ),
      body: _memuat
          ? const Center(child: CircularProgressIndicator())
          : _galat != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_galat!, style: TextStyle(color: AppColors.textMuted)),
                      TextButton(onPressed: _muat, child: const Text('Coba lagi')),
                    ],
                  ),
                )
              : _data.isEmpty
                  ? Center(child: Text('Belum ada peserta yang check-in', style: TextStyle(color: AppColors.textMuted)))
                  : RefreshIndicator(
                      onRefresh: _muat,
                      child: ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: _data.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, i) {
                          final p = _data[i];
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16)),
                            child: Row(
                              children: [
                                Icon(Icons.check_circle_rounded, color: AppColors.success, size: 20),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(p.nama, style: AppText.subtitle),
                                      if ((p.nim != null && p.nim!.isNotEmpty) || p.namaJenis != null)
                                        Text(
                                          [
                                            if (p.nim != null && p.nim!.isNotEmpty) p.nim!,
                                            if (p.namaJenis != null) p.namaJenis!,
                                          ].join(' • '),
                                          style: AppText.caption,
                                        ),
                                    ],
                                  ),
                                ),
                                Text(p.kode, style: TextStyle(fontSize: 11, color: AppColors.textHint)),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}

// Dialog untuk mengetik kode tiket secara manual (cadangan kalau kamera tidak bisa memindai).
class _DialogKodeManual extends StatefulWidget {
  const _DialogKodeManual();

  @override
  State<_DialogKodeManual> createState() => _DialogKodeManualState();
}

class _DialogKodeManualState extends State<_DialogKodeManual> {
  final TextEditingController _isi = TextEditingController();

  @override
  void dispose() {
    _isi.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DialogKartu(
      ikon: Icons.keyboard_alt_outlined,
      title: const Text('Masukkan kode tiket'),
      content: TextField(
        controller: _isi,
        autofocus: true,
        textCapitalization: TextCapitalization.characters,
        textInputAction: TextInputAction.done,
        decoration: const InputDecoration(hintText: 'EVT-XXXXXXXX'),
        onSubmitted: (v) => Navigator.pop(context, v),
      ),
      actions: [
        tombolBatal(() => Navigator.pop(context)),
        tombolUtama(() => Navigator.pop(context, _isi.text), 'Cek'),
      ],
    );
  }
}
