import 'dart:async';

import 'package:flutter/material.dart';
import '../../models/panitia_model.dart';
import '../../services/panitia_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/organizer_event_store.dart';
import '../../widgets/detail_parts.dart';
import '../../widgets/list_controls.dart';
import '../../widgets/state_views.dart';
import '../../widgets/app_input.dart';
import '../../utils/app_text.dart';
import '../../widgets/app_dialog.dart';

// Panitia menerima password awal lewat email.
class OrganizerPanitiaScreen extends StatefulWidget {
  const OrganizerPanitiaScreen({super.key});

  @override
  State<OrganizerPanitiaScreen> createState() => _OrganizerPanitiaScreenState();
}

class _OrganizerPanitiaScreenState extends State<OrganizerPanitiaScreen> {
  final _cari = TextEditingController();

  String? _eventId;
  bool? _filter; // null = semua, true = aktif, false = menunggu
  List<PanitiaModel> _panitia = [];
  bool _memuatEvent = true;
  bool _memuat = false;
  String? _galat;

  // Event yang bisa diberi panitia: bukan yang dibatalkan atau sudah selesai.
  List<OrganizerEvent> get _events => organizerEvents.value
      .where((e) => e.status != StatusEvent.dibatalkan && e.status != StatusEvent.selesai)
      .toList();

  OrganizerEvent? get _eventTerpilih {
    for (final e in _events) {
      if (e.id == _eventId) return e;
    }
    return null;
  }

  // Daftar panitia dimuat ulang diam-diam supaya status undangan selalu mutakhir.
  static const _jedaSegar = Duration(seconds: 20);
  Timer? _segarOtomatis;
  bool _sedangSegar = false;

  @override
  void initState() {
    super.initState();
    _muatEvent();
    _segarOtomatis = Timer.periodic(_jedaSegar, (_) => _segarkanDiam());
  }

  @override
  void dispose() {
    _segarOtomatis?.cancel();
    _cari.dispose();
    super.dispose();
  }

  // Pembaruan di latar: tanpa indikator memuat, galat diabaikan dan data lama tetap tampil.
  Future<void> _segarkanDiam() async {
    final id = int.tryParse(_eventId ?? '');
    if (id == null || _sedangSegar || _memuat || _memuatEvent || !mounted) return;
    _sedangSegar = true;
    try {
      final data = await PanitiaService.daftar(id);
      if (mounted && _eventId == '$id') setState(() => _panitia = data);
    } catch (_) {
      // Diabaikan, dicoba lagi nanti.
    } finally {
      _sedangSegar = false;
    }
  }

  Future<void> _muatEvent() async {
    try {
      if (organizerEvents.value.isEmpty) await muatEventSaya();
      final daftar = _events;
      if (mounted && daftar.isNotEmpty && _eventId == null) {
        setState(() => _eventId = daftar.first.id);
      }
      await _muatPanitia();
    } catch (e) {
      if (mounted) setState(() => _galat = '$e');
    } finally {
      if (mounted) setState(() => _memuatEvent = false);
    }
  }

