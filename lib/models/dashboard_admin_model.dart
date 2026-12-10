int _int(dynamic v) => (v as num?)?.toInt() ?? 0;

class TrenBulan {
  final int tahun;
  final int bulan; // 1-12
  final int tiket;
  final int pendapatan;

  const TrenBulan({required this.tahun, required this.bulan, required this.tiket, required this.pendapatan});

  factory TrenBulan.fromJson(Map<String, dynamic> json) {
    final bagian = '${json['bulan'] ?? ''}'.split('-'); // format yyyy-MM dari server
    return TrenBulan(
      tahun: bagian.isNotEmpty ? int.tryParse(bagian[0]) ?? 0 : 0,
      bulan: bagian.length > 1 ? int.tryParse(bagian[1]) ?? 1 : 1,
      tiket: _int(json['tiket']),
      pendapatan: _int(json['pendapatan']),
    );
  }
}

// Ringkasan seluruh platform untuk Beranda admin.
class DashboardAdmin {
  final int tiketTerjual;
  final int pendapatan;
  final int pesertaHadir;
  final int menungguPembayaran;
  final int eventTerbit;
  final int eventMenunggu;
  final List<TrenBulan> tren;

  const DashboardAdmin({
    required this.tiketTerjual,
    required this.pendapatan,
    required this.pesertaHadir,
    required this.menungguPembayaran,
    required this.eventTerbit,
    required this.eventMenunggu,
    required this.tren,
  });

  factory DashboardAdmin.fromJson(Map<String, dynamic> json) {
    final daftar = (json['tren'] as List? ?? const []);
    return DashboardAdmin(
      tiketTerjual: _int(json['tiket_terjual']),
      pendapatan: _int(json['pendapatan']),
      pesertaHadir: _int(json['peserta_hadir']),
      menungguPembayaran: _int(json['menunggu_pembayaran']),
      eventTerbit: _int(json['event_terbit']),
      eventMenunggu: _int(json['event_menunggu']),
      tren: daftar.map((e) => TrenBulan.fromJson(Map<String, dynamic>.from(e as Map))).toList(),
    );
  }
}
