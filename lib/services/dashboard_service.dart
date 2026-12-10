import '../models/dashboard_admin_model.dart';
import '../models/dashboard_penyelenggara_model.dart';
import 'api_client.dart';

class DashboardService {
  // Ringkasan event, tiket, dan pendapatan milik penyelenggara yang sedang login.
  static Future<DashboardPenyelenggara> penyelenggara() async {
    final body = await ApiClient.get('/dashboard/penyelenggara');
    return DashboardPenyelenggara.fromJson(Map<String, dynamic>.from(body['data']));
  }

  // Ringkasan seluruh platform untuk admin: penjualan, pendapatan, dan tren 12 bulan.
  static Future<DashboardAdmin> admin() async {
    final body = await ApiClient.get('/admin/dashboard');
    return DashboardAdmin.fromJson(Map<String, dynamic>.from(body['data']));
  }
}
