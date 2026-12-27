import 'dart:async';

import 'package:flutter/material.dart';
import '../../models/event_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/organizer_event_store.dart';
import '../../widgets/event_image.dart';
import '../../widgets/detail_parts.dart';
import '../../widgets/list_controls.dart';
import '../../widgets/state_views.dart';
import 'organizer_event_detail_screen.dart';
import 'organizer_event_form_screen.dart';
import '../../utils/app_text.dart';
import '../../widgets/app_dialog.dart';

// Tab Event penyelenggara: daftar event miliknya + tempat membuat event baru.
class OrganizerEventScreen extends StatefulWidget {
  const OrganizerEventScreen({super.key});

  @override
  State<OrganizerEventScreen> createState() => _OrganizerEventScreenState();
}

class _OrganizerEventScreenState extends State<OrganizerEventScreen> {
  final _cari = TextEditingController();
  StatusEvent? _filter; // null = semua
  bool _memuat = true;
  String? _galat;

  // Status event (menunggu, terbit, ditolak) dimuat ulang diam-diam setiap 20 detik.
  static const _jedaSegar = Duration(seconds: 20);
  Timer? _segarOtomatis;
  bool _sedangSegar = false;

  @override
  void initState() {
    super.initState();
    _muat();
    _segarOtomatis = Timer.periodic(_jedaSegar, (_) => _segarkanDiam());
  }

  Future<void> _segarkanDiam() async {
    if (_sedangSegar || _memuat || !mounted) return;
    _sedangSegar = true;
    try {
      await muatEventSaya();
    } catch (_) {
      // Diabaikan, dicoba lagi nanti.
    } finally {
      _sedangSegar = false;
    }
  }

  Future<void> _muat() async {
    try {
      await muatEventSaya();
      if (mounted) setState(() => _galat = null);
    } catch (e) {
      if (mounted) setState(() => _galat = '$e');
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  @override
  void dispose() {
    _segarOtomatis?.cancel();
    _cari.dispose();
    super.dispose();
  }

  void _pesan(String text, {bool galat = false, bool peringatan = false}) {
    if (!mounted) return;
    tampilPesan(context, text, galat: galat, peringatan: peringatan);
  }

  Future<void> _buka(OrganizerEvent? event) async {
    final hasil = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => OrganizerEventFormScreen(event: event)),
    );
    if (hasil != null && mounted) {
      _pesan(hasil);
      _muat();
    }
  }

