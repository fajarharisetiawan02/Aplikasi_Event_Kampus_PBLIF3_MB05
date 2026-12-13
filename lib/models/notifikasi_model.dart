import 'event_model.dart' show formatTanggal;

class Notifikasi {
  final int id;
  final String jenis;
  final String judul;
  final String pesan;
  final Map<String, dynamic> data;
  final bool dibaca;
  final DateTime dibuat;

  const Notifikasi({
    required this.id,
    required this.jenis,
    required this.judul,
    required this.pesan,
    required this.data,
    required this.dibaca,
    required this.dibuat,
  });

  factory Notifikasi.fromJson(Map<String, dynamic> json) {
    final data = json['data'];
    return Notifikasi(
      id: json['id'] as int,
      jenis: json['jenis'] as String? ?? '',
      judul: json['judul'] as String? ?? '',
      pesan: json['pesan'] as String? ?? '',
      data: data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{},
      dibaca: json['dibaca'] == true,
      dibuat: (DateTime.tryParse(json['dibuat'] as String? ?? '') ?? DateTime.now()).toLocal(),
    );
  }

  Notifikasi sudahDibaca() => Notifikasi(
        id: id,
        jenis: jenis,
        judul: judul,
        pesan: pesan,
        data: data,
        dibaca: true,
        dibuat: dibuat,
      );

  // Tujuan saat notifikasi dibuka. Tiap peran memakai yang relevan untuknya.
  bool get untukTiket => const {
        'tiket_aktif',
        'menunggu_pembayaran',
        'pembayaran_lunas',
        'pesanan_kedaluwarsa',
        'hadir',
        'pendaftaran_dibatalkan',
        'event_dibatalkan',
      }.contains(jenis);

  bool get untukEventPenyelenggara => const {'event_disetujui', 'event_ditolak', 'event_dibatalkan'}.contains(jenis);

  bool get untukPeserta => const {'pendaftar_baru', 'pembayaran_masuk', 'pendaftaran_batal'}.contains(jenis);

  bool get untukEventAdmin => jenis == 'event_menunggu';

  bool get untukPengajuanAdmin => jenis == 'pengajuan_baru';

  // "5 menit lalu", "Kemarin", atau tanggal untuk yang sudah lama.
  String get waktuRelatif {
    final selisih = DateTime.now().difference(dibuat);
    if (selisih.inMinutes < 1) return 'Baru saja';
    if (selisih.inMinutes < 60) return '${selisih.inMinutes} menit lalu';
    if (selisih.inHours < 24) return '${selisih.inHours} jam lalu';
    if (selisih.inDays < 7) return '${selisih.inDays} hari lalu';
    return formatTanggal(dibuat);
  }
}

class HalamanNotifikasi {
  final List<Notifikasi> item;
  final int belumDibaca;
  final bool adaLagi;

  const HalamanNotifikasi({required this.item, required this.belumDibaca, required this.adaLagi});
}
