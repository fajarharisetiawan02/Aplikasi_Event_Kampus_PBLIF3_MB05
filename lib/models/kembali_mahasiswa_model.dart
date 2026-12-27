int _int(dynamic v) => (v as num?)?.toInt() ?? 0;

// Permintaan penyelenggara untuk kembali menjadi mahasiswa. Status: menunggu, disetujui, ditolak.
class PermintaanKembali {
  final int id;
  final String alasan;
  final String status;
  final String? alasanAdmin;
  final DateTime? diajukan;

  const PermintaanKembali({
    required this.id,
    required this.alasan,
    required this.status,
    this.alasanAdmin,
    this.diajukan,
  });

  bool get menunggu => status == 'menunggu';

  factory PermintaanKembali.fromJson(Map<String, dynamic> json) {
    final catatan = '${json['alasan_admin'] ?? ''}'.trim();

    return PermintaanKembali(
      id: _int(json['id']),
      alasan: '${json['alasan'] ?? ''}',
      status: '${json['status'] ?? 'menunggu'}',
      alasanAdmin: catatan.isEmpty ? null : catatan,
      diajukan: DateTime.tryParse('${json['diajukan'] ?? ''}')?.toLocal(),
    );
  }
}

// Hal yang masih menggantung pada penyelenggara, dan permintaan terakhirnya.
class RingkasanKembali {
  final int eventBerjalan;
  final int saldo;
  final bool bisaDiajukan;
  final PermintaanKembali? permintaan;

  const RingkasanKembali({
    required this.eventBerjalan,
    required this.saldo,
    required this.bisaDiajukan,
    this.permintaan,
  });

  factory RingkasanKembali.fromJson(Map<String, dynamic> json) {
    return RingkasanKembali(
      eventBerjalan: _int(json['event_berjalan']),
      saldo: _int(json['saldo']),
      bisaDiajukan: json['bisa_diajukan'] == true,
      permintaan: json['permintaan'] is Map
          ? PermintaanKembali.fromJson(Map<String, dynamic>.from(json['permintaan']))
          : null,
    );
  }
}
