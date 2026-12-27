import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/event_model.dart';
import '../../models/ticket_model.dart';
import '../../services/auth_service.dart';
import '../../services/event_service.dart';
import '../../services/ticket_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_nav.dart';
import 'payment_screen.dart';
import '../../widgets/event_image.dart';
import '../../widgets/app_input.dart';
import '../../utils/app_text.dart';
import '../../widgets/app_dialog.dart';

class EventDetailScreen extends StatefulWidget {
  final EventModel event;

  const EventDetailScreen({super.key, required this.event});

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  late EventModel _event = widget.event;

  // Kuota dan status event dimuat ulang diam-diam supaya sisa tiket selalu mutakhir.
  static const _jedaSegar = Duration(seconds: 20);
  Timer? _segarOtomatis;
  bool _sedangSegar = false;

  @override
  void initState() {
    super.initState();
    _refresh();
    _segarOtomatis = Timer.periodic(_jedaSegar, (_) => _segarkanDiam());
  }

  @override
  void dispose() {
    _segarOtomatis?.cancel();
    super.dispose();
  }

  // Pembaruan di latar: galat diabaikan dan data lama tetap tampil.
  Future<void> _segarkanDiam() async {
    if (_sedangSegar || !mounted) return;
    _sedangSegar = true;
    try {
      final fresh = await EventService.getById(_event.id);
      if (mounted) setState(() => _event = fresh);
    } catch (_) {
      // Diabaikan, dicoba lagi nanti.
    } finally {
      _sedangSegar = false;
    }
  }

  Future<void> _refresh() async {
    try {
      final fresh = await EventService.getById(_event.id);
      if (mounted) setState(() => _event = fresh);
    } on AuthException {
      // tetap pakai data dari daftar
    }
  }

  bool get _bisaDaftar => !_event.isHabis && !_event.isLewat;

  // Tipe ditentukan penyelenggara: tiket, pendaftaran perorangan, atau pendaftaran tim.
  bool get _pakaiTiket => _event.isTiket;
  bool get _tim => _event.isTim;

  String get _kataKerja {
    if (_tim) return 'Daftarkan Tim';
    if (!_pakaiTiket) return 'Daftar';
    return _event.isGratis ? 'Ambil Tiket' : 'Pesan Tiket';
  }

  String get _labelTombol {
    if (_event.isLewat) return _pakaiTiket ? 'Pemesanan Ditutup' : 'Pendaftaran Ditutup';
    if (_event.isHabis) return 'Kuota Habis';
    if (_tim) return 'Daftarkan Tim';
    return _pakaiTiket ? _kataKerja : 'Daftar Sekarang';
  }

