import '../models/data_guru.dart';
import 'api_service.dart';

/// API menu Data Guru (khusus admin, `backend/api/admin/guru/`).
class GuruService {
  GuruService({ApiService? api}) : _api = api ?? ApiService();

  final ApiService _api;

  static const List<String> unit = ['KB', 'TK', 'SD'];

  /// [aktif]: true = hanya aktif, false = hanya nonaktif, null = semua.
  /// [unit]: KB / TK / SD, null = semua unit.
  Future<DaftarGuruAdmin> daftar({
    bool? aktif,
    String? unit,
    String cari = '',
  }) async {
    final parameter = <String, String>{
      'status': switch (aktif) {
        true => 'aktif',
        false => 'nonaktif',
        null => 'semua',
      },
      'unit': ?unit,
      if (cari.trim().isNotEmpty) 'cari': cari.trim(),
    };
    final respon = await _api.get(
      'admin/guru/daftar.php?${Uri(queryParameters: parameter).query}',
    );
    return DaftarGuruAdmin.fromJson(respon['data'] as Map<String, dynamic>);
  }

  /// Menambah ([idPengguna] null) atau mengubah data guru.
  /// [kataSandi] hanya dipakai saat menambah; kosong = dibuat otomatis.
  Future<HasilGuru> simpan({
    int? idPengguna,
    required String nomorInduk,
    required String namaLengkap,
    required String gelar,
    required String email,
    required String noHp,
    required String jenisKelamin,
    required String unit,
    required String jabatan,
    String kataSandi = '',
  }) async {
    final respon = await _api.post('admin/guru/simpan.php', {
      'id_pengguna': ?idPengguna,
      'nomor_induk': nomorInduk.trim(),
      'nama_lengkap': namaLengkap.trim(),
      'gelar': gelar,
      'email': email.trim(),
      'no_hp': noHp.replaceAll(RegExp(r'[\s-]'), ''),
      'jenis_kelamin': jenisKelamin,
      'unit': unit,
      'jabatan': jabatan.trim(),
      if (idPengguna == null) 'kata_sandi': kataSandi,
    });
    return _hasil(respon);
  }

  /// Mengaktifkan / menonaktifkan akun guru. Guru yang dinonaktifkan
  /// langsung keluar dari semua perangkat dan tidak bisa login.
  Future<HasilGuru> ubahStatus(int idPengguna, {required bool aktif}) async {
    final respon = await _api.post('admin/guru/status.php', {
      'id_pengguna': idPengguna,
      'status': aktif ? 'aktif' : 'nonaktif',
    });
    return _hasil(respon);
  }

  /// Membuat kata sandi baru untuk guru yang lupa sandi.
  /// Mengembalikan (sandi baru, pesan server).
  Future<(String, String)> resetSandi(int idPengguna) async {
    final respon = await _api.post('admin/guru/reset_sandi.php', {
      'id_pengguna': idPengguna,
    });
    final data = respon['data'] as Map<String, dynamic>;
    return (data['sandi_baru'].toString(), respon['pesan'] as String);
  }

  HasilGuru _hasil(Map<String, dynamic> respon) {
    final data = respon['data'] as Map<String, dynamic>;
    return HasilGuru(
      guru: GuruAdmin.fromJson(data['guru'] as Map<String, dynamic>),
      pesan: respon['pesan'] as String,
      sandiAwal: data['sandi_awal']?.toString(),
    );
  }
}
