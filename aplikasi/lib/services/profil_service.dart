import 'dart:typed_data';

import '../models/pengguna.dart';
import '../models/perangkat_login.dart';
import 'api_service.dart';
import 'pemilih_foto.dart';
import 'session_service.dart';

/// Profil & pengaturan akun (guru maupun admin).
///
/// Setiap perubahan data pengguna langsung disimpan juga di perangkat, agar
/// halaman lain (Beranda, splash) memakai data terbaru.
class ProfilService {
  ProfilService({ApiService? api, SessionService? sesi})
    : this._(sesi ?? SessionService(), api);

  ProfilService._(SessionService sesi, ApiService? api)
    : _sesi = sesi,
      _api = api ?? ApiService(sesi: sesi);

  final SessionService _sesi;
  final ApiService _api;

  /// Foto profil yang sudah diunduh, kuncinya "id:path-foto" (path berubah
  /// setiap kali foto diganti, jadi foto lama otomatis tidak dipakai).
  static final Map<String, Uint8List> _cacheFoto = {};

  Future<Pengguna> _simpan(Map<String, dynamic> respon) async {
    final data = respon['data'] as Map<String, dynamic>;
    final pengguna = Pengguna.fromJson(
      data['pengguna'] as Map<String, dynamic>,
    );
    await _sesi.perbaruiPengguna(pengguna);
    return pengguna;
  }

  Future<Pengguna> ubahProfil({
    required String namaLengkap,
    required String gelar,
    required String email,
    required String noHp,
    required String jenisKelamin,
    String tempatLahir = '',
    String tanggalLahir = '',
    String alamat = '',
  }) async {
    final respon = await _api.post('profil/ubah.php', {
      'nama_lengkap': namaLengkap.trim(),
      'gelar': gelar,
      'email': email.trim(),
      'no_hp': noHp.trim(),
      'jenis_kelamin': jenisKelamin,
      'tempat_lahir': tempatLahir.trim(),
      'tanggal_lahir': tanggalLahir,
      'alamat': alamat.trim(),
    });
    return _simpan(respon);
  }

  Future<Pengguna> unggahFoto(FotoTerpilih foto) async {
    final respon = await _api.kirimBerkas(
      'profil/unggah_foto.php',
      isian: const {},
      namaField: 'foto',
      isiBerkas: foto.bytes,
      namaBerkas: foto.namaFile,
    );
    final pengguna = await _simpan(respon);
    // Langsung pakai foto yang baru dipilih (tidak perlu diunduh ulang)
    if (pengguna.foto != null) {
      _cacheFoto['${pengguna.idPengguna}:${pengguna.foto}'] = foto.bytes;
    }
    return pengguna;
  }

  Future<Pengguna> hapusFoto() async =>
      _simpan(await _api.post('profil/hapus_foto.php'));

  /// Foto profil seorang pengguna, atau null jika belum punya foto.
  Future<Uint8List?> ambilFoto(Pengguna pengguna) async {
    final path = pengguna.foto;
    if (path == null) return null;
    final kunci = '${pengguna.idPengguna}:$path';
    final simpanan = _cacheFoto[kunci];
    if (simpanan != null) return simpanan;
    final bytes = await _api.ambilBerkas(
      'profil/foto.php?id_pengguna=${pengguna.idPengguna}',
    );
    _cacheFoto[kunci] = bytes;
    return bytes;
  }

  /// Foto yang sudah ada di memori (tanpa mengunduh), untuk tampilan awal.
  static Uint8List? fotoTersimpan(Pengguna pengguna) => pengguna.foto == null
      ? null
      : _cacheFoto['${pengguna.idPengguna}:${pengguna.foto}'];

  Future<Pengguna> simpanPengingat(bool aktif) async => _simpan(
    await _api.post('profil/pengingat.php', {'notifikasi_aktif': aktif}),
  );

  /// Mengembalikan pesan server.
  Future<String> ubahSandi({
    required String sandiLama,
    required String sandiBaru,
    required String konfirmasi,
    bool keluarPerangkatLain = true,
  }) async {
    final respon = await _api.post('auth/ubah_sandi.php', {
      'sandi_lama': sandiLama,
      'sandi_baru': sandiBaru,
      'konfirmasi_sandi': konfirmasi,
      'keluar_perangkat_lain': keluarPerangkatLain,
    });
    return respon['pesan'] as String;
  }

  Future<List<PerangkatLogin>> perangkat() async {
    final respon = await _api.get('auth/perangkat.php');
    final data = respon['data'] as Map<String, dynamic>;
    return [
      for (final p in data['perangkat'] as List)
        PerangkatLogin.fromJson(p as Map<String, dynamic>),
    ];
  }

  Future<String> keluarPerangkat(int idToken) async {
    final respon = await _api.post('auth/keluar_perangkat.php', {
      'id_token': idToken,
    });
    return respon['pesan'] as String;
  }

  Future<String> keluarSemuaPerangkatLain() async {
    final respon = await _api.post('auth/keluar_perangkat.php', {
      'semua_lain': true,
    });
    return respon['pesan'] as String;
  }
}