  Future<void> _muatPanitia() async {
    final id = int.tryParse(_eventId ?? '');
    if (id == null) return;

    setState(() {
      _memuat = true;
      _galat = null;
    });
    try {
      final data = await PanitiaService.daftar(id);
      if (mounted) setState(() => _panitia = data);
    } catch (e) {
      if (mounted) setState(() => _galat = '$e');
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  void _pesan(String text, {bool galat = false, bool peringatan = false}) {
    if (!mounted) return;
    tampilPesan(context, text, galat: galat, peringatan: peringatan);
  }

  Future<void> _tambah() async {
    final id = int.tryParse(_eventId ?? '');
    if (id == null) return;

    final pesan = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _FormPanitia(eventId: id, namaEvent: _eventTerpilih?.judul ?? ''),
    );

    if (pesan != null && mounted) {
      _pesan(pesan);
      _muatPanitia();
    }
  }

  Future<void> _kirimUlang(PanitiaModel p) async {
    final id = int.tryParse(_eventId ?? '');
    if (id == null) return;
    try {
      _pesan(await PanitiaService.kirimUlang(id, p.id));
      _muatPanitia();
    } catch (e) {
      _pesan('$e', galat: true);
    }
  }

  Future<void> _hapus(PanitiaModel p) async {
    final id = int.tryParse(_eventId ?? '');
    if (id == null) return;

    final ya = await tampilKonfirmasi(
      context,
      judul: 'Hapus panitia?',
      isi: 'Akun panitia ${p.nama} akan dihapus dan tidak bisa lagi memindai tiket. Lanjutkan?',
      ikon: Icons.person_remove_outlined,
      warna: AppColors.danger,
      labelYa: 'Hapus',
    );
    if (ya != true) return;

    try {
      await PanitiaService.hapus(id, p.id);
      _pesan('Panitia dihapus', peringatan: true);
      _muatPanitia();
    } catch (e) {
      _pesan('$e', galat: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<OrganizerEvent>>(
      valueListenable: organizerEvents,
      builder: (context, _, _) {
        final adaEvent = _events.isNotEmpty;
        final kata = _cari.text.trim().toLowerCase();
        final tampil = _panitia.where((p) {
          if (_filter != null && p.aktif != _filter) return false;
          return kata.isEmpty || p.nama.toLowerCase().contains(kata) || p.email.toLowerCase().contains(kata);
        }).toList();

        return Scaffold(
          backgroundColor: Colors.transparent,
          floatingActionButton: adaEvent
              ? FloatingActionButton.extended(
                  onPressed: _tambah,
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                  elevation: 2,
                  icon: const Icon(Icons.person_add_alt_1_rounded),
                  label: const Text('Tambah panitia', style: TextStyle(fontWeight: FontWeight.w600)),
                )
              : null,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Panitia',
                      style: AppText.pageTitle,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_panitia.length} panitia',
                      style: AppText.caption,
                    ),
                    if (adaEvent) ...[
                      const SizedBox(height: 14),
                      AppSearchField(controller: _cari, hint: 'Cari nama atau email', onChanged: (_) => setState(() {})),
                      const SizedBox(height: 10),
                      SelectorBox(label: _eventTerpilih?.judul ?? 'Pilih event', onTap: _pilihEvent),
                      const SizedBox(height: 10),
                    ],
                  ],
                ),
              ),
              if (adaEvent) _filterChips(),
              if (adaEvent) const SizedBox(height: 10),
              Expanded(child: _isi(adaEvent, tampil)),
            ],
          ),
        );
      },
    );
  }

  void _pilihEvent() {
    final pilihan = _events;

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pilih event',
                style: AppText.sectionTitle,
              ),
              const SizedBox(height: 6),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final e in pilihan)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(e.judul, style: const TextStyle(fontSize: 14)),
                        trailing: _eventId == e.id
                            ? Icon(Icons.check_rounded, color: AppColors.primaryBlue)
                            : null,
                        onTap: () {
                          Navigator.pop(ctx);
                          setState(() {
                            _eventId = e.id;
                            _panitia = [];
                            _filter = null;
                          });
                          _muatPanitia();
                        },
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _filterChips() {
    int hitung(bool? aktif) => aktif == null ? _panitia.length : _panitia.where((p) => p.aktif == aktif).length;

    Widget chip(String label, bool? nilai) => ChoicePill(
          label: '$label (${hitung(nilai)})',
          selected: _filter == nilai,
          onTap: () => setState(() => _filter = nilai),
        );

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          chip('Semua', null),
          chip('Aktif', true),
          chip('Belum login', false),
        ],
      ),
    );
  }

  Widget _isi(bool adaEvent, List<PanitiaModel> tampil) {
    if (_memuatEvent) return const Center(child: CircularProgressIndicator());

    if (!adaEvent) {
      return const EmptyState(
        icon: Icons.event_busy_outlined,
        title: 'Belum ada event',
        subtitle: 'Buat event dulu di tab Event, lalu tambahkan panitianya di sini.',
      );
    }

    if (_galat != null) return ErrorState(message: _galat!, onRetry: _muatPanitia);

    if (_memuat && _panitia.isEmpty) return const Center(child: CircularProgressIndicator());

    if (tampil.isEmpty) {
      final belumAda = _panitia.isEmpty;
      return EmptyState(
        icon: Icons.groups_outlined,
        title: belumAda ? 'Belum ada panitia' : 'Panitia tidak ditemukan',
        subtitle: belumAda
            ? 'Tambahkan panitia. Mereka menerima email berisi password awal untuk login.'
            : 'Coba kata kunci atau filter lain.',
      );
    }

    return RefreshIndicator(
      onRefresh: _muatPanitia,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 90),
        itemCount: tampil.length,
        itemBuilder: (_, i) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _kartu(tampil[i]),
        ),
      ),
    );
  }

  Widget _badge(bool aktif) {
    return StatusBadge(
      label: aktif ? 'Aktif' : 'Belum login',
      textColor: aktif ? AppColors.successDark : AppColors.warningDark,
      bgColor: aktif ? AppColors.successSoft : AppColors.warningSoft,
    );
  }

  Widget _kartu(PanitiaModel p) {
    final inisial = p.nama.trim().isEmpty ? '?' : p.nama.trim().substring(0, 1).toUpperCase();

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _detail(p),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 3)),
            ],
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.infoSoft,
                child: Text(
                  inisial,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.primaryBlue),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.nama,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.cardTitle,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      p.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.tiny,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _badge(p.aktif),
            ],
          ),
        ),
      ),
    );
  }

  void _detail(PanitiaModel p) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SheetHandle(),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      p.nama,
                      style: AppText.sectionTitle,
                    ),
                  ),
                  _badge(p.aktif),
                ],
              ),
              const SizedBox(height: 10),
              InfoRow(labelWidth: 56, label: 'Email', value: p.email),
              InfoRow(labelWidth: 56, label: 'Telepon', value: (p.noHp == null || p.noHp!.isEmpty) ? '-' : p.noHp!),
              InfoRow(labelWidth: 56, label: 'Event', value: _eventTerpilih?.judul ?? '-'),
              const SizedBox(height: 14),
              if (!p.aktif) ...[
                ActionButton(label: 'Kirim ulang password', icon: Icons.forward_to_inbox_rounded, color: AppColors.primaryBlue, onTap: () {
                  Navigator.pop(ctx);
                  _kirimUlang(p);
                }),
                Padding(
                  padding: EdgeInsets.only(top: 8, bottom: 8),
                  child: Text(
                    'Panitia ini belum pernah login. Kirim ulang akan membuat password baru, dan password lama tidak berlaku.',
                    style: AppText.tiny,
                  ),
                ),
              ],
              ActionButton(label: 'Hapus panitia', icon: Icons.delete_outline_rounded, color: AppColors.danger, onTap: () {
                Navigator.pop(ctx);
                _hapus(p);
              }),
            ],
          ),
        ),
      ),
    );
  }
}

