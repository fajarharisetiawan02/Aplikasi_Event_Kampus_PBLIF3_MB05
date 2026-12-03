import '../models/peserta_model.dart';
import 'api_client.dart';

class PesertaService {
  // Event milik penyelenggara yang sedang login.
  static Future<List<EventPeserta>> eventSaya() async {
    final body = await ApiClient.get('/my-events');
    final list = body['data'] as List;
    return list.map((e) => EventPeserta.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  static Future<List<PesertaModel>> daftar(int eventId) async {
    final body = await ApiClient.get('/events/$eventId/participants');
    final list = body['data'] as List;
    return list
        .map((e) => PesertaModel.fromJson(Map<String, dynamic>.from(e), eventId: eventId))
        .toList();
  }

  // status: lunas, hadir, atau dibatalkan. Aturan urutannya dijaga di server.
  static Future<PesertaModel> ubahStatus(PesertaModel p, String status) async {
    final body = await ApiClient.put('/tickets/${p.id}/status', body: {'status': status});
    return PesertaModel.fromJson(Map<String, dynamic>.from(body['data']), eventId: p.eventId);
  }
}
