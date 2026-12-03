int _int(dynamic v) => (v as num?)?.toInt() ?? 0;

class EventRingkas {
  final int id;
  final String judul;
  final String tanggal; // format yyyy-MM-dd dari server
  final String lokasi;
  final String? banner;
  final String status;
  final int harga;
  final int kuota;
  final int terjual;
  final int pendapatan;

  const EventRingkas({
    required this.id,
    required this.judul,
    required this.tanggal,
    required this.lokasi,
    required this.banner,
    required this.status,
    required this.harga,
    required this.kuota,
    required this.terjual,
    required this.pendapatan,
  });

  factory EventRingkas.fromJson(Map<String, dynamic> json) {
    return EventRingkas(
      id: _int(json['id']),
      judul: '${json['judul'] ?? ''}',
      tanggal: '${json['tanggal'] ?? ''}',
      lokasi: '${json['lokasi'] ?? ''}',
      banner: json['banner'] as String?,
      status: '${json['status'] ?? ''}',
      harga: _int(json['harga']),
      kuota: _int(json['kuota']),
      terjual: _int(json['terjual']),
      pendapatan: _int(json['pendapatan']),
    );
  }
}

class DashboardPenyelenggara {
  final int totalEvent;
  final int eventAktif;
  final int tiketTerjual;
  final int pesertaHadir;
  final int totalPendapatan;
  final int pembayaranBelumSelesai;
  final int eventMenunggu;
  final int eventDitolak;
  final List<EventRingkas> eventTerbaru;

  const DashboardPenyelenggara({
    required this.totalEvent,
    required this.eventAktif,
    required this.tiketTerjual,
    required this.pesertaHadir,
    required this.totalPendapatan,
    required this.pembayaranBelumSelesai,
    required this.eventMenunggu,
    required this.eventDitolak,
    required this.eventTerbaru,
  });

  factory DashboardPenyelenggara.fromJson(Map<String, dynamic> json) {
    final daftar = (json['event_terbaru'] as List? ?? const []);
    return DashboardPenyelenggara(
      totalEvent: _int(json['total_event']),
      eventAktif: _int(json['event_aktif']),
      tiketTerjual: _int(json['tiket_terjual']),
      pesertaHadir: _int(json['peserta_hadir']),
      totalPendapatan: _int(json['total_pendapatan']),
      pembayaranBelumSelesai: _int(json['pembayaran_belum_selesai']),
      eventMenunggu: _int(json['event_menunggu']),
      eventDitolak: _int(json['event_ditolak']),
      eventTerbaru: daftar
          .map((e) => EventRingkas.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}
