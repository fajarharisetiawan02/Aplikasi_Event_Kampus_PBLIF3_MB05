import 'dart:async';
import 'package:flutter/material.dart';
import '../../models/event_model.dart' show JenisTiket, formatRupiah;
import '../../models/peserta_model.dart';
import '../../services/auth_service.dart' show AuthException;
import '../../services/event_service.dart';
import '../../services/peserta_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_text.dart';
import '../../utils/organizer_event_store.dart';
import '../../utils/organizer_participant_store.dart' show StatusPeserta, labelStatus;
import '../../widgets/detail_parts.dart';
import '../../widgets/event_image.dart';
import '../../widgets/state_views.dart';
import 'organizer_event_form_screen.dart';

// Detail event milik penyelenggara: info, statistik penjualan, ringkasan peserta, dan aksi.
// Semua data diambil dari API (/my-events dan /events/{id}/participants).
class OrganizerEventDetailScreen extends StatefulWidget {
  final int eventId;

  const OrganizerEventDetailScreen({super.key, required this.eventId});

  @override
  State<OrganizerEventDetailScreen> createState() => _OrganizerEventDetailScreenState();
}

class _OrganizerEventDetailScreenState extends State<OrganizerEventDetailScreen> {
  OrganizerEvent? _event;
  List<PesertaModel> _peserta = [];
  bool _memuat = true;
  bool _bekerja = false;
  bool _semuaPeserta = false;

  // Diperbarui otomatis supaya statistik dan peserta ikut berubah saat ada scan kehadiran.
  static const _jedaSegar = Duration(seconds: 5);
  Timer? _timer;
  bool _sedangMuat = false;
  String? _galat;
  String? _galatPeserta;

  // Jumlah peserta yang ditampilkan di ringkasan.
  static const _batasPeserta = 5;

  @override
  void initState() {
    super.initState();
    _muat();
    _timer = Timer.periodic(_jedaSegar, (_) {
      if (mounted && !_bekerja) _muat(diam: true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _pesanGalat(Object e) => e is AuthException ? e.message : '$e';

  // diam = pembaruan otomatis di latar: tanpa indikator memuat dan galat diabaikan.
  Future<void> _muat({bool diam = false}) async {
    if (_sedangMuat) return;
    _sedangMuat = true;

    if (!diam) {
      setState(() {
        _memuat = _event == null;
        _galat = null;
      });
    }

    try {
      final semua = await EventService.getMine();
      final data = semua.where((e) => '${e['id']}' == '${widget.eventId}').toList();
      if (data.isEmpty) {
        throw Exception('Event tidak ditemukan.');
      }
      final event = OrganizerEvent.fromApi(data.first);

      // Peserta dimuat terpisah supaya kegagalannya tidak menutup detail event.
      List<PesertaModel> peserta = [];
      String? galatPeserta;
      try {
        peserta = await PesertaService.daftar(widget.eventId);
      } catch (e) {
        galatPeserta = _pesanGalat(e);
      }

      if (!mounted) return;
      setState(() {
        _event = event;
        _peserta = peserta;
        _galatPeserta = galatPeserta;
        _galat = null;
        _memuat = false;
      });
    } catch (e) {
      if (!mounted || diam) return;
      setState(() {
        _galat = _pesanGalat(e);
        _memuat = false;
      });
    } finally {
      _sedangMuat = false;
    }
  }

  void _pesan(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
    );
  }

  // =========================
  // AKSI
  // =========================

  bool get _bisaEdit {
    final s = _event?.status;
    return s != null && s != StatusEvent.selesai && s != StatusEvent.dibatalkan;
  }

  Future<void> _edit() async {
    final event = _event;
    if (event == null) return;
    final hasil = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => OrganizerEventFormScreen(event: event)),
    );
    if (hasil != null && mounted) {
      _pesan(hasil);
      _muat();
    }
  }

  Future<void> _ajukan() async {
    final event = _event;
    if (event == null || _bekerja) return;
    setState(() => _bekerja = true);
    try {
      await simpanEvent(event.copyWith(status: StatusEvent.menunggu));
      _pesan('Event diajukan, menunggu persetujuan admin');
      await _muat();
    } catch (e) {
      _pesan(_pesanGalat(e));
    } finally {
      if (mounted) setState(() => _bekerja = false);
    }
  }

  Future<void> _hapus() async {
    final event = _event;
    if (event == null || _bekerja) return;

    final ya = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        title: const Text('Hapus event'),
        content: Text('Event "${event.judul}" akan dihapus. Lanjutkan?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Hapus', style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (ya != true) return;

    setState(() => _bekerja = true);
    try {
      await hapusEvent(event.id);
      if (mounted) Navigator.pop(context, 'Event dihapus');
    } catch (e) {
      _pesan(_pesanGalat(e));
      if (mounted) setState(() => _bekerja = false);
    }
  }

  // =========================
  // BUILD
  // =========================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: _isi(),
      bottomNavigationBar: _event == null ? null : _barAksi(_event!),
    );
  }

