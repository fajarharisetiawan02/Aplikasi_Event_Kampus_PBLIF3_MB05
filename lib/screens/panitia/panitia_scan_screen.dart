import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../models/panitia_model.dart';
import '../../services/auth_service.dart';
import '../../services/panitia_service.dart';
import '../../utils/app_colors.dart';
import '../auth/login_screen.dart';
import '../../utils/app_text.dart';

// Satu-satunya layar akun panitia: memindai QR tiket untuk event yang dijaga.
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

  final MobileScannerController _controller = MobileScannerController();

  bool _sibuk = false;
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

    HasilScan? hasil;
    String? galat;
    try {
      hasil = await PanitiaService.scan(kode);
      final baru = hasil.ringkasan;
      if (baru != null && mounted) setState(() => _ringkasan = baru);
    } catch (e) {
      galat = '$e';
    }

    if (mounted) await _tampilkan(hasil, galat);

    _sibuk = false;
    if (mounted) _controller.start().catchError((_) {});
  }

  Future<void> _kodeManual() async {
    // Controller dimiliki dialog sendiri supaya dibuang setelah dialog benar-benar tertutup.
    final kode = await showDialog<String>(
      context: context,
      builder: (_) => const _DialogKodeManual(),
    );

    if (kode != null && kode.trim().isNotEmpty) _proses(kode.trim());
  }

  void _daftarHadir() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => const _DaftarHadirScreen()));
  }

  // ===== Hasil scan =====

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
        child: Padding(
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

  // ===== Tampilan =====

  @override
  Widget build(BuildContext context) {
    final r = _ringkasan;

    return Scaffold(
      backgroundColor: Colors.black,
      // Keyboard dari dialog kode manual tidak boleh mengubah ukuran area kamera.
      resizeToAvoidBottomInset: false,
      body: Stack(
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

          // Bingkai panduan QR.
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

          // Event yang dijaga + menu.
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
                          Text(
                            '${r.hadir} dari ${r.total} peserta sudah check-in',
                            style: const TextStyle(fontSize: 12, color: Colors.white70),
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
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert_rounded, color: Colors.white),
                    onSelected: (v) {
                      if (v == 'hadir') {
                        _daftarHadir();
                      } else {
                        _keluar();
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'hadir', child: Text('Daftar hadir')),
                      PopupMenuItem(value: 'keluar', child: Text('Keluar')),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Petunjuk.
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
    );
  }
}

// Daftar peserta yang sudah check-in.
class _DaftarHadirScreen extends StatefulWidget {
  const _DaftarHadirScreen();

  @override
  State<_DaftarHadirScreen> createState() => _DaftarHadirScreenState();
}

class _DaftarHadirScreenState extends State<_DaftarHadirScreen> {
  List<PesertaHadir> _data = [];
  bool _memuat = true;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muat();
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
        // Warna teks dan tombol kembali dibuat eksplisit; bawaan tema berwarna putih sehingga tak terlihat di latar putih.
        foregroundColor: AppColors.textDark,
        iconTheme: IconThemeData(color: AppColors.textDark),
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
    return AlertDialog(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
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
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
        TextButton(onPressed: () => Navigator.pop(context, _isi.text), child: const Text('Cek')),
      ],
    );
  }
}
