import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/auth_service.dart';
import '../../services/pengajuan_service.dart';
import '../../utils/app_colors.dart';
import '../../widgets/app_input.dart';
import '../../utils/app_text.dart';

// Bukti (foto atau PDF) wajib.
class AjukanPenyelenggaraScreen extends StatefulWidget {
  const AjukanPenyelenggaraScreen({super.key, this.alasan, this.dicabut = false});

  // Alasan admin saat pengajuan sebelumnya ditolak, atau saat peran penyelenggara dicabut.
  final String? alasan;
  final bool dicabut;

  @override
  State<AjukanPenyelenggaraScreen> createState() => _AjukanPenyelenggaraScreenState();
}

class _AjukanPenyelenggaraScreenState extends State<AjukanPenyelenggaraScreen> {
  final _form = GlobalKey<FormState>();
  final _organisasi = TextEditingController();
  final _jabatan = TextEditingController();

  String? _bukti;
  String? _namaBukti;
  bool _mengunggah = false;
  bool _kirim = false;
  String? _galat;

  @override
  void dispose() {
    _organisasi.dispose();
    _jabatan.dispose();
    super.dispose();
  }

  // Bukti bisa berupa foto (dikompres otomatis) atau dokumen PDF, maksimal 2 MB.
  static const _batasByte = 2 * 1024 * 1024;

  Future<String?> _pilihJenisBukti() {
    Widget baris(IconData ikon, String judul, String ket, String nilai) => ListTile(
          leading: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.primaryBlue.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(ikon, color: AppColors.primaryBlue),
          ),
          title: Text(judul, style: AppText.subtitle),
          subtitle: Text(ket, style: AppText.tiny),
          onTap: () => Navigator.pop(context, nilai),
        );

