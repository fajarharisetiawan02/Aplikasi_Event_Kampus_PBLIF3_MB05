import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/event_model.dart';
import '../../models/kategori_model.dart';
import '../../services/event_service.dart';
import '../../widgets/event_image.dart';
import '../../utils/app_colors.dart';
import '../../utils/event_categories.dart';
import '../../utils/format_angka.dart';
import '../../utils/organizer_event_store.dart';
import '../../widgets/app_input.dart';
import '../../utils/app_text.dart';
import '../../widgets/app_dialog.dart';

// Form 3 langkah. Kalau [event] diisi berarti edit.
class OrganizerEventFormScreen extends StatefulWidget {
  final OrganizerEvent? event;

  const OrganizerEventFormScreen({super.key, this.event});

  @override
  State<OrganizerEventFormScreen> createState() => _OrganizerEventFormScreenState();
}

class _OrganizerEventFormScreenState extends State<OrganizerEventFormScreen> {
  final _formInfo = GlobalKey<FormState>();
  final _formTiket = GlobalKey<FormState>();

  final _nama = TextEditingController();
  final _deskripsi = TextEditingController();
  final _lokasi = TextEditingController();
  final _alamat = TextEditingController();
  final _narahubung = TextEditingController();
  final _telepon = TextEditingController();
  final _harga = TextEditingController();
  final _kuota = TextEditingController();
  final _minAnggota = TextEditingController();
  final _maxAnggota = TextEditingController();

  int _langkah = 0;
  String? _tipe; // kosong = ikut kategori (musik dan seni = tiket)
  String? _kategori;
  DateTime? _tanggal;
  TimeOfDay? _waktu;
  bool _berbayar = false;
  bool _pakaiJenis = false; // event tiket dengan beberapa jenis (Reguler, VIP, ...)
  final List<_BarisJenis> _jenis = [];
  final List<_BarisJenis> _jenisDibuang = []; // dibuang di dispose, bukan saat dihapus dari layar
  bool _salahTanggal = false;
  bool _salahBanner = false;
  bool _salahWaktu = false;
  bool _menyimpan = false;
  bool _mengunggah = false;
  String? _banner;

  bool get _edit => widget.event != null;

  String get _tipeAktif =>
      _tipe ?? ((_kategori == 'Musik' || _kategori == 'Seni') ? 'tiket' : 'daftar');

  bool get _pakaiJenisAktif => _tipeAktif == 'tiket' && _pakaiJenis;

  @override
  void initState() {
    super.initState();
    muatKategori();
    final e = widget.event;
    if (e != null) {
      _nama.text = e.judul;
      _deskripsi.text = e.deskripsi;
      _lokasi.text = e.lokasi;
      _alamat.text = e.alamat;
      _narahubung.text = e.narahubung;
      _telepon.text = e.narahubungTelepon;
      _kategori = e.kategori;
      _tanggal = e.tanggal;
      _waktu = e.waktu;
      _berbayar = !e.gratis;
      _harga.text = e.gratis ? '' : ribuan(e.harga);
      _kuota.text = ribuan(e.kuota);
      _tipe = e.tipe;
      if (e.jenisTiket.isNotEmpty) {
        _pakaiJenis = true;
        for (final j in e.jenisTiket) {
          _jenis.add(_BarisJenis(
            id: j.id,
            terjual: j.terjual,
            nama: j.nama,
            harga: j.harga,
            kuota: j.kuota,
            keterangan: j.keterangan,
          ));
        }
      }
      _minAnggota.text = e.minAnggota?.toString() ?? '';
      _maxAnggota.text = e.maxAnggota?.toString() ?? '';
      _banner = e.banner;
    }
  }

  @override
  void dispose() {
    _nama.dispose();
    _deskripsi.dispose();
    _lokasi.dispose();
    _alamat.dispose();
    _narahubung.dispose();
    _telepon.dispose();
    _harga.dispose();
    _kuota.dispose();
    _minAnggota.dispose();
    _maxAnggota.dispose();
    for (final j in [..._jenis, ..._jenisDibuang]) {
      j.dispose();
    }
    super.dispose();
  }

