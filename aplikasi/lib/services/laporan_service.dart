import '../models/laporan.dart';
import 'api_service.dart';

/// API Laporan (khusus admin, `backend/api/admin/laporan/`).
class LaporanService {
  LaporanService({ApiService? api}) : _api = api ?? ApiService();

  final ApiService _api;

  String _query(PeriodeLaporan periode, String? unit) => Uri(
    queryParameters: {
      'dari': periode.dariApi,
      'sampai': periode.sampaiApi,
      'unit': ?unit,
    },
  ).query;

  /// Rekap kehadiran semua guru (atau satu [unit]) dalam [periode].
  Future<LaporanKehadiran> kehadiran(
    PeriodeLaporan periode, {
    String? unit,
  }) async {
    final respon = await _api.get(
      'admin/laporan/kehadiran.php?${_query(periode, unit)}',
    );
    return LaporanKehadiran.fromJson(
      respon['data'] as Map<String, dynamic>,
      periode,
    );
  }

  /// Pengajuan cuti/izin/sakit dalam [periode] + ringkasan per guru.
  Future<LaporanCuti> cuti(PeriodeLaporan periode, {String? unit}) async {
    final respon = await _api.get(
      'admin/laporan/cuti.php?${_query(periode, unit)}',
    );
    return LaporanCuti.fromJson(
      respon['data'] as Map<String, dynamic>,
      periode,
    );
  }
}
