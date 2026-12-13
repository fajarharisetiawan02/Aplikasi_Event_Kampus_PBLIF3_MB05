import '../models/notifikasi_model.dart';
import 'api_client.dart';

class NotifikasiService {
  // Daftar terbaru. sebelumId dipakai untuk memuat halaman berikutnya.
  static Future<HalamanNotifikasi> daftar({bool hanyaBelumDibaca = false, int? sebelumId}) async {
    final query = <String, String>{
      if (hanyaBelumDibaca) 'belum_dibaca': '1',
      if (sebelumId != null) 'sebelum_id': '$sebelumId',
    };
    final body = await ApiClient.get('/notifikasi', query: query);

    return HalamanNotifikasi(
      item: (body['data'] as List).map((e) => Notifikasi.fromJson(Map<String, dynamic>.from(e))).toList(),
      belumDibaca: (body['belum_dibaca'] as num?)?.toInt() ?? 0,
      adaLagi: body['ada_lagi'] == true,
    );
  }

  // Hanya angka untuk badge lonceng.
  static Future<int> jumlah() async {
    final body = await ApiClient.get('/notifikasi/jumlah');
    return (body['belum_dibaca'] as num?)?.toInt() ?? 0;
  }

  static Future<void> baca(int id) async {
    await ApiClient.put('/notifikasi/$id/baca');
  }

  static Future<void> bacaSemua() async {
    await ApiClient.put('/notifikasi/baca-semua');
  }

  static Future<void> hapus(int id) async {
    await ApiClient.delete('/notifikasi/$id');
  }

  static Future<void> hapusYangDibaca() async {
    await ApiClient.delete('/notifikasi/dibaca');
  }
}
