import '../models/refund_model.dart';
import 'api_client.dart';

class RefundService {
  // Peserta: ajukan refund untuk satu tiket QRIS dari event yang dibatalkan.
  static Future<Refund> ajukan({
    required int registrationId,
    required String bank,
    required String nomorRekening,
    required String atasNama,
  }) async {
    final body = await ApiClient.post('/tickets/$registrationId/refund', body: {
      'bank': bank,
      'nomor_rekening': nomorRekening,
      'atas_nama': atasNama,
    });
    return Refund.fromJson(Map<String, dynamic>.from(body['data']));
  }

  // Admin: semua pengajuan, opsional disaring per status (menunggu, selesai, ditolak).
  static Future<List<Refund>> daftarAdmin({String? status}) async {
    final body = await ApiClient.get('/admin/refund', query: {
      if (status != null && status.isNotEmpty) 'status': status,
    });
    return (body['data'] as List).map((e) => Refund.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  static Future<void> selesai(int id, String referensi) async {
    await ApiClient.put('/admin/refund/$id/selesai', body: {'referensi_transfer': referensi});
  }

  static Future<void> tolak(int id, String alasan) async {
    await ApiClient.put('/admin/refund/$id/tolak', body: {'alasan': alasan});
  }
}
