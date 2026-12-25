import '../models/kembali_mahasiswa_model.dart';
import 'api_client.dart';

class KembaliMahasiswaService {
  // Penyelenggara: hal yang masih menggantung dan permintaan terakhirnya.
  static Future<RingkasanKembali> ringkasan() async {
    final body = await ApiClient.get('/kembali-mahasiswa');
    return RingkasanKembali.fromJson(Map<String, dynamic>.from(body['data']));
  }

  static Future<void> ajukan(String alasan) async {
    await ApiClient.post('/kembali-mahasiswa', body: {'alasan': alasan});
  }

  // Admin: memutuskan permintaan.
  static Future<void> setujui(int id) async {
    await ApiClient.put('/admin/kembali-mahasiswa/$id/setujui');
  }

  static Future<void> tolak(int id, String alasan) async {
    await ApiClient.put('/admin/kembali-mahasiswa/$id/tolak', body: {'alasan': alasan});
  }
}