  // Ketuk kartu membuka detail event; tekan lama tetap menampilkan menu cepat (edit, ajukan, hapus).
  Future<void> _detail(OrganizerEvent e) async {
    final id = int.tryParse(e.id);
    if (id == null) return;
    final hasil = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => OrganizerEventDetailScreen(eventId: id)),
    );
    if (!mounted) return;
    if (hasil != null) _pesan(hasil);
    _muat();
  }

  Future<void> _hapus(OrganizerEvent e) async {
    final ya = await tampilKonfirmasi(
      context,
      judul: 'Hapus event?',
      isi: 'Event "${e.judul}" akan dihapus. Lanjutkan?',
      ikon: Icons.delete_outline_rounded,
      warna: AppColors.danger,
      labelYa: 'Hapus',
    );
    if (ya == true) {
      try {
        await hapusEvent(e.id);
        _pesan('Event dihapus', peringatan: true);
      } catch (err) {
        _pesan('$err', galat: true);
      }
    }
  }

  void _menu(OrganizerEvent e) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SheetHandle(),
              const SizedBox(height: 14),
              Text(
                e.judul,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.sectionTitle,
              ),
              const SizedBox(height: 6),
              if (e.status != StatusEvent.selesai && e.status != StatusEvent.dibatalkan)
                _menuItem(Icons.edit_outlined, e.status == StatusEvent.ditolak ? 'Perbaiki dan ajukan ulang' : 'Edit event', AppColors.textDark, () {
                  Navigator.pop(ctx);
                  _buka(e);
                }),
              if (e.status == StatusEvent.draft)
                _menuItem(Icons.send_rounded, 'Ajukan ke admin', AppColors.primaryBlue, () async {
                  Navigator.pop(ctx);
                  try {
                    await simpanEvent(e.copyWith(status: StatusEvent.menunggu));
                    _pesan('Event diajukan, menunggu persetujuan admin');
                  } catch (err) {
                    _pesan('$err', galat: true);
                  }
                }),
              // Event yang sudah punya peserta disimpan sebagai riwayat.
              if (e.terjual == 0)
                _menuItem(Icons.delete_outline_rounded, 'Hapus event', AppColors.danger, () {
                  Navigator.pop(ctx);
                  _hapus(e);
                })
              else
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    e.status == StatusEvent.terbit
                        ? 'Event sudah punya peserta. Kalau batal diadakan, hubungi admin.'
                        : 'Event sudah punya peserta, jadi tidak bisa dihapus.',
                    style: AppText.tiny,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _menuItem(IconData icon, String label, Color color, VoidCallback onTap) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: color),
      title: Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: color)),
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _buka(null),
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
        elevation: 2,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Buat event', style: TextStyle(fontWeight: FontWeight.w600)),
      ),
      body: _memuat
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _muat,
              child: ValueListenableBuilder<List<OrganizerEvent>>(
        valueListenable: organizerEvents,
        builder: (context, semua, _) {
          final kata = _cari.text.trim().toLowerCase();
          final tampil = semua.where((e) {
            if (_filter != null && e.status != _filter) return false;
            return kata.isEmpty || e.judul.toLowerCase().contains(kata);
          }).toList();

          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 90),
            children: [
              Text(
                'Event saya',
                style: AppText.pageTitle,
              ),
              const SizedBox(height: 2),
              Text(
                '${semua.length} event',
                style: AppText.caption,
              ),
              const SizedBox(height: 14),
              AppSearchField(controller: _cari, hint: 'Cari nama event', onChanged: (_) => setState(() {})),
              const SizedBox(height: 12),
              _filterChips(semua),
              const SizedBox(height: 14),
              if (_galat != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(_galat!, style: TextStyle(fontSize: 12, color: AppColors.danger)),
                ),
              if (tampil.isEmpty)
                _kosong(semua.isEmpty)
              else
                for (final e in tampil)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _kartu(e),
                  ),
            ],
          );
        },
      ),
            ),
    );
  }

  Widget _filterChips(List<OrganizerEvent> semua) {
    int hitung(StatusEvent? s) => s == null ? semua.length : semua.where((e) => e.status == s).length;

    Widget chip(String label, StatusEvent? s) => ChoicePill(
          label: '$label (${hitung(s)})',
          selected: _filter == s,
          onTap: () => setState(() => _filter = s),
        );

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          chip('Semua', null),
          chip('Terbit', StatusEvent.terbit),
          chip('Menunggu', StatusEvent.menunggu),
          chip('Ditolak', StatusEvent.ditolak),
          chip('Draft', StatusEvent.draft),
          chip('Selesai', StatusEvent.selesai),
        ],
      ),
    );
  }

  Widget _kosong(bool belumAdaEvent) {
    return Padding(
      padding: const EdgeInsets.only(top: 60),
      child: EmptyState(
        icon: Icons.event_busy_outlined,
        title: belumAdaEvent ? 'Belum ada event' : 'Event tidak ditemukan',
        subtitle: belumAdaEvent ? 'Mulai dengan membuat event pertama.' : 'Coba kata kunci atau filter lain.',
      ),
    );
  }

  Widget _badge(StatusEvent s) {
    late final String teks;
    late final Color warna;
    switch (s) {
      case StatusEvent.terbit:
        teks = 'Terbit';
        warna = AppColors.success;
      case StatusEvent.menunggu:
        teks = 'Menunggu admin';
        warna = AppColors.warningDark;
      case StatusEvent.ditolak:
        teks = 'Ditolak';
        warna = AppColors.danger;
      case StatusEvent.dibatalkan:
        teks = 'Dibatalkan';
        warna = AppColors.textMuted;
      case StatusEvent.draft:
        teks = 'Draft';
        warna = AppColors.accentOrange;
      case StatusEvent.selesai:
        teks = 'Selesai';
        warna = AppColors.textMuted;
    }
    return StatusBadge(label: teks, textColor: warna, bgColor: warna.withValues(alpha: 0.12));
  }

  Widget _kartu(OrganizerEvent e) {
    final persen = e.kuota == 0 ? 0.0 : (e.terjual / e.kuota).clamp(0.0, 1.0);

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _detail(e),
        onLongPress: () => _menu(e),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 3)),
            ],
          ),
          child: Column(
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: EventImage(url: e.banner, kategori: e.kategori, width: 64, height: 64),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                e.judul,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.cardTitle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            _badge(e.status),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            Icon(Icons.calendar_today_outlined, size: 14, color: AppColors.textMuted),
                            const SizedBox(width: 5),
                            Text(
                              tanggalEvent(e.tanggal),
                              style: AppText.tiny,
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            Icon(Icons.location_on_outlined, size: 14, color: AppColors.textMuted),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                e.lokasi,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.tiny,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (e.status == StatusEvent.dibatalkan && (e.alasanPembatalan ?? '').isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.dangerSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Dibatalkan admin: ${e.alasanPembatalan}',
                    style: TextStyle(fontSize: 11, color: AppColors.dangerDark),
                  ),
                ),
              ],
              if (e.status == StatusEvent.ditolak && (e.alasanPenolakan ?? '').isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.dangerSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Alasan penolakan: ${e.alasanPenolakan}',
                    style: TextStyle(fontSize: 11, color: AppColors.dangerDark),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: persen,
                  minHeight: 5,
                  backgroundColor: AppColors.infoSoft,
                  valueColor: AlwaysStoppedAnimation(AppColors.primaryBlue),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${e.terjual} / ${e.kuota} ${switch (e.tipe) { 'tim' => 'tim', 'tiket' => 'tiket', _ => 'peserta' }}',
                    style: AppText.label,
                  ),
                  Text(
                    e.jenisTiket.isNotEmpty ? 'Mulai ${formatRupiah(e.harga)}' : (e.gratis ? 'Gratis' : formatRupiah(e.harga)),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: e.gratis ? AppColors.success : AppColors.primaryBlue,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
