import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../utils/app_colors.dart';
import '../../utils/app_text.dart';
import 'admin_widgets.dart';

// Baris "label : isi" untuk detail Refund dan Penarikan.
class AdminKelompokInfo extends StatelessWidget {
  final String judul;
  final List<AdminBarisInfo> baris;

  const AdminKelompokInfo({super.key, required this.judul, required this.baris});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(judul, style: AppText.subtitle),
        const SizedBox(height: 4),
        for (final b in baris) b,
      ],
    );
  }
}

// Isi satu baris; [salin] dipakai tombol salin (mis. rekening tanpa spasi).
class AdminBarisInfo extends StatelessWidget {
  final String label;
  final String nilai;
  final String? salin;

  const AdminBarisInfo({super.key, required this.label, required this.nilai, this.salin});

  @override
  Widget build(BuildContext context) {
    final teks = nilai.isEmpty ? '-' : nilai;
    return Container(
      constraints: const BoxConstraints(minHeight: 36),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: adminGaris))),
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Text(label, style: AppText.caption),
          const SizedBox(width: 16),
          Expanded(
            child: Tooltip(
              message: teks,
              child: Text(
                teks,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.right,
                style: AppText.subtitle,
              ),
            ),
          ),
          // Ruang tombol salin selalu ada, supaya isi semua baris berhenti di garis kanan yang sama.
          if (salin != null && salin!.isNotEmpty) _TombolSalin(teks: salin!) else const SizedBox(width: 28),
        ],
      ),
    );
  }
}

// Tombol salin kecil; ikonnya berubah jadi centang sebentar setelah ditekan.
class _TombolSalin extends StatefulWidget {
  final String teks;

  const _TombolSalin({required this.teks});

  @override
  State<_TombolSalin> createState() => _TombolSalinState();
}

class _TombolSalinState extends State<_TombolSalin> {
  bool _tersalin = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _salin() async {
    await Clipboard.setData(ClipboardData(text: widget.teks));
    if (!mounted) return;
    setState(() => _tersalin = true);
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => _tersalin = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: _tersalin ? 'Tersalin' : 'Salin',
      onPressed: _salin,
      icon: Icon(
        _tersalin ? Icons.check_rounded : Icons.copy_rounded,
        size: 16,
        color: _tersalin ? AppColors.success : AppColors.textMuted,
      ),
      style: IconButton.styleFrom(
        minimumSize: const Size(28, 28),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }
}

// Dua kolom berdampingan kalau dialog cukup lebar, ditumpuk ke bawah kalau sempit.
class AdminDuaKolomDetail extends StatelessWidget {
  final List<Widget> kiri;
  final List<Widget> kanan;

  const AdminDuaKolomDetail({super.key, required this.kiri, required this.kanan});

  static Widget _tumpuk(List<Widget> anak) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < anak.length; i++) ...[
          if (i > 0) const SizedBox(height: 18),
          anak[i],
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth < 520) return _tumpuk([...kiri, ...kanan]);
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _tumpuk(kiri)),
            const SizedBox(width: 28),
            Expanded(child: _tumpuk(kanan)),
          ],
        );
      },
    );
  }
}

// Satu kejadian di riwayat. Yang terbaru ditaruh paling atas.
class AdminRiwayatItem {
  final String judul;
  final String keterangan;
  final Color warna;
  // Baris tambahan di bawah tanggal dengan huruf biasa, mis. "Referensi: TRF".
  final String? rincian;

  const AdminRiwayatItem({required this.judul, required this.keterangan, required this.warna, this.rincian});
}

class AdminRiwayat extends StatelessWidget {
  final List<AdminRiwayatItem> item;

  const AdminRiwayat({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Riwayat', style: AppText.subtitle),
        const SizedBox(height: 8),
        for (var i = 0; i < item.length; i++)
          Padding(
            padding: EdgeInsets.only(bottom: i == item.length - 1 ? 0 : 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(color: item[i].warna, shape: BoxShape.circle),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item[i].judul, style: AppText.body),
                      const SizedBox(height: 1),
                      SelectableText(item[i].keterangan, style: AppText.caption),
                      if (item[i].rincian != null) ...[
                        const SizedBox(height: 3),
                        SelectableText(item[i].rincian!, style: AppText.body),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
