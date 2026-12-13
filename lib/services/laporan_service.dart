import '../models/laporan_admin_model.dart';
import 'api_client.dart';

class LaporanService {
  static String _tanggal(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  // Rekap per event untuk admin. Penyaringan tanggal memakai tanggal acara.
  static Future<LaporanAdmin> admin({DateTime? dari, DateTime? sampai, String? kategori}) async {
    final query = <String, String>{
      if (dari != null) 'dari': _tanggal(dari),
      if (sampai != null) 'sampai': _tanggal(sampai),
      if (kategori != null && kategori.isNotEmpty) 'kategori': kategori,
    };
    final body = await ApiClient.get('/admin/laporan', query: query);
    return LaporanAdmin.fromJson(Map<String, dynamic>.from(body['data']));
  }
}
