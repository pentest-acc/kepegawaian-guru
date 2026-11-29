import 'package:intl/intl.dart';

import '../models/info_kegiatan.dart';
import 'api_service.dart';
import 'pemilih_berkas.dart';

/// Hasil menyimpan info (admin): data terbaru + pesan server.
class HasilSimpanInfo {
  const HasilSimpanInfo({required this.info, required this.pesan});

  final InfoKegiatanAdmin info;
  final String pesan;
}

/// Komunikasi dengan API Info Kegiatan.
/// - Guru: [daftar], [detail], [tandaiPenting]  (`backend/api/info/`)
/// - Admin: [daftarAdmin], [simpan], [hapus]   (`backend/api/admin/info/`)
class InfoService {
  InfoService({ApiService? api}) : _api = api ?? ApiService();

  final ApiService _api;

  /// Daftar info kegiatan, yang terbaru dibuat tampil paling atas.
  ///
  /// - [cari]: kata kunci pencarian judul/isi
  /// - [hanyaPenting]: hanya info yang ditandai bintang
  /// - [batas]: jumlah maksimal info (Beranda memakai 5)
  Future<List<InfoKegiatan>> daftar({
    String cari = '',
    bool hanyaPenting = false,
    int? batas,
  }) async {
    final parameter = <String, String>{
      if (cari.trim().isNotEmpty) 'cari': cari.trim(),
      if (hanyaPenting) 'penting': '1',
      if (batas != null) 'batas': '$batas',
    };
    final query = parameter.isEmpty
        ? ''
        : '?${Uri(queryParameters: parameter).query}';

    final respon = await _api.get('info/daftar.php$query');
    final data = respon['data'] as Map<String, dynamic>;
    return (data['info'] as List)
        .map((e) => InfoKegiatan.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Data terbaru satu info (dipakai halaman detail).
  Future<InfoKegiatan> detail(int idInfo) async {
    final respon = await _api.get('info/detail.php?id=$idInfo');
    final data = respon['data'] as Map<String, dynamic>;
    return InfoKegiatan.fromJson(data['info'] as Map<String, dynamic>);
  }

  /// Tandai ([penting] = true) atau lepas tanda bintang sebuah info.
  Future<void> tandaiPenting(int idInfo, bool penting) async {
    await _api.post('info/tandai.php', {'id_info': idInfo, 'penting': penting});
  }

  // ------------------------------- Admin ------------------------------

  /// Kategori info yang tersedia (sama dengan backend).
  static const List<String> kategori = [
    'Pengumuman',
    'Rapat',
    'Acara',
    'Libur',
    'Lainnya',
  ];

  /// Jenis file lampiran yang diterima backend (maks. [maksLampiranMb] MB).
  static const List<String> ekstensiLampiran = [
    'pdf',
    'jpg',
    'jpeg',
    'png',
    'webp',
    'doc',
    'docx',
    'xls',
    'xlsx',
    'ppt',
    'pptx',
  ];
  static const int maksLampiranMb = 10;

  /// Semua info termasuk draf. [terbit]: true = hanya terbit,
  /// false = hanya draf, null = semua.
  Future<DaftarInfoAdmin> daftarAdmin({bool? terbit, String cari = ''}) async {
    final parameter = <String, String>{
      'status': switch (terbit) {
        true => 'terbit',
        false => 'draf',
        null => 'semua',
      },
      if (cari.trim().isNotEmpty) 'cari': cari.trim(),
    };
    final respon = await _api.get(
      'admin/info/daftar.php?${Uri(queryParameters: parameter).query}',
    );
    return DaftarInfoAdmin.fromJson(respon['data'] as Map<String, dynamic>);
  }

  /// Menambah ([idInfo] null) atau mengubah info.
  /// [jam] "HH:MM" atau null (sepanjang hari). [lampiranBaru] mengganti
  /// lampiran lama; [hapusLampiran] membuang lampiran lama.
  Future<HasilSimpanInfo> simpan({
    int? idInfo,
    required String judul,
    required String isi,
    required String kategori,
    required DateTime tanggal,
    String? jam,
    required bool terbit,
    required bool hapusOtomatis,
    BerkasTerpilih? lampiranBaru,
    bool hapusLampiran = false,
  }) async {
    final respon = await _api.kirimBerkas(
      'admin/info/simpan.php',
      isian: {
        if (idInfo != null) 'id_info': '$idInfo',
        'judul': judul.trim(),
        'isi': isi.trim(),
        'kategori': kategori,
        'tanggal_kegiatan': DateFormat('yyyy-MM-dd').format(tanggal),
        'jam_kegiatan': jam ?? '',
        'status': terbit ? 'terbit' : 'draf',
        'hapus_otomatis': hapusOtomatis ? '1' : '0',
        'hapus_lampiran': hapusLampiran ? '1' : '0',
      },
      namaField: 'lampiran',
      isiBerkas: lampiranBaru?.bytes,
      namaBerkas: lampiranBaru?.namaFile ?? '',
    );
    final data = respon['data'] as Map<String, dynamic>;
    return HasilSimpanInfo(
      info: InfoKegiatanAdmin.fromJson(data['info'] as Map<String, dynamic>),
      pesan: respon['pesan'] as String,
    );
  }

  /// Menghapus info beserta lampirannya. Mengembalikan pesan server.
  Future<String> hapus(int idInfo) async {
    final respon = await _api.post('admin/info/hapus.php', {'id_info': idInfo});
    return respon['pesan'] as String;
  }
}
