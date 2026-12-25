const _bulan = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];

String formatTanggal(DateTime d) => '${d.day} ${_bulan[d.month - 1]} ${d.year}';

String formatRupiah(int value) {
  if (value == 0) return 'Gratis';
  final angka = value.toString().replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
        (m) => '${m[1]}.',
      );
  return 'Rp$angka';
}

// Satu jenis tiket pada sebuah event, misalnya Reguler, VIP, atau VVIP.
class JenisTiket {
  final int? id; // kosong = jenis baru yang belum disimpan
  final String nama;
  final int harga;
  final int kuota;
  final int terjual;
  final String keterangan;

  const JenisTiket({
    this.id,
    required this.nama,
    required this.harga,
    required this.kuota,
    this.terjual = 0,
    this.keterangan = '',
  });

  factory JenisTiket.fromJson(Map<String, dynamic> json) {
    return JenisTiket(
      id: json['id'] as int?,
      nama: json['nama'] ?? '',
      harga: json['harga'] ?? 0,
      kuota: json['kuota'] ?? 0,
      terjual: json['terjual'] ?? 0,
      keterangan: json['keterangan'] ?? '',
    );
  }

  // Yang dikirim ke API saat penyelenggara menyimpan event.
  Map<String, dynamic> toApi() => {
        'id': id,
        'nama': nama,
        'harga': harga,
        'kuota': kuota,
        'keterangan': keterangan.trim().isEmpty ? null : keterangan.trim(),
      };

  int get sisa => kuota - terjual;
  bool get habis => sisa <= 0;
  bool get gratis => harga == 0;
  String get hargaLabel => formatRupiah(harga);
}

List<JenisTiket> bacaJenisTiket(dynamic data) {
  if (data is! List) return const [];
  return data.map((e) => JenisTiket.fromJson(Map<String, dynamic>.from(e))).toList();
}

class EventModel {
  final int id;
  final String judul;
  final String deskripsi;
  final String kategori;
  final String? bannerUrl;
  final DateTime tanggal;
  final String? waktu;
  final String lokasi;
  final int harga;
  final int kuota;
  final int kuotaTerjual;
  final String organizer;
  final String narahubung;
  final String narahubungTelepon;
  final String tipe; // tiket, daftar, atau tim
  final int? minAnggota;
  final int? maxAnggota;
  final List<JenisTiket> jenisTiket;

  EventModel({
    required this.id,
    required this.judul,
    required this.deskripsi,
    required this.kategori,
    required this.bannerUrl,
    required this.tanggal,
    required this.waktu,
    required this.lokasi,
    required this.harga,
    required this.kuota,
    required this.kuotaTerjual,
    required this.organizer,
    this.narahubung = '',
    this.narahubungTelepon = '',
    this.tipe = 'daftar',
    this.minAnggota,
    this.maxAnggota,
    this.jenisTiket = const [],
  });

  factory EventModel.fromJson(Map<String, dynamic> json) {
    final organizer = json['organizer'];
    return EventModel(
      id: json['id'] as int,
      judul: json['judul'] ?? '',
      deskripsi: json['deskripsi'] ?? '',
      kategori: json['kategori'] ?? '',
      bannerUrl: json['banner_url'],
      tanggal: DateTime.parse(json['tanggal']),
      waktu: json['waktu'],
      lokasi: json['lokasi'] ?? '',
      harga: json['harga'] ?? 0,
      kuota: json['kuota'] ?? 0,
      kuotaTerjual: json['kuota_terjual'] ?? 0,
      organizer: organizer is Map ? (organizer['nama'] ?? '') : '',
      narahubung: json['narahubung'] ?? '',
      narahubungTelepon: json['narahubung_telepon'] ?? '',
      tipe: json['tipe'] ?? 'daftar',
      minAnggota: json['min_anggota'] as int?,
      maxAnggota: json['max_anggota'] as int?,
      jenisTiket: bacaJenisTiket(json['jenis_tiket']),
    );
  }

  bool get isTiket => tipe == 'tiket';
  bool get isTim => tipe == 'tim';

  // Jenis event: Tiket, Tim, atau Daftar.
  String get labelTipe => isTiket ? 'Tiket' : (isTim ? 'Tim' : 'Daftar');

  int get sisaKuota => kuota - kuotaTerjual;
  bool get isGratis => harga == 0;
  bool get isHabis => sisaKuota <= 0;
  bool get isLewat {
    final now = DateTime.now();
    return tanggal.isBefore(DateTime(now.year, now.month, now.day));
  }

  bool get punyaNarahubung =>
      narahubung.trim().isNotEmpty || narahubungTelepon.trim().isNotEmpty;

  String get hargaLabel => formatRupiah(harga);

  bool get punyaJenis => jenisTiket.isNotEmpty;

  // Versi singkat untuk daftar: "Rp150.000+" kalau harga antar jenis berbeda.
  String get hargaRingkas {
    final beda = jenisTiket.map((j) => j.harga).toSet().length > 1;
    return beda ? '${formatRupiah(harga)}+' : formatRupiah(harga);
  }

  // Harga di tombol pesan. Kalau harga antar jenis berbeda, tampil "Mulai ...".
  String get hargaMulaiLabel {
    final beda = jenisTiket.map((j) => j.harga).toSet().length > 1;
    return beda ? 'Mulai ${formatRupiah(harga)}' : formatRupiah(harga);
  }

  String get tanggalLabel => formatTanggal(tanggal);
}
