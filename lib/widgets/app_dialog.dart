import 'package:flutter/material.dart';
import '../utils/app_colors.dart';

// Toast, dialog konfirmasi, dan popup berhasil.

OverlayEntry? _toastAktif;

void tampilPesan(BuildContext context, String teks, {bool galat = false, bool peringatan = false, String? judul}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;

  if (_toastAktif?.mounted ?? false) _toastAktif!.remove();

  late final OverlayEntry entri;
  entri = OverlayEntry(
    builder: (_) => _Toast(
      judul: judul ?? (galat ? 'Gagal' : (peringatan ? 'Perhatian' : 'Berhasil')),
      teks: teks,
      warna: galat ? AppColors.danger : (peringatan ? AppColors.warningDark : AppColors.success),
      ikon: galat ? Icons.close_rounded : (peringatan ? Icons.priority_high_rounded : Icons.check_rounded),
      onSelesai: () {
        if (entri.mounted) entri.remove();
        if (identical(_toastAktif, entri)) _toastAktif = null;
      },
    ),
  );
  _toastAktif = entri;
  overlay.insert(entri);
}

class _Toast extends StatefulWidget {
  final String judul;
  final String teks;
  final Color warna;
  final IconData ikon;
  final VoidCallback onSelesai;

  const _Toast({
    required this.judul,
    required this.teks,
    required this.warna,
    required this.ikon,
    required this.onSelesai,
  });

  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> with TickerProviderStateMixin {
  late final AnimationController _masuk = AnimationController(vsync: this, duration: const Duration(milliseconds: 260));
  late final AnimationController _waktu = AnimationController(vsync: this, duration: const Duration(seconds: 4));
  bool _menutup = false;

  @override
  void initState() {
    super.initState();
    _masuk.forward();
    _waktu.forward().whenComplete(_tutup);
  }

  Future<void> _tutup() async {
    if (_menutup || !mounted) return;
    _menutup = true;
    _waktu.stop();
    await _masuk.reverse();
    widget.onSelesai();
  }

  @override
  void dispose() {
    _masuk.dispose();
    _waktu.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final lengkung = CurvedAnimation(parent: _masuk, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
    final lebar = media.size.width >= 480 ? 420.0 : media.size.width - 32;

    return Positioned(
      top: media.padding.top + 12,
      left: (media.size.width - lebar) / 2,
      width: lebar,
      child: FadeTransition(
        opacity: lengkung,
        child: SlideTransition(
          position: Tween<Offset>(begin: const Offset(0, -0.4), end: Offset.zero).animate(lengkung),
          // Geser ke atas atau ke samping untuk menutup.
          child: Dismissible(
            key: const ValueKey('toast'),
            direction: DismissDirection.up,
            onDismissed: (_) {
              _menutup = true;
              widget.onSelesai();
            },
            child: Material(
              color: AppColors.surface,
              elevation: 10,
              shadowColor: Colors.black.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(16),
              clipBehavior: Clip.antiAlias,
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.divider),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 14, 8, 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: widget.warna.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(widget.ikon, size: 20, color: widget.warna),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.judul,
                                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.textDark),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  widget.teks,
                                  style: TextStyle(fontSize: 13, height: 1.35, color: AppColors.textMuted),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: _tutup,
                            tooltip: 'Tutup',
                            visualDensity: VisualDensity.compact,
                            icon: Icon(Icons.close_rounded, size: 18, color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                    AnimatedBuilder(
                      animation: _waktu,
                      builder: (context, _) => LinearProgressIndicator(
                        value: 1 - _waktu.value,
                        minHeight: 3,
                        color: widget.warna,
                        backgroundColor: AppColors.divider,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Kartu dialog seragam: ikon berwarna, judul, isi, dan tombol di kanan bawah.
class DialogKartu extends StatelessWidget {
  final IconData ikon;
  final Color? warna;
  final Widget title;
  final Widget content;
  final List<Widget> actions;

  const DialogKartu({
    super.key,
    required this.title,
    required this.content,
    required this.actions,
    this.ikon = Icons.help_outline_rounded,
    this.warna,
  });

  @override
  Widget build(BuildContext context) {
    final w = warna ?? AppColors.primaryBlue;

    return Dialog(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(color: w.withValues(alpha: 0.13), borderRadius: BorderRadius.circular(12)),
                    child: Icon(ikon, size: 22, color: w),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: DefaultTextStyle(
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.textDark),
                      child: title,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              DefaultTextStyle(
                style: TextStyle(fontSize: 14, height: 1.45, color: AppColors.textMuted),
                child: content,
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  for (var i = 0; i < actions.length; i++) ...[
                    if (i > 0) const SizedBox(width: 10),
                    Expanded(child: actions[i]),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget tombolBatal(VoidCallback? onPressed, {String label = 'Batal'}) {
  return OutlinedButton(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      foregroundColor: AppColors.textDark,
      side: BorderSide(color: AppColors.divider),
      padding: const EdgeInsets.symmetric(vertical: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
  );
}

Widget tombolUtama(VoidCallback? onPressed, String label, {Color? warna}) {
  return FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      backgroundColor: warna ?? AppColors.primaryBlue,
      padding: const EdgeInsets.symmetric(vertical: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
  );
}

// Konfirmasi ya atau tidak. Mengembalikan true hanya kalau aksi utama dipilih.
Future<bool> tampilKonfirmasi(
  BuildContext context, {
  required String judul,
  required String isi,
  IconData ikon = Icons.help_outline_rounded,
  Color? warna,
  String labelYa = 'Ya',
  String labelBatal = 'Batal',
}) async {
  final hasil = await showDialog<bool>(
    context: context,
    builder: (ctx) => DialogKartu(
      ikon: ikon,
      warna: warna,
      title: Text(judul),
      content: Text(isi),
      actions: [
        tombolBatal(() => Navigator.pop(ctx, false), label: labelBatal),
        tombolUtama(() => Navigator.pop(ctx, true), labelYa, warna: warna),
      ],
    ),
  );
  return hasil == true;
}

// Popup centang besar untuk momen penting yang final (mis. pembayaran atau pendaftaran berhasil).
Future<void> tampilPopupBerhasil(
  BuildContext context, {
  required String judul,
  required String pesan,
  String tombol = 'Oke',
}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.4, end: 1),
                duration: const Duration(milliseconds: 520),
                curve: Curves.elasticOut,
                builder: (context, v, child) => Transform.scale(scale: v, child: child),
                child: Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.success.withValues(alpha: 0.12),
                    border: Border.all(color: AppColors.success.withValues(alpha: 0.35), width: 2),
                  ),
                  child: Icon(Icons.check_rounded, size: 42, color: AppColors.success),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                judul,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.textDark),
              ),
              const SizedBox(height: 8),
              Text(
                pesan,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, height: 1.45, color: AppColors.textMuted),
              ),
              const SizedBox(height: 22),
              SizedBox(width: double.infinity, child: tombolUtama(() => Navigator.pop(ctx), tombol)),
            ],
          ),
        ),
      ),
    ),
  );
}
