import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../utils/app_colors.dart';
import '../../utils/app_text.dart';

// Kontak tim. Ganti sesuai kontak yang akan ditampilkan.
// Tombol WhatsApp baru muncul kalau nomor diisi (format 628xxxxxxxxxx, tanpa + dan spasi).
const String kontakEmail = 'pblifmalame@gmail.com';
const String kontakWhatsApp = '6289669022882';

class _Tanya {
  final String pertanyaan;
  final String jawaban;
  const _Tanya(this.pertanyaan, this.jawaban);
}

const _daftarTanya = <_Tanya>[
  _Tanya(
    'Bagaimana cara mendaftar atau membeli tiket event?',
    'Buka event dari Beranda atau Jelajah, lalu tekan tombol di bagian bawah (Beli Tiket, Daftar, atau Daftarkan Tim). '
        'Satu akun hanya bisa mendaftar satu kali untuk tiap event.',
  ),
  _Tanya(
    'Bagaimana cara membayar event berbayar?',
    'Pembayaran memakai QRIS. Scan kode yang tampil lewat e-wallet atau m-banking. '
        'Tiket aktif otomatis setelah pembayaran terdeteksi. Event gratis langsung aktif tanpa pembayaran.',
  ),
  _Tanya(
    'Di mana saya bisa melihat tiket saya?',
    'Buka tab Tiket. Pilih tiket untuk melihat QR code yang ditunjukkan ke panitia saat masuk. '
        'Tiket yang belum dibayar akan menampilkan tombol untuk melanjutkan pembayaran.',
  ),
  _Tanya(
    'Bagaimana cara check-in di lokasi event?',
    'Tunjukkan QR code di halaman detail tiket kepada panitia. Setelah dipindai, status tiket berubah menjadi hadir '
        'dan muncul pemberitahuan di layar kamu.',
  ),
  _Tanya(
    'Bagaimana cara mendaftarkan tim?',
    'Pada event bertipe tim, tekan Daftarkan Tim, isi nama tim dan nama semua anggota sesuai batas minimal dan maksimal, '
        'lalu lanjutkan ke pembayaran jika event berbayar. Akun yang mendaftar menjadi perwakilan tim.',
  ),
  _Tanya(
    'Bagaimana cara membuat event sendiri?',
    'Buka Profil lalu pilih Ajukan jadi Penyelenggara. Setelah disetujui admin, kamu bisa membuat event, '
        'mengelola peserta, dan menambahkan panitia dari dashboard penyelenggara.',
  ),
  _Tanya(
    'Apa tugas panitia?',
    'Panitia ditunjuk oleh penyelenggara untuk satu event. Tugasnya memindai QR tiket peserta atau memasukkan kode manual '
        'saat check-in, dan melihat daftar hadir.',
  ),
  _Tanya(
    'Bagaimana cara mengubah profil atau password?',
    'Buka tab Profil, lalu pilih Edit Profil atau Ubah Password.',
  ),
  _Tanya(
    'Apakah data saya aman?',
    'Data akun disimpan di server dan akses ke aplikasi memakai autentikasi. '
        'Password tidak ditampilkan dan bisa kamu ganti kapan saja dari menu Profil.',
  ),
];

class BantuanScreen extends StatefulWidget {
  const BantuanScreen({super.key});

  @override
  State<BantuanScreen> createState() => _BantuanScreenState();
}

class _BantuanScreenState extends State<BantuanScreen> {
  final _cari = TextEditingController();
  String _kata = '';

  @override
  void dispose() {
    _cari.dispose();
    super.dispose();
  }

  void _pesan(String teks) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));
  }

  Future<void> _buka(Uri uri, String gagal) async {
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) _pesan(gagal);
    } catch (_) {
      _pesan(gagal);
    }
  }

  void _email() => _buka(
    Uri(
      scheme: 'mailto',
      path: kontakEmail,
      queryParameters: {'subject': 'Bantuan EventIn'},
    ),
    'Tidak dapat membuka aplikasi email.',
  );

  void _whatsApp() => _buka(
    Uri.parse(
      'https://wa.me/$kontakWhatsApp?text=${Uri.encodeComponent('Halo, saya butuh bantuan terkait aplikasi EventIn.')}',
    ),
    'Tidak dapat membuka WhatsApp.',
  );

  @override
  Widget build(BuildContext context) {
    final kata = _kata.trim().toLowerCase();
    final tampil = kata.isEmpty
        ? _daftarTanya
        : _daftarTanya
              .where(
                (t) =>
                    t.pertanyaan.toLowerCase().contains(kata) ||
                    t.jawaban.toLowerCase().contains(kata),
              )
              .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Bantuan')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: TextField(
                controller: _cari,
                onChanged: (v) => setState(() => _kata = v),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Cari pertanyaan',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _kata.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Hapus',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            _cari.clear();
                            setState(() => _kata = '');
                          },
                        ),
                  filled: true,
                  fillColor: AppColors.surface,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: AppColors.divider),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: AppColors.divider),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: AppColors.primaryBlue,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: tampil.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.search_off_rounded,
                              size: 48,
                              color: AppColors.iconSoft,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Pertanyaan tidak ditemukan',
                              style: AppText.subtitle,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Coba kata kunci lain, atau hubungi tim lewat tombol di bawah.',
                              textAlign: TextAlign.center,
                              style: AppText.small,
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.divider),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            children: [
                              for (var i = 0; i < tampil.length; i++) ...[
                                if (i > 0)
                                  Divider(
                                    height: 1,
                                    color: AppColors.surfaceMuted,
                                  ),
                                Theme(
                                  data: Theme.of(
                                    context,
                                  ).copyWith(dividerColor: Colors.transparent),
                                  child: ExpansionTile(
                                    key: PageStorageKey(tampil[i].pertanyaan),
                                    tilePadding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 2,
                                    ),
                                    childrenPadding: const EdgeInsets.fromLTRB(
                                      16,
                                      0,
                                      16,
                                      16,
                                    ),
                                    expandedCrossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    expandedAlignment: Alignment.centerLeft,
                                    // Item yang dibuka diberi latar biru tipis supaya mudah dikenali.
                                    backgroundColor: AppColors.primaryBlue
                                        .withValues(alpha: 0.06),
                                    collapsedBackgroundColor:
                                        Colors.transparent,
                                    shape: const Border(),
                                    collapsedShape: const Border(),
                                    iconColor: AppColors.primaryBlue,
                                    collapsedIconColor: AppColors.textHint,
                                    title: Text(
                                      tampil[i].pertanyaan,
                                      style: AppText.subtitle,
                                    ),
                                    children: [
                                      Text(
                                        tampil[i].jawaban,
                                        style: AppText.body,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.divider)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Tidak menemukan jawaban?', style: AppText.subtitle),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _email,
                          icon: const Icon(
                            Icons.mail_outline_rounded,
                            size: 18,
                          ),
                          label: const Text('Email'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                            foregroundColor: AppColors.primaryBlue,
                            side: BorderSide(color: AppColors.primaryBlue),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      if (kontakWhatsApp.isNotEmpty) ...[
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _whatsApp,
                            icon: const Icon(
                              Icons.chat_bubble_outline_rounded,
                              size: 18,
                            ),
                            label: const Text('WhatsApp'),
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size.fromHeight(48),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
