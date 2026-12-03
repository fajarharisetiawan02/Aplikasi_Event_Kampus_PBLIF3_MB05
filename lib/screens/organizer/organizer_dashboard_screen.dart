import 'package:flutter/material.dart';
import '../../models/dashboard_penyelenggara_model.dart';
import '../../models/event_model.dart';
import '../../services/auth_service.dart';
import '../../services/dashboard_service.dart';
import '../../utils/app_colors.dart';
import '../../widgets/event_image.dart';

class OrganizerDashboardScreen extends StatefulWidget {
  final VoidCallback onOpenEvent;
  final VoidCallback onOpenPeserta;

  const OrganizerDashboardScreen({
    super.key,
    required this.onOpenEvent,
    required this.onOpenPeserta,
  });

  @override
  State<OrganizerDashboardScreen> createState() => _OrganizerDashboardScreenState();
}

class _OrganizerDashboardScreenState extends State<OrganizerDashboardScreen> {
  DashboardPenyelenggara? _data;
  String? _error;
  bool _loading = true;

  static const _bulan = [
    'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
    'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
  ];

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() {
      _loading = _data == null;
      _error = null;
    });
    try {
      final hasil = await DashboardService.penyelenggara();
      if (!mounted) return;
      setState(() {
        _data = hasil;
        _loading = false;
      });
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  void _soon(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
    );
  }

  // formatRupiah(0) mengembalikan "Gratis", padahal untuk pendapatan artinya Rp 0.
  String _rupiah(int nilai) => nilai == 0 ? 'Rp 0' : formatRupiah(nilai);

  String _tanggal(String iso) {
    final t = DateTime.tryParse(iso);
    if (t == null) return iso;
    return '${t.day} ${_bulan[t.month - 1]} ${t.year}';
  }

  @override
  Widget build(BuildContext context) {
    final nama = AuthService.currentUser?.nama ?? 'Nama Organisasi';
    final data = _data;

    return RefreshIndicator(
      onRefresh: _muat,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        children: [
          _header(nama),
          const SizedBox(height: 16),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 80),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (data == null)
            _gagalMemuat()
          else
            ..._isi(data),
        ],
      ),
    );
  }

  List<Widget> _isi(DashboardPenyelenggara d) {
    return [
      if (d.eventDitolak > 0) ...[
        _infoCard(
          Icons.error_outline_rounded,
          const Color(0xFFDC2626),
          '${d.eventDitolak} event ditolak admin',
          'Buka tab Event untuk melihat alasan dan mengajukan ulang',
          widget.onOpenEvent,
        ),
        const SizedBox(height: 10),
      ],
      if (d.eventMenunggu > 0) ...[
        _infoCard(
          Icons.pending_actions_rounded,
          AppColors.accentOrange,
          '${d.eventMenunggu} event menunggu persetujuan',
          'Event tampil ke mahasiswa setelah disetujui admin',
          widget.onOpenEvent,
        ),
        const SizedBox(height: 10),
      ],
      if (d.pembayaranBelumSelesai > 0) ...[
        _infoCard(
          Icons.hourglass_top_rounded,
          AppColors.accentOrange,
          '${d.pembayaranBelumSelesai} pembayaran belum selesai',
          'Peserta belum menyelesaikan pembayaran QRIS',
          widget.onOpenPeserta,
        ),
        const SizedBox(height: 10),
      ],
      Row(
        children: [
          Expanded(child: _statCard(Icons.event_note_rounded, AppColors.primaryBlue, '${d.totalEvent}', 'Total event')),
          const SizedBox(width: 8),
          Expanded(child: _statCard(Icons.play_circle_outline_rounded, const Color(0xFF16A34A), '${d.eventAktif}', 'Event aktif')),
        ],
      ),
      const SizedBox(height: 8),
      Row(
        children: [
          Expanded(child: _statCard(Icons.confirmation_num_outlined, AppColors.accentOrange, '${d.tiketTerjual}', 'Tiket terjual')),
          const SizedBox(width: 8),
          Expanded(child: _statCard(Icons.how_to_reg_outlined, const Color(0xFF7C3AED), '${d.pesertaHadir}', 'Sudah hadir')),
        ],
      ),
      const SizedBox(height: 12),
      _pendapatanCard(d.totalPendapatan),
      const SizedBox(height: 20),
      Row(
        children: [
          const Expanded(
            child: Text(
              'Event terbaru',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textDark),
            ),
          ),
          GestureDetector(
            onTap: widget.onOpenEvent,
            child: const Text(
              'Lihat semua',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primaryBlue),
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      if (d.eventTerbaru.isEmpty)
        _kosong()
      else
        for (final e in d.eventTerbaru)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _eventCard(e),
          ),
    ];
  }

  // =========================
  // BAGIAN ATAS
  // =========================

  Widget _header(String nama) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Dashboard penyelenggara',
          style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
        ),
        const SizedBox(height: 2),
        Text(
          nama,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.textDark),
        ),
      ],
    );
  }

  Widget _gagalMemuat() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          const Icon(Icons.cloud_off_rounded, size: 36, color: Color(0xFF94A3B8)),
          const SizedBox(height: 10),
          Text(
            _error ?? 'Data dashboard belum bisa dimuat.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: _muat, child: const Text('Coba lagi')),
        ],
      ),
    );
  }

  Widget _kosong() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(),
      child: const Text(
        'Belum ada event. Buat event pertamamu di tab Event.',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
      ),
    );
  }

  // Kartu pemberitahuan: ada hal yang perlu diperhatikan penyelenggara.
  Widget _infoCard(IconData ikon, Color warna, String judul, String keterangan, VoidCallback onTap) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: _cardDecoration(),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: warna.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(ikon, size: 20, color: warna),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      judul,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textDark),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      keterangan,
                      style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Color(0xFF94A3B8)),
            ],
          ),
        ),
      ),
    );
  }

  // =========================
  // RINGKASAN
  // =========================

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.04),
          blurRadius: 10,
          offset: const Offset(0, 3),
        ),
      ],
    );
  }

  Widget _statCard(IconData icon, Color color, String nilai, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: _cardDecoration(),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nilai,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textDark),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _pendapatanCard(int total) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primaryBlue, AppColors.lightBlue],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryBlue.withValues(alpha: 0.25),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Total pendapatan',
                  style: TextStyle(fontSize: 12, color: Colors.white70),
                ),
                const SizedBox(height: 4),
                Text(
                  _rupiah(total),
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Text(
              'Semua event',
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  // =========================
  // EVENT TERBARU
  // =========================

  (String, Color) _labelStatus(String status) {
    switch (status) {
      case 'published':
        return ('Terbit', const Color(0xFF16A34A));
      case 'pending':
        return ('Menunggu persetujuan', AppColors.accentOrange);
      case 'rejected':
        return ('Ditolak', const Color(0xFFDC2626));
      case 'cancelled':
        return ('Dibatalkan', const Color(0xFF64748B));
      default:
        return ('Draf', const Color(0xFF64748B));
    }
  }

  Widget _eventCard(EventRingkas e) {
    final gratis = e.harga == 0;
    final (labelStatus, warnaStatus) = _labelStatus(e.status);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _soon('Detail event segera hadir'),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: _cardDecoration(),
          child: Column(
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: EventImage(url: e.banner, width: 72, height: 72),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          e.judul,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textDark),
                        ),
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            const Icon(Icons.calendar_today_outlined, size: 12, color: Color(0xFF64748B)),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                _tanggal(e.tanggal),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            const Icon(Icons.location_on_outlined, size: 12, color: Color(0xFF64748B)),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                e.lokasi,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: warnaStatus.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            labelStatus,
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: warnaStatus),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: Color(0xFF94A3B8)),
                ],
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Divider(height: 1, color: Color(0xFFF1F5F9)),
              ),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: e.kuota == 0 ? 0 : (e.terjual / e.kuota).clamp(0.0, 1.0),
                  minHeight: 6,
                  backgroundColor: const Color(0xFFE2E8F0),
                  valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primaryBlue),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${e.terjual} / ${e.kuota} tiket',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textDark),
                  ),
                  Text(
                    gratis ? 'Tiket gratis' : 'Pendapatan ${_rupiah(e.pendapatan)}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: gratis ? const Color(0xFF16A34A) : AppColors.primaryBlue,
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