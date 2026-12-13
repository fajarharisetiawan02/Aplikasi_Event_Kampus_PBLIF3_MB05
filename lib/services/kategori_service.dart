import '../models/kategori_model.dart';
import 'api_client.dart';

class KategoriService {
  // Semua pengguna: dipakai beranda, jelajah, dan form event.
  static Future<List<KategoriEvent>> getAll() async {
    final body = await ApiClient.get('/kategori');
    return _daftar(body);
  }

  // Admin: sama, ditambah jumlah event yang memakai tiap kategori.
  static Future<List<KategoriEvent>> getAdmin() async {
    final body = await ApiClient.get('/admin/kategori');
    return _daftar(body);
  }

  static Future<KategoriEvent> create(String nama, String ikon) async {
    final body = await ApiClient.post('/admin/kategori', body: {'nama': nama, 'ikon': ikon});
    return KategoriEvent.fromJson(Map<String, dynamic>.from(body['data']));
  }

  static Future<KategoriEvent> update(int id, String nama, String ikon) async {
    final body = await ApiClient.put('/admin/kategori/$id', body: {'nama': nama, 'ikon': ikon});
    return KategoriEvent.fromJson(Map<String, dynamic>.from(body['data']));
  }

  static Future<void> delete(int id) async {
    await ApiClient.delete('/admin/kategori/$id');
  }

  static List<KategoriEvent> _daftar(Map<String, dynamic> body) {
    return (body['data'] as List)
        .map((e) => KategoriEvent.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }
}
