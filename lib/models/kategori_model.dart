// Kategori event (Musik, Seminar, dan seterusnya) yang dikelola admin.
class KategoriEvent {
  final int id;
  final String nama;
  final String ikon; // kunci ikon, diubah ke ikon Material lewat ikonKategoriDari()
  final int jumlahEvent; // hanya terisi di daftar admin

  const KategoriEvent({
    required this.id,
    required this.nama,
    required this.ikon,
    this.jumlahEvent = 0,
  });

  factory KategoriEvent.fromJson(Map<String, dynamic> json) {
    return KategoriEvent(
      id: (json['id'] as num).toInt(),
      nama: json['nama'] as String,
      ikon: (json['ikon'] as String?) ?? 'category',
      jumlahEvent: (json['jumlah_event'] as num?)?.toInt() ?? 0,
    );
  }
}