  Future<void> _pilihTanggal() async {
    final now = DateTime.now();
    // Tanggal yang sudah lewat tidak bisa dipilih. Event lama tetap bisa dibuka dengan tanggalnya sendiri.
    final hariIni = DateTime(now.year, now.month, now.day);
    final lama = _tanggal;
    final hasil = await showDatePicker(
      context: context,
      initialDate: lama ?? hariIni,
      firstDate: lama != null && lama.isBefore(hariIni) ? lama : hariIni,
      lastDate: DateTime(now.year + 3),
    );
    if (hasil != null) {
      setState(() {
        _tanggal = hasil;
        _salahTanggal = false;
      });
    }
  }

  Future<void> _pilihWaktu() async {
    final hasil = await showTimePicker(
      context: context,
      initialTime: _waktu ?? const TimeOfDay(hour: 9, minute: 0),
    );
    if (hasil != null) {
      setState(() {
        _waktu = hasil;
        _salahWaktu = false;
      });
    }
  }

  void _lanjut() {
    if (_langkah == 0) {
      final ok = _formInfo.currentState!.validate();
      setState(() {
        _salahTanggal = _tanggal == null;
        _salahWaktu = _waktu == null;
        _salahBanner = _banner == null || _banner!.isEmpty;
      });
      if (!ok || _tanggal == null || _waktu == null || _salahBanner) return;
    } else if (_langkah == 1) {
      if (!_formTiket.currentState!.validate()) return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _langkah++);
  }

  void _kembali() {
    if (_langkah == 0) {
      Navigator.pop(context);
    } else {
      setState(() => _langkah--);
    }
  }

  // Cek kelengkapan sebelum disimpan.
  bool _lengkap() {
    final infoLengkap = _banner != null &&
        _banner!.isNotEmpty &&
        _nama.text.trim().length >= 3 &&
        _kategori != null &&
        _deskripsi.text.trim().isNotEmpty &&
        _lokasi.text.trim().isNotEmpty &&
        _tanggal != null &&
        _waktu != null;

    if (!infoLengkap) {
      setState(() {
        _langkah = 0;
        _salahTanggal = _tanggal == null;
        _salahWaktu = _waktu == null;
        _salahBanner = _banner == null || _banner!.isEmpty;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) => _formInfo.currentState?.validate());
      return false;
    }

    final kuota = angkaDari(_kuota.text) ?? 0;
    final harga = angkaDari(_harga.text) ?? 0;
    final minA = int.tryParse(_minAnggota.text.trim()) ?? 0;
    final maxA = int.tryParse(_maxAnggota.text.trim()) ?? 0;
    final timSalah = _tipeAktif == 'tim' && (minA < 1 || maxA < minA);
    final tiketSalah = _pakaiJenisAktif ? !_jenisValid() : (kuota < 1 || (_berbayar && harga < 1));
    if (tiketSalah || timSalah) {
      setState(() => _langkah = 1);
      WidgetsBinding.instance.addPostFrameCallback((_) => _formTiket.currentState?.validate());
      return false;
    }
    return true;
  }

  void _hidupkanJenis(bool nyala) {
    setState(() {
      _pakaiJenis = nyala;
      if (nyala && _jenis.isEmpty) {
        // Contoh awal supaya tidak kosong. Harga dan kuota isian sebelumnya dipakai untuk Reguler.
        _jenis.add(_BarisJenis(
          nama: 'Reguler',
          harga: _berbayar ? angkaDari(_harga.text) : null,
          kuota: angkaDari(_kuota.text),
        ));
        _jenis.add(_BarisJenis(nama: 'VIP'));
      }
    });
  }

  void _tambahJenis() {
    if (_jenis.length >= 6) return;
    setState(() => _jenis.add(_BarisJenis()));
  }

  void _hapusJenis(_BarisJenis baris) {
    setState(() {
      _jenis.remove(baris);
      _jenisDibuang.add(baris);
    });
  }

