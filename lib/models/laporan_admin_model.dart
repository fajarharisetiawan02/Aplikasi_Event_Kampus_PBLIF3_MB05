int _int(dynamic v) => (v as num?)?.toInt() ?? 0;

// Satu baris laporan: rekap satu event.
class LaporanBaris {
  final int id;
  final String judul;
  final String kategori;
  final String penyelenggara;
  final DateTime? tanggal;
  final String status; // published atau cancelled
  final int kuota;
  final int tiketTerjual;
  final int hadir;
  final int pendapatan;

  const LaporanBaris({
    required this.id,
    required this.judul,
    required this.kategori,
    required this.penyelenggara,
    required this.tanggal,
    required this.status,
    required this.kuota,
    required this.tiketTerjual,
    required this.hadir,
    required this.pendapatan,
  });

  bool get dibatalkan => status == 'cancelled';

  factory LaporanBaris.fromJson(Map<String, dynamic> json) {
    return LaporanBaris(
      id: _int(json['id']),
      judul: '${json['judul'] ?? ''}',
      kategori: '${json['kategori'] ?? ''}',
      penyelenggara: '${json['penyelenggara'] ?? '-'}',
      tanggal: DateTime.tryParse('${json['tanggal'] ?? ''}'),
      status: '${json['status'] ?? ''}',
      kuota: _int(json['kuota']),
      tiketTerjual: _int(json['tiket_terjual']),
      hadir: _int(json['hadir']),
      pendapatan: _int(json['pendapatan']),
    );
  }
}

class LaporanTotal {
  final int event;
  final int tiketTerjual;
  final int hadir;
  final int pendapatan;

  const LaporanTotal({
    required this.event,
    required this.tiketTerjual,
    required this.hadir,
    required this.pendapatan,
  });

  factory LaporanTotal.fromJson(Map<String, dynamic> json) {
    return LaporanTotal(
      event: _int(json['event']),
      tiketTerjual: _int(json['tiket_terjual']),
      hadir: _int(json['hadir']),
      pendapatan: _int(json['pendapatan']),
    );
  }
}

// Laporan rekap per event untuk admin.
class LaporanAdmin {
  final List<LaporanBaris> baris;
  final LaporanTotal total;

  const LaporanAdmin({required this.baris, required this.total});

  factory LaporanAdmin.fromJson(Map<String, dynamic> json) {
    final daftar = json['baris'] is List ? json['baris'] as List : const [];
    return LaporanAdmin(
      baris: daftar.map((e) => LaporanBaris.fromJson(Map<String, dynamic>.from(e))).toList(),
      total: LaporanTotal.fromJson(Map<String, dynamic>.from(json['total'] ?? const {})),
    );
  }
}
