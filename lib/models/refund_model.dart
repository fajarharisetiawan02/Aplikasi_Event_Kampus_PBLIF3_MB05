import 'penarikan_model.dart';

int _int(dynamic v) => (v as num?)?.toInt() ?? 0;

// Status satu pengajuan refund. Nilainya sama dengan kolom status di backend.
enum StatusRefund { menunggu, selesai, ditolak }

StatusRefund _status(String? s) {
  return StatusRefund.values.firstWhere((e) => e.name == s, orElse: () => StatusRefund.menunggu);
}

// Pengajuan refund tiket QRIS dari event yang dibatalkan.
class Refund {
  final int id;
  final int registrationId;
  final int nominal;
  final String bank;
  final String nomorRekening;
  final String atasNama;
  final StatusRefund status;
  final String? catatanAdmin;

  // Nomor referensi bukti transfer yang diisi admin saat refund selesai.
  final String? referensi;
  final DateTime? dibuat;
  final DateTime? diproses;

  // Hanya ada di daftar admin.
  final String pesertaNama;
  final String pesertaEmail;
  final String eventJudul;
  final String kode;

  const Refund({
    required this.id,
    required this.registrationId,
    required this.nominal,
    required this.bank,
    required this.nomorRekening,
    required this.atasNama,
    required this.status,
    this.catatanAdmin,
    this.referensi,
    this.dibuat,
    this.diproses,
    this.pesertaNama = '',
    this.pesertaEmail = '',
    this.eventJudul = '',
    this.kode = '',
  });

  String get statusLabel {
    switch (status) {
      case StatusRefund.menunggu:
        return 'Menunggu';
      case StatusRefund.selesai:
        return 'Selesai';
      case StatusRefund.ditolak:
        return 'Ditolak';
    }
  }

  String get nominalLabel => rupiahPenuh(nominal);

  factory Refund.fromJson(Map<String, dynamic> json) {
    final peserta = json['peserta'] is Map ? Map<String, dynamic>.from(json['peserta']) : const <String, dynamic>{};
    final event = json['event'] is Map ? Map<String, dynamic>.from(json['event']) : const <String, dynamic>{};
    final catatan = '${json['catatan_admin'] ?? ''}'.trim();
    final referensi = '${json['referensi_transfer'] ?? ''}'.trim();

    return Refund(
      id: _int(json['id']),
      registrationId: _int(json['registration_id']),
      nominal: _int(json['nominal']),
      bank: '${json['bank'] ?? ''}',
      nomorRekening: '${json['nomor_rekening'] ?? ''}',
      atasNama: '${json['atas_nama'] ?? ''}',
      status: _status(json['status'] as String?),
      catatanAdmin: catatan.isEmpty ? null : catatan,
      referensi: referensi.isEmpty ? null : referensi,
      dibuat: DateTime.tryParse('${json['diajukan'] ?? ''}')?.toLocal(),
      diproses: DateTime.tryParse('${json['diproses'] ?? ''}')?.toLocal(),
      pesertaNama: '${peserta['nama'] ?? ''}',
      pesertaEmail: '${peserta['email'] ?? ''}',
      eventJudul: '${event['judul'] ?? ''}',
      kode: '${json['kode'] ?? ''}',
    );
  }
}