  bool _jenisValid() {
    if (_jenis.isEmpty) return false;
    final nama = <String>{};
    for (final j in _jenis) {
      final n = j.nama.text.trim();
      final harga = angkaDari(j.harga.text);
      final kuota = angkaDari(j.kuota.text);
      if (n.length < 2 || !nama.add(n.toLowerCase())) return false;
      if (harga == null || harga < 0) return false;
      if (kuota == null || kuota < 1 || kuota < j.terjual) return false;
    }
    return true;
  }

  List<JenisTiket> _daftarJenis() => [
        for (final j in _jenis)
          JenisTiket(
            id: j.id,
            nama: j.nama.text.trim(),
            harga: angkaDari(j.harga.text)!,
            kuota: angkaDari(j.kuota.text)!,
            terjual: j.terjual,
            keterangan: j.keterangan.text.trim(),
          ),
      ];

  // status draft = simpan saja, menunggu = diajukan ke admin untuk disetujui.
  Future<void> _simpan(StatusEvent status) async {
    if (_menyimpan || !_lengkap()) return;

    final lama = widget.event;
    final jenis = _pakaiJenisAktif ? _daftarJenis() : <JenisTiket>[];

    // Harga = termurah, kuota = total semua jenis.
    final harga = jenis.isNotEmpty
        ? jenis.map((j) => j.harga).reduce((a, b) => a < b ? a : b)
        : (_berbayar ? (angkaDari(_harga.text) ?? 0) : 0);
    final kuota = jenis.isNotEmpty
        ? jenis.fold<int>(0, (jumlah, j) => jumlah + j.kuota)
        : (angkaDari(_kuota.text) ?? 0);

    final baru = OrganizerEvent(
      id: lama?.id ?? '',
      judul: _nama.text.trim(),
      kategori: _kategori!,
      deskripsi: _deskripsi.text.trim(),
      tanggal: _tanggal!,
      waktu: _waktu!,
      lokasi: _lokasi.text.trim(),
      alamat: _alamat.text.trim(),
      narahubung: _narahubung.text.trim(),
      narahubungTelepon: _telepon.text.trim(),
      banner: _banner,
      harga: harga,
      kuota: kuota,
      tipe: _tipeAktif,
      minAnggota: _tipeAktif == 'tim' ? int.tryParse(_minAnggota.text.trim()) : null,
      maxAnggota: _tipeAktif == 'tim' ? int.tryParse(_maxAnggota.text.trim()) : null,
      terjual: lama?.terjual ?? 0,
      status: status,
      jenisTiket: jenis,
    );

    setState(() => _menyimpan = true);
    try {
      final hasil = await simpanEvent(baru);
      if (!mounted) return;
      Navigator.pop(
        context,
        hasil.status == StatusEvent.draft
            ? 'Draft disimpan'
            : hasil.status == StatusEvent.terbit
                ? 'Perubahan disimpan'
                : 'Event diajukan, menunggu persetujuan admin',
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _menyimpan = false);
      tampilPesan(context, '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: BackButton(onPressed: _kembali),
        title: Text(_edit ? 'Edit event' : 'Buat event'),
      ),
      body: Column(
        children: [
          _penunjukLangkah(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: [_langkahInfo, _langkahTiket, _langkahTinjau][_langkah](),
            ),
          ),
          _barBawah(),
        ],
      ),
    );
  }

  Widget _penunjukLangkah() {
    const judul = ['Informasi', 'Tiket', 'Tinjau'];

    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 4, 28, 12),
      child: Row(
        children: [
          for (var i = 0; i < 3; i++) ...[
            Column(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i <= _langkah ? AppColors.primaryBlue : AppColors.infoSoft,
                  ),
                  child: i < _langkah
                      ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
                      : Text(
                          '${i + 1}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: i == _langkah ? Colors.white : AppColors.textMuted,
                          ),
                        ),
                ),
                const SizedBox(height: 4),
                Text(
                  judul[i],
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: i == _langkah ? FontWeight.w600 : FontWeight.normal,
                    color: i <= _langkah ? AppColors.primaryBlue : AppColors.textHint,
                  ),
                ),
              ],
            ),
            if (i < 2)
              Expanded(
                child: Container(
                  height: 2,
                  margin: const EdgeInsets.only(bottom: 16, left: 6, right: 6),
                  color: i < _langkah ? AppColors.primaryBlue : AppColors.infoSoft,
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _barBawah() {
    final terakhir = _langkah == 2;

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
            Expanded(
              child: OutlinedButton(
                onPressed: _menyimpan ? null : () => _simpan(StatusEvent.draft),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primaryBlue,
                  side: BorderSide(color: AppColors.primaryBlue.withValues(alpha: 0.4)),
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Simpan draft', style: TextStyle(fontWeight: FontWeight.w600)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: _menyimpan ? null : (terakhir ? () => _simpan(StatusEvent.menunggu) : _lanjut),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(
                  terakhir ? (_menyimpan ? 'Menyimpan...' : 'Ajukan ke Admin') : 'Lanjut',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---- Langkah 1: informasi ----

  Widget _langkahInfo() {
    return Form(
      key: _formInfo,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _bannerBox(),
          if (_salahBanner) _pesanSalah('Banner event wajib diunggah'),
          const SizedBox(height: 16),
          _label('Nama event'),
          TextFormField(
            controller: _nama,
            textCapitalization: TextCapitalization.words,
            maxLength: 150,
            decoration: _dekor('Tulis nama acara', counter: true),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Nama event wajib diisi' : null,
          ),
          const SizedBox(height: 14),
          _label('Kategori'),
          // Daftar kategori dari server, jadi kategori baru buatan admin langsung bisa dipilih.
          ValueListenableBuilder<List<KategoriEvent>>(
            valueListenable: daftarKategori,
            builder: (context, daftar, _) {
              final nama = [for (final k in daftar) k.nama];
              return DropdownButtonFormField<String>(
                initialValue: nama.contains(_kategori) ? _kategori : null,
                decoration: _dekor(''),
                hint: Text('Pilih kategori', style: TextStyle(fontSize: 13, color: AppColors.textHint)),
                style: TextStyle(fontSize: 13, color: AppColors.textDark),
                borderRadius: BorderRadius.circular(12),
                items: [for (final k in nama) DropdownMenuItem(value: k, child: Text(k))],
                onChanged: (v) => setState(() => _kategori = v),
                validator: (v) => v == null ? 'Pilih kategori' : null,
              );
            },
          ),
          const SizedBox(height: 14),
          _label('Deskripsi'),
          TextFormField(
            controller: _deskripsi,
            minLines: 3,
            maxLines: 5,
            textCapitalization: TextCapitalization.sentences,
            decoration: _dekor('Ceritakan acara secara singkat'),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('Tanggal'),
                    _kotakPilih(
                      icon: Icons.calendar_today_outlined,
                      teks: _tanggal == null ? 'Pilih tanggal' : tanggalEvent(_tanggal!),
                      terisi: _tanggal != null,
                      salah: _salahTanggal,
                      onTap: _pilihTanggal,
                    ),
                    if (_salahTanggal) _pesanSalah('Pilih tanggal'),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('Waktu'),
                    _kotakPilih(
                      icon: Icons.access_time_rounded,
                      teks: _waktu == null ? 'Pilih waktu' : waktuEvent(_waktu!),
                      terisi: _waktu != null,
                      salah: _salahWaktu,
                      onTap: _pilihWaktu,
                    ),
                    if (_salahWaktu) _pesanSalah('Pilih waktu'),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _label('Nama lokasi'),
          TextFormField(
            controller: _lokasi,
            textCapitalization: TextCapitalization.words,
            maxLength: 150,
            decoration: _dekor('Nama gedung atau tempat acara', icon: Icons.location_on_outlined, counter: true),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Nama lokasi wajib diisi' : null,
          ),
          const SizedBox(height: 14),
          _label('Alamat'),
          TextFormField(
            controller: _alamat,
            textCapitalization: TextCapitalization.words,
            maxLength: 255,
            decoration: _dekor('Alamat lengkap (opsional)', counter: true),
          ),
          const SizedBox(height: 14),
          _label('Narahubung'),
          TextFormField(
            controller: _narahubung,
            textCapitalization: TextCapitalization.words,
            maxLength: 100,
            decoration: _dekor('Nama narahubung (opsional)', icon: Icons.person_outline_rounded),
            validator: (v) => (v ?? '').trim().isEmpty && _telepon.text.trim().isNotEmpty
                ? 'Nama narahubung wajib diisi'
                : null,
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _telepon,
            keyboardType: TextInputType.phone,
            maxLength: 20,
            decoration: _dekor('Nomor WhatsApp aktif', icon: Icons.phone_outlined),
            validator: (v) {
              final nomor = (v ?? '').trim();
              if (nomor.isEmpty) {
                return _narahubung.text.trim().isNotEmpty ? 'Nomor WhatsApp wajib diisi' : null;
              }
              final digit = nomor.replaceAll(RegExp(r'[^0-9]'), '').length;
              if (!RegExp(r'^[0-9+\-\s]+$').hasMatch(nomor) || digit < 9 || digit > 15) {
                return 'Nomor WhatsApp tidak valid';
              }
              return null;
            },
          ),
          Padding(
            padding: EdgeInsets.only(top: 6, left: 4),
            child: Text(
              'Isi dengan nomor WhatsApp yang aktif.',
              style: AppText.tiny,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pilihBanner() async {
    if (_mengunggah) return;
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (file == null) return;

      setState(() => _mengunggah = true);
      final url = await EventService.uploadBanner(await file.readAsBytes(), file.name);
      if (mounted) {
        setState(() {
          _banner = url;
          _salahBanner = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      tampilPesan(context, '$e');
    } finally {
      if (mounted) setState(() => _mengunggah = false);
    }
  }

  Widget _bannerBox() {
    final ada = _banner != null && _banner!.isNotEmpty;

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: _pilihBanner,
      child: Container(
        height: ada ? 180 : 96,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _salahBanner ? AppColors.danger : AppColors.primaryBlue.withValues(alpha: 0.35)),
        ),
        child: _mengunggah
            ? const Center(child: CircularProgressIndicator())
            : ada
                ? Stack(
                    fit: StackFit.expand,
                    children: [
                      EventImage(url: _banner, kategori: _kategori),
                      Positioned(
                        right: 8,
                        top: 8,
                        child: Row(
                          children: [
                            _tombolBanner(Icons.edit_outlined, _pilihBanner),
                            const SizedBox(width: 6),
                            _tombolBanner(Icons.delete_outline, () => setState(() => _banner = null)),
                          ],
                        ),
                      ),
                    ],
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_photo_alternate_outlined, size: 28, color: AppColors.primaryBlue),
                      SizedBox(width: 10),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Unggah banner event',
                            style: AppText.itemTitle,
                          ),
                          SizedBox(height: 2),
                          Text('Disarankan rasio 16:9, maks. 2 MB', style: AppText.tiny),
                        ],
                      ),
                    ],
                  ),
      ),
    );
  }

  Widget _tombolBanner(IconData icon, VoidCallback onTap) {
    return Material(
      color: AppColors.surface,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(icon, size: 18, color: AppColors.primaryBlue),
        ),
      ),
    );
  }

  Widget _kotakPilih({
    required IconData icon,
    required String teks,
    required bool terisi,
    required bool salah,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        height: 50,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: salah ? AppColors.danger : AppColors.divider),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: AppColors.textMuted),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                teks,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  color: terisi ? AppColors.textDark : AppColors.textHint,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pesanSalah(String teks) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, left: 12),
      child: Text(teks, style: TextStyle(fontSize: 12, color: AppColors.danger)),
    );
  }

  // ---- Langkah 2: tiket ----

  Widget _langkahTiket() {
    return Form(
      key: _formTiket,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('Jenis pendaftaran'),
          Row(
            children: [
              Expanded(child: _pilihanTipe('tiket', 'Tiket', Icons.confirmation_num_outlined)),
              const SizedBox(width: 10),
              Expanded(child: _pilihanTipe('daftar', 'Daftar', Icons.how_to_reg_outlined)),
              const SizedBox(width: 10),
              Expanded(child: _pilihanTipe('tim', 'Tim', Icons.groups_2_outlined)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            switch (_tipeAktif) {
              'tiket' => 'Peserta memesan tiket, cocok untuk konser atau pertunjukan.',
              'tim' => 'Perwakilan mendaftarkan tim beserta daftar anggotanya, cocok untuk lomba.',
              _ => 'Peserta mendaftar sebagai perorangan, cocok untuk seminar atau workshop.',
            },
            style: AppText.caption,
          ),
          if (_tipeAktif == 'tiket') ...[
            const SizedBox(height: 14),
            _saklarJenis(),
          ],
          const SizedBox(height: 14),
          if (_pakaiJenisAktif)
            ..._editorJenis()
          else ...[
          _label(_tipeAktif == 'tiket' ? 'Biaya tiket' : 'Biaya pendaftaran'),
          Row(
            children: [
              Expanded(child: _pilihanJenis('Gratis', Icons.card_giftcard_rounded, !_berbayar)),
              const SizedBox(width: 12),
              Expanded(child: _pilihanJenis('Berbayar', Icons.payments_outlined, _berbayar)),
            ],
          ),
          if (_berbayar) ...[
            const SizedBox(height: 14),
            _label(_tipeAktif == 'tim' ? 'Biaya per tim' : 'Harga tiket'),
            TextFormField(
              controller: _harga,
              keyboardType: TextInputType.number,
              inputFormatters: const [FormatRibuan()],
              decoration: _dekor('Masukkan harga tiket').copyWith(prefixText: 'Rp '),
              validator: (v) {
                final n = angkaDari(v);
                if (n == null || n <= 0) return 'Isi harga lebih dari 0';
                return null;
              },
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.warningSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline_rounded, size: 16, color: AppColors.warningDark),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Pembayaran lewat QRIS. Pendaftaran aktif otomatis setelah pembayaran terdeteksi.',
                      style: TextStyle(fontSize: 12, color: AppColors.warningDark),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          _label(_tipeAktif == 'tim' ? 'Kuota tim' : 'Kuota peserta'),
          TextFormField(
            controller: _kuota,
            keyboardType: TextInputType.number,
            inputFormatters: const [FormatRibuan()],
            decoration: _dekor(_tipeAktif == 'tim' ? 'Jumlah tim' : 'Jumlah peserta')
                .copyWith(suffixText: _tipeAktif == 'tim' ? 'tim' : 'tiket'),
            validator: (v) {
              final n = angkaDari(v);
              if (n == null || n <= 0) return 'Isi kuota lebih dari 0';
              return null;
            },
          ),
          ],
          if (_tipeAktif == 'tim') ...[
            const SizedBox(height: 14),
            _label('Jumlah anggota per tim'),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _minAnggota,
                    keyboardType: TextInputType.number,
                    decoration: _dekor('Minimal').copyWith(suffixText: 'orang'),
                    validator: (v) {
                      final n = int.tryParse((v ?? '').trim());
                      if (n == null || n < 1) return 'Isi minimal 1';
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _maxAnggota,
                    keyboardType: TextInputType.number,
                    decoration: _dekor('Maksimal').copyWith(suffixText: 'orang'),
                    validator: (v) {
                      final n = int.tryParse((v ?? '').trim());
                      final min = int.tryParse(_minAnggota.text.trim()) ?? 1;
                      if (n == null || n < min) return 'Tidak boleh di bawah minimal';
                      if (n > 50) return 'Maksimal 50';
                      return null;
                    },
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _saklarJenis() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Beberapa jenis tiket', style: AppText.subtitle),
                const SizedBox(height: 2),
                Text(
                  'Misalnya Reguler, VIP, dan VVIP dengan harga dan kuota masing-masing.',
                  style: AppText.caption,
                ),
              ],
            ),
          ),
          Switch(value: _pakaiJenis, onChanged: _hidupkanJenis),
        ],
      ),
    );
  }

  List<Widget> _editorJenis() {
    return [
      _label('Jenis tiket'),
      for (var i = 0; i < _jenis.length; i++) _kartuJenis(i, _jenis[i]),
      if (_jenis.length < 6)
        OutlinedButton.icon(
          onPressed: _tambahJenis,
          icon: const Icon(Icons.add_rounded, size: 18),
          label: const Text('Tambah jenis tiket'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(46),
            foregroundColor: AppColors.primaryBlue,
            side: BorderSide(color: AppColors.primaryBlue),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      const SizedBox(height: 8),
      Text(
        'Di aplikasi peserta, harga tampil mulai dari jenis yang paling murah. Maksimal 6 jenis.',
        style: AppText.caption,
      ),
    ];
  }

  Widget _kartuJenis(int urutan, _BarisJenis j) {
    final bisaHapus = _jenis.length > 1 && j.terjual == 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  j.terjual > 0 ? 'Jenis ${urutan + 1} (${j.terjual} terdaftar)' : 'Jenis ${urutan + 1}',
                  style: AppText.label,
                ),
              ),
              if (bisaHapus)
                InkWell(
                  onTap: () => _hapusJenis(j),
                  borderRadius: BorderRadius.circular(20),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(Icons.delete_outline_rounded, size: 20, color: AppColors.danger),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: j.nama,
            textCapitalization: TextCapitalization.words,
            maxLength: 40,
            decoration: _dekor('Nama jenis tiket'),
            validator: (v) {
              final n = (v ?? '').trim();
              if (n.length < 2) return 'Isi nama jenis tiket';
              final kembar = _jenis.where((x) => x.nama.text.trim().toLowerCase() == n.toLowerCase()).length > 1;
              return kembar ? 'Nama jenis tidak boleh sama' : null;
            },
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  controller: j.harga,
                  keyboardType: TextInputType.number,
                  inputFormatters: const [FormatRibuan()],
                  decoration: _dekor('Harga').copyWith(prefixText: 'Rp '),
                  validator: (v) {
                    final n = angkaDari(v);
                    return n == null || n < 0 ? 'Isi harga (0 = gratis)' : null;
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: j.kuota,
                  keyboardType: TextInputType.number,
                  inputFormatters: const [FormatRibuan()],
                  decoration: _dekor('Kuota').copyWith(suffixText: 'tiket'),
                  validator: (v) {
                    final n = angkaDari(v);
                    if (n == null || n < 1) return 'Isi kuota';
                    if (n < j.terjual) return 'Minimal ${j.terjual}';
                    return null;
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: j.keterangan,
            maxLength: 150,
            decoration: _dekor('Keterangan (opsional)', counter: true),
          ),
        ],
      ),
    );
  }

  Widget _pilihanTipe(String nilai, String label, IconData icon) {
    final aktif = _tipeAktif == nilai;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => setState(() => _tipe = nilai),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: aktif ? AppColors.primaryBlue.withValues(alpha: 0.08) : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: aktif ? AppColors.primaryBlue : AppColors.divider,
            width: aktif ? 1.5 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, size: 22, color: aktif ? AppColors.primaryBlue : AppColors.textMuted),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: aktif ? AppColors.primaryBlue : AppColors.textDark,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pilihanJenis(String label, IconData icon, bool aktif) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => setState(() => _berbayar = label == 'Berbayar'),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: aktif ? AppColors.primaryBlue.withValues(alpha: 0.08) : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: aktif ? AppColors.primaryBlue : AppColors.divider,
            width: aktif ? 1.5 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, size: 22, color: aktif ? AppColors.primaryBlue : AppColors.textMuted),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: aktif ? AppColors.primaryBlue : AppColors.textDark,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---- Langkah 3: tinjau ----

  Widget _langkahTinjau() {
    final harga = _berbayar ? angkaDari(_harga.text) ?? 0 : 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _nama.text.trim(),
            style: AppText.sectionTitle,
          ),
          const SizedBox(height: 4),
          Text(_kategori ?? '-', style: AppText.caption),
          Divider(height: 24, color: AppColors.surfaceMuted),
          _baris(Icons.calendar_today_outlined, 'Tanggal', _tanggal == null ? '-' : tanggalEvent(_tanggal!)),
          _baris(Icons.access_time_rounded, 'Waktu', _waktu == null ? '-' : waktuEvent(_waktu!)),
          _baris(Icons.location_on_outlined, 'Lokasi', _lokasi.text.trim().isEmpty ? '-' : _lokasi.text.trim()),
          if (_alamat.text.trim().isNotEmpty) _baris(Icons.map_outlined, 'Alamat', _alamat.text.trim()),
          if (_narahubung.text.trim().isNotEmpty)
            _baris(
              Icons.support_agent_outlined,
              'Narahubung',
              '${_narahubung.text.trim()} (${_telepon.text.trim()})',
            ),
          Divider(height: 24, color: AppColors.surfaceMuted),
          _baris(
            Icons.how_to_reg_outlined,
            'Jenis',
            switch (_tipeAktif) { 'tiket' => 'Tiket', 'tim' => 'Pendaftaran tim', _ => 'Pendaftaran perorangan' },
          ),
          if (_pakaiJenisAktif)
            for (final j in _jenis)
              _baris(
                Icons.sell_outlined,
                j.nama.text.trim().isEmpty ? 'Jenis tiket' : j.nama.text.trim(),
                '${(angkaDari(j.harga.text) ?? 0) == 0 ? 'Gratis' : formatRupiah(angkaDari(j.harga.text) ?? 0)}, kuota ${j.kuota.text.trim()}',
              )
          else ...[
            _baris(Icons.confirmation_num_outlined, _tipeAktif == 'tim' ? 'Biaya per tim' : (_tipeAktif == 'daftar' ? 'Biaya' : 'Harga'), harga == 0 ? 'Gratis' : formatRupiah(harga)),
            _baris(Icons.groups_outlined, 'Kuota', '${_kuota.text.trim()} ${switch (_tipeAktif) { 'tim' => 'tim', 'daftar' => 'peserta', _ => 'tiket' }}'),
          ],
          if (_tipeAktif == 'tim')
            _baris(Icons.group_add_outlined, 'Anggota per tim', '${_minAnggota.text.trim()} - ${_maxAnggota.text.trim()} orang'),
          if (_deskripsi.text.trim().isNotEmpty) ...[
            Divider(height: 24, color: AppColors.surfaceMuted),
            Text(
              _deskripsi.text.trim(),
              style: TextStyle(fontSize: 12, height: 1.5, color: AppColors.textBody),
            ),
          ],
        ],
      ),
    );
  }

  Widget _baris(IconData icon, String label, String nilai) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.textMuted),
          const SizedBox(width: 10),
          SizedBox(
            width: 96,
            child: Text(label, style: AppText.caption),
          ),
          Expanded(
            child: Text(
              nilai,
              style: AppText.itemTitle,
            ),
          ),
        ],
      ),
    );
  }

  Widget _label(String teks) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, left: 2),
      child: Text(
        teks,
        style: AppText.label,
      ),
    );
  }

  // [counter] menampilkan hitungan karakter (untuk isian yang bisa panjang); selain itu disembunyikan.
  InputDecoration _dekor(String hint, {IconData? icon, bool counter = false}) {
    return appInput(hint: hint, icon: icon, sembunyikanCounter: !counter);
  }
}

// Isian satu jenis tiket di form. Controller-nya dibuang di dispose milik State.
class _BarisJenis {
  final int? id; // kosong = jenis baru
  final int terjual;
  final TextEditingController nama;
  final TextEditingController harga;
  final TextEditingController kuota;
  final TextEditingController keterangan;

  _BarisJenis({
    this.id,
    this.terjual = 0,
    String nama = '',
    int? harga,
    int? kuota,
    String keterangan = '',
  })  : nama = TextEditingController(text: nama),
        harga = TextEditingController(text: harga == null ? '' : ribuan(harga)),
        kuota = TextEditingController(text: kuota == null ? '' : ribuan(kuota)),
        keterangan = TextEditingController(text: keterangan);

  void dispose() {
    nama.dispose();
    harga.dispose();
    kuota.dispose();
    keterangan.dispose();
  }
}
