import '../models/dashboard_admin.dart';
import 'api_service.dart';

/// Ringkasan Dashboard admin (`backend/api/admin/dashboard.php`).
class DashboardService {
  DashboardService({ApiService? api}) : _api = api ?? ApiService();

  final ApiService _api;

  Future<RingkasanDashboard> ringkasan() async {
    final respon = await _api.get('admin/dashboard.php');
    return RingkasanDashboard.fromJson(respon['data'] as Map<String, dynamic>);
  }
}
