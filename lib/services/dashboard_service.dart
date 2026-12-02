import '../models/dashboard_penyelenggara_model.dart';
import 'api_client.dart';

class DashboardService {
  // Ringkasan event, tiket, dan pendapatan milik penyelenggara yang sedang login.
  static Future<DashboardPenyelenggara> penyelenggara() async {
    final body = await ApiClient.get('/dashboard/penyelenggara');
    return DashboardPenyelenggara.fromJson(Map<String, dynamic>.from(body['data']));
  }
}