  @override
  Widget build(BuildContext context) {
    final event = _event;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    children: [
                      EventImage(
                        url: event.bannerUrl,
                        kategori: event.kategori,
                        height: (MediaQuery.of(context).size.width * 9 / 16).clamp(200.0, 340.0),
                        width: double.infinity,
                      ),
                      Positioned(
                        top: MediaQuery.of(context).padding.top + 8,
                        left: 16,
                        child: InkWell(
                          onTap: () => Navigator.pop(context),
                          borderRadius: BorderRadius.circular(20),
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
                  ),
                  Transform.translate(
                    offset: const Offset(0, -24),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              _chip(event.kategori, AppColors.primaryBlue),
                              const SizedBox(width: 8),
                              _chip(
                                event.labelTipe,
                                AppColors.textBody,
                              ),
                              if (event.isGratis && !event.punyaJenis) ...[
                                const SizedBox(width: 8),
                                _chip('Gratis', AppColors.success),
                              ],
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            event.judul,
                            style: AppText.heading,
                          ),
                          const SizedBox(height: 18),
                          _infoCard(event),
                          if (event.punyaJenis) ...[
                            const SizedBox(height: 22),
                            Text('Jenis Tiket', style: AppText.sectionTitle),
                            const SizedBox(height: 8),
                            _daftarJenis(event),
                          ],
                          const SizedBox(height: 22),
                          Text(
                            'Tentang Event',
                            style: AppText.sectionTitle,
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 3)),
                              ],
                            ),
                            child: Text(
                              event.deskripsi,
                              style: TextStyle(fontSize: 14, height: 1.5, color: AppColors.textBody),
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          _bottomBar(event),
        ],
      ),
    );
  }

  Widget _chip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: color),
      ),
    );
  }

  // Daftar jenis tiket di halaman detail (hanya untuk dilihat; pilihannya ada di form pemesanan).
  Widget _daftarJenis(EventModel event) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 3)),
        ],
      ),
      child: Column(
        children: [
          for (var i = 0; i < event.jenisTiket.length; i++) ...[
            if (i > 0) Divider(height: 1, indent: 16, endIndent: 16, color: AppColors.surfaceMuted),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: _isiJenis(event.jenisTiket[i]),
            ),
          ],
        ],
      ),
    );
  }

  Widget _isiJenis(JenisTiket j) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(j.nama, style: AppText.subtitle),
              if (j.keterangan.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(j.keterangan, style: AppText.small.copyWith(height: 1.35)),
              ],
            ],
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              j.hargaLabel,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: j.habis ? AppColors.textHint : AppColors.primaryBlue,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              j.habis ? 'Habis' : 'Sisa ${j.sisa}',
              style: TextStyle(fontSize: 11, color: j.habis ? AppColors.danger : AppColors.textMuted),
            ),
          ],
        ),
      ],
    );
  }

  // Pilihan jenis tiket di form pemesanan.
  Widget _pilihanJenis(List<JenisTiket> daftar, JenisTiket? terpilih, bool terkunci, ValueChanged<JenisTiket> onPilih) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Pilih jenis tiket', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        const SizedBox(height: 10),
        for (final j in daftar)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              onTap: terkunci || j.habis ? null : () => onPilih(j),
              borderRadius: BorderRadius.circular(12),
              child: Opacity(
                opacity: j.habis ? 0.55 : 1,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: terpilih?.id == j.id ? AppColors.primaryBlue.withValues(alpha: 0.08) : AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: terpilih?.id == j.id ? AppColors.primaryBlue : AppColors.border,
                      width: terpilih?.id == j.id ? 1.6 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        terpilih?.id == j.id ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                        size: 22,
                        color: terpilih?.id == j.id ? AppColors.primaryBlue : AppColors.textHint,
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: _isiJenis(j)),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  // Kolom isian di form pendaftaran tim: kotak bersudut membulat, seragam.
  InputDecoration _isian(String hint, {IconData? icon}) {
    return appInput(hint: hint, icon: icon, padat: true, sembunyikanCounter: true);
  }

  Widget _infoCard(EventModel event) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 3)),
        ],
      ),
      child: Column(
        children: [
          _infoRow(Icons.calendar_today_outlined, 'Tanggal', event.tanggalLabel),
          _infoRow(Icons.access_time_rounded, 'Waktu', event.waktu ?? '-'),
          _infoRow(Icons.location_on_outlined, 'Lokasi', event.lokasi),
          _infoRow(Icons.person_outline_rounded, 'Penyelenggara', event.organizer.isEmpty ? '-' : event.organizer),
          if (event.isTim && event.minAnggota != null && event.maxAnggota != null)
            _infoRow(
              Icons.groups_2_outlined,
              'Anggota tim',
              event.minAnggota == event.maxAnggota
                  ? '${event.minAnggota} orang'
                  : '${event.minAnggota}-${event.maxAnggota} orang',
            ),
          _infoRow(
            Icons.event_seat_outlined,
            event.isTim ? 'Sisa kuota tim' : 'Sisa kuota',
            event.isHabis ? 'Habis' : '${event.sisaKuota} dari ${event.kuota}',
          ),
          if (event.punyaNarahubung) _narahubungRow(event),
        ],
      ),
    );
  }

  // Nomor WhatsApp dalam format internasional: 0812... menjadi 62812...
  String _nomorWa(String raw) {
    var n = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (n.startsWith('0')) n = '62${n.substring(1)}';
    return n;
  }

  void _pesan(String teks) {
    tampilPesan(context, teks);
  }

  Future<void> _chatWhatsApp() async {
    final uri = Uri.parse(
      'https://wa.me/${_nomorWa(_event.narahubungTelepon)}'
      '?text=${Uri.encodeComponent('Halo, saya mau bertanya tentang event ${_event.judul}.')}',
    );
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) _pesan('Tidak dapat membuka WhatsApp.');
    } catch (_) {
      _pesan('Tidak dapat membuka WhatsApp.');
    }
  }

  Future<void> _salinNomor() async {
    await Clipboard.setData(ClipboardData(text: _event.narahubungTelepon));
    _pesan('Nomor narahubung disalin.');
  }

  Widget _narahubungRow(EventModel event) {
    final ada = event.narahubungTelepon.trim().isNotEmpty;
    final nama = event.narahubung.trim();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.phone_outlined, size: 20, color: AppColors.primaryBlue),
              const SizedBox(width: 12),
              Text('Narahubung', style: AppText.small),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (nama.isNotEmpty)
                      Text(
                        nama,
                        textAlign: TextAlign.right,
                        style: AppText.itemTitle,
                      ),
                    if (ada)
                      Text(
                        event.narahubungTelepon,
                        textAlign: TextAlign.right,
                        style: TextStyle(fontSize: 13, color: AppColors.textBody),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (ada)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ElevatedButton.icon(
                    onPressed: _chatWhatsApp,
                    icon: const FaIcon(FontAwesomeIcons.whatsapp, size: 18),
                    label: const Text('Chat WhatsApp', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.whatsapp,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 38),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: _salinNomor,
                    tooltip: 'Salin nomor',
                    icon: Icon(Icons.copy_rounded, size: 18, color: AppColors.primaryBlue),
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue.withValues(alpha: 0.1),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.primaryBlue),
          const SizedBox(width: 12),
          Text(label, style: AppText.small),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: AppText.itemTitle,
            ),
          ),
        ],
      ),
    );
  }

  Widget _bottomBar(EventModel event) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Harga', style: AppText.tiny),
                const SizedBox(height: 2),
                Text(
                  event.hargaMulaiLabel,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: event.isGratis && !event.punyaJenis ? AppColors.accentOrange : AppColors.primaryBlue,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 20),
            Expanded(
              child: SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: _bisaDaftar ? _openRegisterSheet : null,
                  child: Text(_labelTombol, style: const TextStyle(fontSize: 16)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openRegisterSheet() async {
    if (AuthService.currentUser == null) {
      tampilPesan(context, 'Silakan masuk dulu untuk melanjutkan.', peringatan: true);
      return;
    }

    // Satu akun hanya dapat satu tiket atau satu pendaftaran per event.
    const jumlah = 1;
    bool loading = false;
    String? error;
    const metode = 'qris';

    // Event dengan jenis tiket: peserta memilih salah satu. Awalnya jenis pertama yang masih tersedia.
    JenisTiket? pilihan;
    for (final j in _event.jenisTiket) {
      if (!j.habis) {
        pilihan = j;
        break;
      }
    }

    // Data tim (hanya dipakai untuk event tim). Baris anggota awal sebanyak batas minimal.
    final namaTim = TextEditingController();
    final anggota = <TextEditingController>[
      for (var i = 0; i < (_event.minAnggota ?? 1).clamp(1, 50); i++) TextEditingController(),
    ];
    final minAnggota = _event.minAnggota ?? 1;
    final maxAnggota = _event.maxAnggota ?? 50;
    // Semua controller yang pernah dibuat, supaya bisa dibuang sekaligus setelah sheet tertutup.
    final semuaController = <TextEditingController>[namaTim, ...anggota];

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheet) {
          final total = (pilihan?.harga ?? _event.harga) * jumlah;

          return Padding(
            padding: EdgeInsets.fromLTRB(24, 20, 24, 24 + MediaQuery.of(context).viewInsets.bottom),
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(color: AppColors.divider, borderRadius: BorderRadius.circular(4)),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(_pakaiTiket ? 'Konfirmasi Pemesanan' : (_tim ? 'Pendaftaran Tim' : 'Konfirmasi Pendaftaran'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(_event.judul, style: AppText.small),
                  const SizedBox(height: 20),
                  Text(
                    _pakaiTiket
                        ? 'Satu akun hanya dapat memesan satu tiket untuk event ini.'
                        : (_tim
                            ? 'Anda mendaftar sebagai perwakilan tim. Satu akun hanya dapat mendaftarkan satu tim.'
                            : 'Satu akun hanya dapat mendaftar satu kali untuk event ini.'),
                    style: TextStyle(fontSize: 13, color: AppColors.textBody),
                  ),
                  const Divider(height: 24),
                  if (_event.punyaJenis) ...[
                    _pilihanJenis(
                      _event.jenisTiket,
                      pilihan,
                      loading,
                      (j) => setSheet(() {
                        pilihan = j;
                        error = null;
                      }),
                    ),
                    const SizedBox(height: 6),
                  ],
                  if (_tim) ...[
                    const Text('Nama tim', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    TextField(
                      controller: namaTim,
                      enabled: !loading,
                      textCapitalization: TextCapitalization.words,
                      maxLength: 60,
                      decoration: _isian('Tulis nama tim', icon: Icons.groups_2_outlined),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Expanded(
                          child: Text('Anggota tim', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                        ),
                        Text(
                          '${anggota.length} dari $minAnggota-$maxAnggota orang',
                          style: AppText.caption,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    for (var i = 0; i < anggota.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: anggota[i],
                                enabled: !loading,
                                textCapitalization: TextCapitalization.words,
                                decoration: _isian(
                                  i == 0 ? 'Nama lengkap (ketua tim)' : 'Nama lengkap anggota ${i + 1}',
                                  icon: Icons.person_outline_rounded,
                                ),
                              ),
                            ),
                            if (anggota.length > minAnggota && i > 0)
                              IconButton(
                                tooltip: 'Hapus anggota',
                                onPressed: loading
                                    ? null
                                    : () => setSheet(() => anggota.removeAt(i)),
                                icon: const Icon(Icons.close_rounded, size: 20),
                              ),
                          ],
                        ),
                      ),
                    if (anggota.length < maxAnggota)
                      TextButton.icon(
                        onPressed: loading ? null : () => setSheet(() {
                              final baru = TextEditingController();
                              semuaController.add(baru);
                              anggota.add(baru);
                            }),
                        icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                        label: const Text('Tambah anggota'),
                      ),
                    const Divider(height: 24),
                  ],
                  Row(
                    children: [
                      Expanded(child: Text(_tim ? 'Biaya per tim' : 'Total', style: const TextStyle(fontWeight: FontWeight.w600))),
                      Text(
                        formatRupiah(total),
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primaryBlue),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlue.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.info_outline_rounded, size: 18, color: AppColors.primaryBlue),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            total == 0
                                ? (_tim ? 'Event ini gratis. Tim langsung terdaftar.' : 'Event ini gratis. Tiket langsung aktif.')
                                : (_tim
                                    ? 'Bayar lewat e-wallet atau m-banking dengan scan QRIS. Tim terdaftar otomatis setelah pembayaran terdeteksi.'
                                    : 'Bayar lewat e-wallet atau m-banking dengan scan QRIS. Tiket aktif otomatis setelah pembayaran terdeteksi.'),
                            style: TextStyle(fontSize: 12, height: 1.4, color: AppColors.textBody),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 12),
                    Text(error!, style: TextStyle(fontSize: 12, color: AppColors.danger)),
                  ],
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: loading
                          ? null
                          : () async {
                              if (_event.punyaJenis && pilihan == null) {
                                setSheet(() => error = 'Pilih jenis tiket terlebih dahulu.');
                                return;
                              }

                              // Periksa data tim di perangkat dulu sebelum dikirim.
                              if (_tim) {
                                final isi = anggota.map((c) => c.text.trim()).toList();
                                String? salah;
                                if (namaTim.text.trim().length < 2) {
                                  salah = 'Isi nama tim.';
                                } else if (isi.any((n) => n.length < 2)) {
                                  salah = 'Nama semua anggota harus diisi.';
                                } else if (isi.length < minAnggota) {
                                  salah = 'Jumlah anggota minimal $minAnggota orang.';
                                }
                                if (salah != null) {
                                  setSheet(() => error = salah);
                                  return;
                                }
                              }
                              setSheet(() {
                                loading = true;
                                error = null;
                              });
                              try {
                                final ticket = await TicketService.register(
                                  eventId: _event.id,
                                  jumlah: jumlah,
                                  jenisTiketId: pilihan?.id,
                                  metode: total == 0 ? 'cash' : metode,
                                  namaTim: _tim ? namaTim.text.trim() : null,
                                  anggota: _tim
                                      ? anggota.map((c) => AnggotaTim(nama: c.text.trim())).toList()
                                      : null,
                                );
                                if (sheetContext.mounted) Navigator.pop(sheetContext);
                                if (!mounted) return;
                                if (ticket.menungguQris) {
                                  _bukaPembayaran(ticket);
                                } else {
                                  _onRegistered(ticket);
                                }
                              } on AuthException catch (e) {
                                setSheet(() {
                                  loading = false;
                                  error = e.message;
                                });
                              }
                            },
                      child: loading
                          ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                          : Text(
                              total > 0 && metode == 'qris' ? 'Bayar dengan QRIS' : _kataKerja,
                              style: const TextStyle(fontSize: 16),
                            ),
                    ),
                  ),
                ],
                ),
              ),
            ),
          );
        },
      ),
    );

    // Tunggu animasi tutup selesai, controller masih dipakai.
    Future.delayed(const Duration(milliseconds: 500), () {
      for (final c in semuaController) {
        c.dispose();
      }
    });
  }

  Future<void> _bukaPembayaran(TicketModel ticket) async {
    _refresh();

    final lihatTiket = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => PaymentScreen(ticket: ticket)),
    );

    if (!mounted) return;
    _refresh();

    if (lihatTiket == true) {
      Navigator.pop(context);
      AppNav.tabRequest.value = 2;
    }
  }

  String get _judulSukses {
    if (_tim) return 'Tim Berhasil Terdaftar';
    if (!_pakaiTiket) return 'Pendaftaran Berhasil';
    return _event.isGratis ? 'Tiket Berhasil Diambil' : 'Tiket Berhasil Dipesan';
  }

  Future<void> _onRegistered(TicketModel ticket) async {
    _refresh();

    final aktif = ticket.status == TicketStatus.aktif;

    final lihatTiket = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => DialogKartu(
        ikon: aktif ? Icons.check_circle_outline_rounded : Icons.schedule_rounded,
        warna: aktif ? AppColors.success : AppColors.warningDark,
        title: Text(_judulSukses),
        content: Text(
          aktif
              ? (_tim
                  ? 'Tim sudah terdaftar. Tunjukkan QR ke panitia saat tim hadir.'
                  : 'Tiket sudah aktif. Tunjukkan QR tiket ke panitia saat masuk acara.')
              : 'Silakan selesaikan pembayaran ${ticket.totalLabel}. Pendaftaran aktif setelah pembayaran dikonfirmasi.',
        ),
        actions: [
          tombolBatal(() => Navigator.pop(dialogContext, false), label: 'Tutup'),
          tombolUtama(() => Navigator.pop(dialogContext, true), 'Lihat Tiket'),
        ],
      ),
    );

    if (lihatTiket == true && mounted) {
      Navigator.pop(context);
      AppNav.tabRequest.value = 2;
    }
  }
}