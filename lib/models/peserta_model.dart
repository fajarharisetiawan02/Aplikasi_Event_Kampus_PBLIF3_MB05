import '../utils/organizer_participant_store.dart' show StatusPeserta;

int _int(dynamic v) {
  if (v is num) return v.toInt();
  return int.tryParse('${v ?? ''}') ?? 0;
}

// Event milik penyelenggara, dipakai untuk pilihan event di layar Peserta.
class EventPeserta {
  final int id;
  final String judul;

  const EventPeserta({required this.id, required this.judul});

  factory EventPeserta.fromJson(Map<String, dynamic> json) {
    return EventPeserta(id: _int(json['id']), judul: '${json['judul'] ?? ''}');
  }
}

class PesertaModel {
  final int id;
  final int eventId;
  final String kode;
  final String nama;
  final String nim;
  final String email;
  final String noHp;
  final int jumlah;
  final int totalHarga;
  final String metode; // cash, qris, gratis
  final String statusServer; // menunggu_pembayaran, lunas, hadir, dibatalkan
  final String? namaTim;
  final String? jenis; // nama jenis tiket (Reguler, VIP, ...), kosong kalau event tanpa jenis tiket

  const PesertaModel({
    required this.id,
    required this.eventId,
    required this.kode,
    required this.nama,
    required this.nim,
    required this.email,
    required this.noHp,
    required this.jumlah,
    required this.totalHarga,
    required this.metode,
    required this.statusServer,
    required this.namaTim,
    this.jenis,
  });

  // Respons peserta dari server tidak memuat id event, jadi diisi dari event yang diminta.
  factory PesertaModel.fromJson(Map<String, dynamic> json, {required int eventId}) {
    final p = Map<String, dynamic>.from(json['peserta'] ?? const {});
    return PesertaModel(
      id: _int(json['id']),
      eventId: eventId,
      kode: '${json['kode'] ?? ''}',
      nama: '${p['nama'] ?? ''}',
      nim: '${p['nim'] ?? ''}',
      email: '${p['email'] ?? ''}',
      noHp: '${p['no_hp'] ?? ''}',
      jumlah: _int(json['jumlah']),
      totalHarga: _int(json['total_harga']),
      metode: '${json['metode'] ?? ''}',
      statusServer: '${json['status'] ?? ''}',
      namaTim: json['nama_tim'] as String?,
      jenis: json['jenis'] as String?,
    );
  }

  StatusPeserta get status {
    switch (statusServer) {
      case 'lunas':
        return StatusPeserta.lunas;
      case 'hadir':
        return StatusPeserta.hadir;
      case 'dibatalkan':
        return StatusPeserta.batal;
      default:
        return StatusPeserta.menunggu;
    }
  }
}