    return showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 14, 8, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              baris(Icons.photo_library_outlined, 'Foto dari galeri', 'JPG atau PNG', 'foto'),
              baris(Icons.picture_as_pdf_outlined, 'Dokumen PDF', 'Surat tugas atau SK dalam bentuk PDF', 'pdf'),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pilihBukti() async {
    final jenis = await _pilihJenisBukti();
    if (jenis == null) return;

    try {
      List<int> bytes;
      String nama;

      if (jenis == 'pdf') {
        final hasil = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: const ['pdf'],
          withData: true,
        );
        final file = hasil?.files.single;
        if (file == null) return;

        final data = file.bytes;
        if (data == null) throw 'File PDF tidak bisa dibaca. Coba pilih file lain.';
        if (data.length > _batasByte) {
          setState(() => _galat = 'Ukuran PDF maksimal 2 MB.');
          return;
        }
        bytes = data;
        nama = file.name;
      } else {
        final file = await ImagePicker().pickImage(
          source: ImageSource.gallery,
          maxWidth: 1600,
          imageQuality: 85,
        );
        if (file == null) return;
        bytes = await file.readAsBytes();
        nama = file.name;
      }

      setState(() {
        _mengunggah = true;
        _galat = null;
      });
      final url = await PengajuanService.uploadBukti(bytes, nama);
      if (mounted) {
        setState(() {
          _bukti = url;
          _namaBukti = nama;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _galat = '$e');
    } finally {
      if (mounted) setState(() => _mengunggah = false);
    }
  }

  Future<void> _kirimPengajuan() async {
    if (!_form.currentState!.validate()) return;
    if (_bukti == null) {
      setState(() => _galat = 'Unggah bukti terlebih dahulu.');
      return;
    }

    setState(() {
      _kirim = true;
      _galat = null;
    });
    try {
      final pesan = await PengajuanService.ajukan(
        organisasi: _organisasi.text.trim(),
        jabatan: _jabatan.text.trim(),
        buktiUrl: _bukti,
      );
      if (mounted) Navigator.pop(context, pesan);
    } catch (e) {
      if (mounted) {
        setState(() {
          _kirim = false;
          _galat = '$e';
        });
      }
    }
  }

  InputDecoration _dekor(String label, IconData ikon) {
    return appInput(label: label, icon: ikon);
  }

  Widget _catatan(IconData ikon, String teks) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ikon, size: 16, color: AppColors.primaryBlue),
          const SizedBox(width: 8),
          Expanded(child: Text(teks, style: TextStyle(fontSize: 12, color: AppColors.textBody, height: 1.4))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.currentUser;
    final alasan = (widget.alasan ?? '').trim();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Jadi penyelenggara')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ajukan akun Anda',
                  style: AppText.pageTitle,
                ),
                const SizedBox(height: 4),
                Text(
                  'Admin akan memeriksa pengajuan Anda sebelum Anda bisa membuat event.',
                  style: AppText.caption,
                ),
                const SizedBox(height: 16),
                if (alasan.isNotEmpty) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: AppColors.dangerSoft, borderRadius: BorderRadius.circular(16)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.dicabut ? 'Peran penyelenggara dicabut' : 'Pengajuan ditolak',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.dangerDark),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Alasan: $alasan',
                          style: TextStyle(fontSize: 12, color: AppColors.dangerDark, height: 1.5),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16)),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: AppColors.infoSoft,
                        child: Text(
                          (user?.nama.isNotEmpty ?? false) ? user!.nama[0].toUpperCase() : '?',
                          style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryBlue),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(user?.nama ?? '-', style: AppText.cardTitle),
                            const SizedBox(height: 2),
                            Text(
                              [user?.email, user?.nim].whereType<String>().where((e) => e.isNotEmpty).join('  •  '),
                              style: AppText.tiny,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _organisasi,
                  textCapitalization: TextCapitalization.words,
                  style: const TextStyle(fontSize: 14),
                  decoration: _dekor('Nama organisasi', Icons.groups_outlined),
                  validator: (v) => (v == null || v.trim().length < 3) ? 'Nama organisasi minimal 3 karakter' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _jabatan,
                  textCapitalization: TextCapitalization.words,
                  style: const TextStyle(fontSize: 14),
                  decoration: _dekor('Jabatan di organisasi', Icons.badge_outlined),
                  validator: (v) => (v == null || v.trim().length < 2) ? 'Jabatan wajib diisi' : null,
                ),
                const SizedBox(height: 12),
                InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: _mengunggah ? null : _pilihBukti,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _bukti == null ? Icons.upload_file_outlined : Icons.check_circle_rounded,
                          color: _bukti == null ? AppColors.textHint : AppColors.success,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _bukti == null ? 'Unggah bukti' : 'Bukti terunggah',
                                style: AppText.subtitle,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _namaBukti ?? 'Surat tugas, SK, atau kartu anggota. JPG, PNG, PDF, maks. 2 MB',
                                // Keterangan boleh dua baris; nama file tetap satu baris.
                                maxLines: _namaBukti == null ? 3 : 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.tiny,
                              ),
                            ],
                          ),
                        ),
                        if (_mengunggah)
                          const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: AppColors.infoSoft, borderRadius: BorderRadius.circular(16)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _catatan(Icons.confirmation_number_outlined, 'Pengajuan tidak bisa dikirim kalau Anda masih punya tiket event yang belum selesai.'),
                      _catatan(Icons.storefront_outlined, 'Setelah disetujui, akun Anda hanya dipakai untuk mengurus event. Anda tidak bisa mendaftar event sebagai peserta.'),
                      _catatan(Icons.verified_user_outlined, 'Setiap event yang Anda buat tetap diperiksa admin sebelum tampil.'),
                    ],
                  ),
                ),
                if (_galat != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: AppColors.dangerSoft, borderRadius: BorderRadius.circular(12)),
                    child: Text(_galat!, style: TextStyle(fontSize: 12, color: AppColors.dangerDark)),
                  ),
                ],
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: (_kirim || _mengunggah) ? null : _kirimPengajuan,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: _kirim
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Text('Kirim pengajuan', style: TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
