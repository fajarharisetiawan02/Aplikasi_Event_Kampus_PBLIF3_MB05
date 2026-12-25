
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
        'jadwal_berubah',
        'refund_selesai',
        'refund_ditolak',
      }.contains(jenis);

  // Status akun atau pengajuan dibuka di Profil.
  bool get untukProfil => const {
        'pengajuan_disetujui',
        'pengajuan_ditolak',
        'akses_dicabut',
        'kembali_mahasiswa_disetujui',
        'kembali_mahasiswa_ditolak',
      }.contains(jenis);

  bool get untukEventPenyelenggara => const {'event_disetujui', 'event_ditolak', 'event_dibatalkan'}.contains(jenis);

  bool get untukPeserta => const {'pendaftar_baru', 'pembayaran_masuk', 'pendaftaran_batal'}.contains(jenis);

  bool get untukEventAdmin => jenis == 'event_menunggu';

  bool get untukPengajuanAdmin => jenis == 'pengajuan_baru';

  // Pengajuan penarikan baru: admin memprosesnya. Keputusan admin: penyelenggara melihat saldonya.
  bool get untukPenarikanAdmin => jenis == 'penarikan_baru';

  bool get untukRefundAdmin => jenis == 'refund_baru';

  bool get untukKembaliAdmin => jenis == 'permintaan_kembali';

  bool get untukPenarikanPenyelenggara =>
      const {'penarikan_disetujui', 'penarikan_ditolak', 'penarikan_dicairkan'}.contains(jenis);

  // Hari ini tampil jaraknya, hari lain cukup jam.
  String get waktuRelatif {
    final sekarang = DateTime.now();
    final hariIni = dibuat.year == sekarang.year && dibuat.month == sekarang.month && dibuat.day == sekarang.day;
    if (!hariIni) {
      return '${dibuat.hour.toString().padLeft(2, '0')}.${dibuat.minute.toString().padLeft(2, '0')}';
    }
    final selisih = sekarang.difference(dibuat);
    if (selisih.inMinutes < 1) return 'Baru saja';
    if (selisih.inMinutes < 60) return '${selisih.inMinutes} menit lalu';
    return '${selisih.inHours} jam lalu';
  }
}

class HalamanNotifikasi {
  final List<Notifikasi> item;
  final int belumDibaca;
  final bool adaLagi;

  const HalamanNotifikasi({required this.item, required this.belumDibaca, required this.adaLagi});
}