  Widget _isi() {
    if (_memuat) return const Center(child: CircularProgressIndicator());

    final event = _event;
    if (_galat != null || event == null) {
      return SafeArea(
        child: Column(
          children: [
            Align(alignment: Alignment.centerLeft, child: BackButton(color: AppColors.textDark)),
            Expanded(child: ErrorState(message: _galat ?? 'Event tidak ditemukan.', onRetry: _muat)),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _muat,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        children: [
          _banner(event),
          // Lembar putih melengkung yang naik menimpa banner, sama seperti detail event mahasiswa.
          Transform.translate(
            offset: const Offset(0, -24),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
              ),
              child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _judul(event),
                if (event.status == StatusEvent.ditolak) _kartuPenolakan(event),
                if (event.status == StatusEvent.dibatalkan && (event.alasanPembatalan ?? '').trim().isNotEmpty)
                  _kartuPembatalan(event),
                const SizedBox(height: 18),
                _statistik(event),
                const SizedBox(height: 20),
                _judulBagian('Informasi event'),
                _kartuInfo(event),
                if (event.deskripsi.trim().isNotEmpty) ...[
                  const SizedBox(height: 20),
                  _judulBagian('Tentang event'),
                  _kartuTeks(event.deskripsi),
                ],
                const SizedBox(height: 20),
                _judulBagian(_judulPeserta()),
                _daftarPeserta(),
              ],
            ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================
  // BAGIAN ATAS
  // =========================

  Widget _banner(OrganizerEvent e) {
    return Stack(
      children: [
        EventImage(
          url: e.banner,
          kategori: e.kategori,
          width: double.infinity,
          height: (MediaQuery.of(context).size.width * 9 / 16).clamp(180.0, 300.0),
        ),
        Positioned(
          top: MediaQuery.of(context).padding.top + 8,
          left: 16,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.surface.withValues(alpha: 0.95),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.arrow_back_rounded, color: AppColors.textDark),
            ),
          ),
        ),
      ],
    );
  }

  Widget _judul(OrganizerEvent e) {
    final tipe = e.tipe == 'tiket' ? 'Tiket' : (e.tipe == 'tim' ? 'Tim' : 'Daftar');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            _badgeStatus(e.status),
            if (e.kategori.isNotEmpty)
              StatusBadge(
                label: e.kategori,
                textColor: AppColors.primaryBlue,
                bgColor: AppColors.primaryBlue.withValues(alpha: 0.1),
              ),
            StatusBadge(
              label: tipe,
              textColor: AppColors.textMuted,
              bgColor: AppColors.surfaceMuted,
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(e.judul, style: AppText.heading),
      ],
    );
  }

  Widget _badgeStatus(StatusEvent s) {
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

  // Event dibatalkan oleh admin: alasan ditampilkan, dan pengembalian dana diurus penyelenggara.
  Widget _kartuPembatalan(OrganizerEvent e) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Event dibatalkan admin',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.danger),
          ),
          const SizedBox(height: 4),
          Text(
            (e.alasanPembatalan ?? '').trim(),
            style: TextStyle(fontSize: 13, height: 1.4, color: AppColors.textBody),
          ),
          const SizedBox(height: 4),
          Text(
            'Peserta yang sudah membayar perlu dikembalikan dananya oleh penyelenggara.',
            style: TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _kartuPenolakan(OrganizerEvent e) {
    final alasan = (e.alasanPenolakan ?? '').trim();
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Alasan penolakan',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.danger),
          ),
          const SizedBox(height: 4),
          Text(
            alasan.isEmpty ? 'Admin tidak mencantumkan alasan.' : alasan,
            style: TextStyle(fontSize: 13, height: 1.4, color: AppColors.textBody),
          ),
          const SizedBox(height: 4),
          Text(
            'Perbaiki event lalu ajukan ulang.',
            style: TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }

  // =========================
  // STATISTIK
  // =========================

  Widget _statistik(OrganizerEvent e) {
    final hadir = _peserta.where((p) => p.status == StatusPeserta.hadir).length;
    final menunggu = _peserta.where((p) => p.status == StatusPeserta.menunggu).length;
    // Pendapatan hanya dari pembayaran yang sudah lunas atau peserta yang sudah hadir.
    final pendapatan = _peserta
        .where((p) => p.status == StatusPeserta.lunas || p.status == StatusPeserta.hadir)
        .fold<int>(0, (jumlah, p) => jumlah + p.totalHarga);

    final persen = e.kuota == 0 ? 0.0 : (e.terjual / e.kuota).clamp(0.0, 1.0);
    final satuan = _satuan(e);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _dekorasiKartu(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Terdaftar',
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
              ),
              Text(
                '${e.terjual} / ${e.kuota} $satuan',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textDark),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: persen,
              minHeight: 8,
              backgroundColor: AppColors.surfaceMuted,
              color: AppColors.primaryBlue,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _angka('Hadir', '$hadir', AppColors.success),
              _angka('Menunggu bayar', '$menunggu', AppColors.warningDark),
              _angka('Pendapatan', pendapatan == 0 ? 'Rp 0' : formatRupiah(pendapatan), AppColors.primaryBlue),
            ],
          ),
          if (e.jenisTiket.isNotEmpty) ...[
            Divider(height: 28, color: AppColors.surfaceMuted),
            Text('Per jenis tiket', style: AppText.label),
            const SizedBox(height: 10),
            for (final j in e.jenisTiket) _barisJenis(j),
          ],
          if (_galatPeserta != null) ...[
            const SizedBox(height: 10),
            Text(
              'Data peserta belum bisa dimuat, angka di atas mungkin belum lengkap.',
              style: TextStyle(fontSize: 11, color: AppColors.textMuted),
            ),
          ],
        ],
      ),
    );
  }

  // Penjualan satu jenis tiket: nama, harga, jumlah terdaftar, dan batang kuota.
  Widget _barisJenis(JenisTiket j) {
    final persen = j.kuota == 0 ? 0.0 : (j.terjual / j.kuota).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${j.nama} (${formatRupiah(j.harga)})',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textDark),
                ),
              ),
              Text(
                '${j.terjual} / ${j.kuota}',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: persen,
              minHeight: 6,
              backgroundColor: AppColors.surfaceMuted,
              color: j.habis ? AppColors.danger : AppColors.primaryBlue,
            ),
          ),
        ],
      ),
    );
  }

  // Satuan kuota mengikuti jenis event: tiket, tim, atau peserta (pendaftaran biasa).
  String _satuan(OrganizerEvent e) {
    switch (e.tipe) {
      case 'tiket':
        return 'tiket';
      case 'tim':
        return 'tim';
      default:
        return 'peserta';
    }
  }

  Widget _angka(String label, String nilai, Color warna) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            nilai,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: warna),
          ),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
        ],
      ),
    );
  }

  // =========================
  // INFORMASI
  // =========================

  Widget _judulBagian(String teks) {
    return Padding(
      padding: const EdgeInsets.only(left: 2, bottom: 10),
      child: Text(teks, style: AppText.cardTitle),
    );
  }

  BoxDecoration _dekorasiKartu() {
    return BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      boxShadow: [
        BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 3)),
      ],
    );
  }

  Widget _kartuInfo(OrganizerEvent e) {
    final biaya = e.jenisTiket.isNotEmpty
        ? '${e.jenisTiket.length} jenis tiket, mulai ${formatRupiah(e.harga)}'
        : e.gratis
        ? 'Gratis'
        : (e.tipe == 'tim' ? '${formatRupiah(e.harga)} per tim' : formatRupiah(e.harga));
    final lokasi = e.alamat.trim().isEmpty ? e.lokasi : '${e.lokasi}\n${e.alamat}';
    final kontak = [e.narahubung, e.narahubungTelepon].where((s) => s.trim().isNotEmpty).join('\n');

    final baris = <(String, String)>[
      ('Tanggal', tanggalEvent(e.tanggal)),
      ('Waktu', waktuEvent(e.waktu)),
      ('Lokasi', lokasi),
      ('Biaya', biaya),
      if (e.tipe == 'tim' && e.minAnggota != null && e.maxAnggota != null)
        ('Anggota tim', '${e.minAnggota} sampai ${e.maxAnggota} orang'),
      ('Kuota', '${e.kuota} ${_satuan(e)}'),
      if (kontak.isNotEmpty) ('Narahubung', kontak),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _dekorasiKartu(),
      child: Column(
        children: [
          for (int i = 0; i < baris.length; i++) ...[
            if (i > 0) const SizedBox(height: 4),
            InfoRow(label: baris[i].$1, value: baris[i].$2, labelWidth: 96),
          ],
        ],
      ),
    );
  }

  Widget _kartuTeks(String teks) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _dekorasiKartu(),
      child: Text(
        teks.trim(),
        style: TextStyle(fontSize: 13, height: 1.5, color: AppColors.textBody),
      ),
    );
  }

  // =========================
  // PESERTA
  // =========================

  // Peserta yang dibatalkan tidak dihitung.
  List<PesertaModel> get _pesertaAktif =>
      _peserta.where((p) => p.status != StatusPeserta.batal).toList();

  String _judulPeserta() {
    final jumlah = _pesertaAktif.length;
    return jumlah == 0 ? 'Peserta' : 'Peserta ($jumlah)';
  }

  Widget _daftarPeserta() {
    if (_galatPeserta != null) {
      return _kartuTeks(_galatPeserta!);
    }
    if (_peserta.isEmpty) {
      return _kartuTeks('Belum ada peserta yang mendaftar.');
    }

    final aktif = _pesertaAktif;
    final tampil = _semuaPeserta ? aktif : aktif.take(_batasPeserta).toList();
    if (tampil.isEmpty) {
      return _kartuTeks('Belum ada peserta yang mendaftar.');
    }

    return Container(
      decoration: _dekorasiKartu(),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (int i = 0; i < tampil.length; i++) ...[
            if (i > 0) Divider(height: 1, indent: 16, endIndent: 16, color: AppColors.surfaceMuted),
            _barisPeserta(tampil[i]),
          ],
          if (aktif.length > _batasPeserta) ...[
            Divider(height: 1, color: AppColors.surfaceMuted),
            InkWell(
              onTap: () => setState(() => _semuaPeserta = !_semuaPeserta),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Center(
                  child: Text(
                    _semuaPeserta
                        ? 'Tampilkan lebih sedikit'
                        : 'Lihat semua peserta (${aktif.length})',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.primaryBlue),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _barisPeserta(PesertaModel p) {
    final Color warna = switch (p.status) {
      StatusPeserta.hadir => AppColors.success,
      StatusPeserta.lunas => AppColors.primaryBlue,
      StatusPeserta.menunggu => AppColors.warningDark,
      StatusPeserta.batal => AppColors.textMuted,
    };
    final keterangan = [
      if (p.jenis != null) p.jenis!,
      if ((p.namaTim ?? '').isNotEmpty) 'Tim ${p.namaTim}',
      if (p.nim.isNotEmpty) p.nim else if (p.email.isNotEmpty) p.email,
    ].join(' • ');

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p.nama.isEmpty ? '-' : p.nama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textDark),
                ),
                if (keterangan.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    keterangan,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.tiny,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          StatusBadge(
            label: labelStatus(p.status),
            textColor: warna,
            bgColor: warna.withValues(alpha: 0.12),
          ),
        ],
      ),
    );
  }

  // =========================
  // BAR AKSI
  // =========================

  Widget _barAksi(OrganizerEvent e) {
    final draft = e.status == StatusEvent.draft;

    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.divider)),
        ),
        child: Row(
          children: [
            SizedBox(
              height: 48,
              width: 48,
              child: OutlinedButton(
                onPressed: _bekerja ? null : _hapus,
                style: OutlinedButton.styleFrom(
                  padding: EdgeInsets.zero,
                  foregroundColor: AppColors.danger,
                  side: BorderSide(color: AppColors.danger.withValues(alpha: 0.4)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Icon(Icons.delete_outline_rounded),
              ),
            ),
            if (_bisaEdit) ...[
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: OutlinedButton(
                    onPressed: _bekerja ? null : _edit,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primaryBlue,
                      side: BorderSide(color: AppColors.primaryBlue),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text(e.status == StatusEvent.ditolak ? 'Perbaiki' : 'Edit'),
                  ),
                ),
              ),
            ],
            if (draft) ...[
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _bekerja ? null : _ajukan,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Ajukan ke admin'),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
