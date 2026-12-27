import '../models/penarikan_model.dart';
import 'api_client.dart';

class PenarikanService {
  // Penyelenggara: saldo dan riwayat penarikannya.
  static Future<RingkasanSaldo> saldoSaya() async {
    final body = await ApiClient.get('/penarikan');
    return RingkasanSaldo.fromJson(Map<String, dynamic>.from(body['data']));
  }

  static Future<Penarikan> ajukan({
    required int nominal,
    required String bank,
    required String nomorRekening,
    required String atasNama,
  }) async {
    final body = await ApiClient.post('/penarikan', body: {
      'nominal': nominal,
      'bank': bank,
      'nomor_rekening': nomorRekening,
      'atas_nama': atasNama,
    });
    return Penarikan.fromJson(Map<String, dynamic>.from(body['data']));
  }

  static Future<void> batalkan(int id) async {
    await ApiClient.put('/penarikan/$id/batal');
  }

  // Admin: semua pengajuan, opsional disaring per status (menunggu, disetujui, dan seterusnya).
  static Future<DaftarPenarikanAdmin> daftarAdmin({String? status}) async {
    final body = await ApiClient.get('/admin/penarikan', query: {
      if (status != null && status.isNotEmpty) 'status': status,
    });
    return DaftarPenarikanAdmin.fromJson(Map<String, dynamic>.from(body['data']));
  }

  static Future<void> setujui(int id) async {
    await ApiClient.put('/admin/penarikan/$id/setujui');
  }

  static Future<void> tolak(int id, String catatan) async {
    await ApiClient.put('/admin/penarikan/$id/tolak', body: {'catatan': catatan});
  }

  static Future<void> cairkan(int id, String referensi) async {
    await ApiClient.put('/admin/penarikan/$id/cairkan', body: {'referensi': referensi});
  }
}