// Form tambah panitia (bottom sheet). Menutup dengan pesan sukses dari server.
class _FormPanitia extends StatefulWidget {
  final int eventId;
  final String namaEvent;
  const _FormPanitia({required this.eventId, required this.namaEvent});

  @override
  State<_FormPanitia> createState() => _FormPanitiaState();
}

class _FormPanitiaState extends State<_FormPanitia> {
  final _form = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _email = TextEditingController();
  final _noHp = TextEditingController();
  bool _kirim = false;
  String? _galat;

  @override
  void dispose() {
    _nama.dispose();
    _email.dispose();
    _noHp.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!_form.currentState!.validate()) return;

    setState(() {
      _kirim = true;
      _galat = null;
    });
    try {
      final hasil = await PanitiaService.tambah(
        eventId: widget.eventId,
        nama: _nama.text.trim(),
        email: _email.text.trim(),
        noHp: _noHp.text.trim(),
      );
      if (mounted) Navigator.pop(context, hasil.pesan);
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

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 14, 20, 14 + MediaQuery.of(context).viewInsets.bottom),
        child: SingleChildScrollView(
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SheetHandle(),
                const SizedBox(height: 14),
                Text(
                  'Tambah panitia',
                  style: AppText.sectionTitle,
                ),
                const SizedBox(height: 4),
                Text(
                  'Untuk ${widget.namaEvent}. Email berisi password acak untuk login sebagai panitia.',
                  style: AppText.caption,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _nama,
                  textCapitalization: TextCapitalization.words,
                  style: const TextStyle(fontSize: 14),
                  decoration: _dekor('Nama', Icons.person_outline_rounded),
                  validator: (v) => (v == null || v.trim().length < 3) ? 'Nama minimal 3 karakter' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  style: const TextStyle(fontSize: 14),
                  decoration: _dekor('Email', Icons.mail_outline_rounded),
                  validator: (v) {
                    final t = v?.trim() ?? '';
                    if (t.isEmpty) return 'Email wajib diisi';
                    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t)) return 'Format email tidak valid';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _noHp,
                  keyboardType: TextInputType.phone,
                  style: const TextStyle(fontSize: 14),
                  decoration: _dekor('Nomor telepon', Icons.phone_outlined),
                  validator: (v) => RegExp(r'^[0-9]{9,13}$').hasMatch(v?.trim() ?? '') ? null : 'Nomor telepon harus 9-13 angka',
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
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _kirim ? null : _simpan,
                    icon: _kirim
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.send_rounded, size: 18),
                    label: const Text('Kirim undangan', style: TextStyle(fontWeight: FontWeight.w600)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      minimumSize: const Size.fromHeight(46),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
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
