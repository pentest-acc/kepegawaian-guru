import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kepegawaian_guru/models/absensi.dart';
import 'package:kepegawaian_guru/screens/guru/kamera_absen_screen.dart';
import 'package:kepegawaian_guru/services/absen_service.dart';
import 'package:kepegawaian_guru/services/api_service.dart';
import 'package:kepegawaian_guru/services/auth_service.dart';
import 'package:kepegawaian_guru/services/cuti_service.dart';
import 'package:kepegawaian_guru/services/dashboard_service.dart';
import 'package:kepegawaian_guru/services/guru_service.dart';
import 'package:kepegawaian_guru/services/info_service.dart';
import 'package:kepegawaian_guru/services/jadwal_service.dart';
import 'package:kepegawaian_guru/services/laporan_service.dart';
import 'package:kepegawaian_guru/services/pemilih_berkas.dart';
import 'package:kepegawaian_guru/services/pemilih_foto.dart';
import 'package:kepegawaian_guru/services/penyimpan_berkas.dart';
import 'package:kepegawaian_guru/services/perangkat_absen.dart';
import 'package:kepegawaian_guru/services/profil_service.dart';
import 'package:kepegawaian_guru/services/session_service.dart';

/// Contoh data pengguna seperti yang dikirim backend.
const Map<String, dynamic> jsonGuruContoh = {
  'id_pengguna': 2,
  'nomor_induk': '12345678910',
  'nama_lengkap': 'Guru Contoh',
  'gelar': 'S.Pd.',
  'email': 'guru@contoh.test',
  'no_hp': '081200000002',
  'role': 'guru',
  'jabatan': 'Guru Kelas',
  'unit': 'SD',
  'jenis_kelamin': 'L',
  'tempat_lahir': null,
  'tanggal_lahir': null,
  'alamat': null,
  'foto': null,
  'notifikasi_aktif': true,
  'status': 'aktif',
};

/// Membuat response JSON dengan format backend.
http.Response responJson(
  int kode,
  bool sukses,
  String pesan, [
  Map<String, dynamic>? data,
]) {
  return http.Response(
    jsonEncode({
      'sukses': sukses,
      'pesan': pesan,
      'data': ?data, // 'data' hanya ditambahkan jika tidak null
    }),
    kode,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

/// AuthService yang memakai server palsu (tanpa Laragon).
AuthService buatAuthPalsu(
  Future<http.Response> Function(http.Request request) server, {
  SessionService? sesi,
}) {
  final sesiDipakai = sesi ?? SessionService();
  final api = ApiService(
    client: MockClient(server),
    sesi: sesiDipakai,
    baseUrl: 'http://server-tes/api',
  );
  return AuthService(api: api, sesi: sesiDipakai);
}

/// Contoh info kegiatan seperti yang dikirim backend.
Map<String, dynamic> jsonInfoContoh({
  int id = 1,
  String judul = 'Rapat Guru Bulanan',
  String dibuat = '2026-10-06 09:00:00',
  bool penting = false,
  bool berlampiran = false,
}) => {
  'id_info': id,
  'judul': judul,
  'isi': 'Isi info $judul',
  'kategori': 'Rapat',
  'tanggal_kegiatan': '2026-10-15',
  'dibuat_pada': dibuat,
  'lampiran': berlampiran
      ? {
          'nama': 'jadwal.pdf',
          'url': 'http://server-tes/uploads/lampiran/jadwal.pdf',
        }
      : null,
  'penting': penting,
};

/// InfoService yang memakai server palsu.
InfoService buatInfoPalsu(
  Future<http.Response> Function(http.Request request) server,
) {
  final api = ApiService(
    client: MockClient(server),
    sesi: SessionService(),
    baseUrl: 'http://server-tes/api',
  );
  return InfoService(api: api);
}

/// Contoh jadwal mengajar seperti yang dikirim backend.
Map<String, dynamic> jsonJadwalContoh({
  int id = 1,
  int idPengguna = 2,
  String hari = 'Senin',
  String mulai = '07:30',
  String selesai = '09:00',
  String kelas = '3B',
  String mapel = 'Bahasa Indonesia',
  String unit = 'SD',
}) => {
  'id_jadwal': id,
  'id_pengguna': idPengguna,
  'hari': hari,
  'jam_mulai': mulai,
  'jam_selesai': selesai,
  'unit': unit,
  'kelas': kelas,
  'mata_pelajaran': mapel,
};

/// JadwalService yang memakai server palsu.
JadwalService buatJadwalPalsu(
  Future<http.Response> Function(http.Request request) server,
) {
  final api = ApiService(
    client: MockClient(server),
    sesi: SessionService(),
    baseUrl: 'http://server-tes/api',
  );
  return JadwalService(api: api);
}

/// Foto PNG 1x1 piksel untuk foto absen palsu.
final Uint8List fotoPngKecil = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

/// Contoh absensi SATU MAPEL seperti yang dikirim backend.
Map<String, dynamic> jsonAbsensiContoh({
  int id = 7,
  int idJadwal = 1,
  String mapel = 'Bahasa Indonesia',
  String mulai = '07:30',
  String selesai = '09:00',
  String? jamAbsen = '07:25',
  String status = 'hadir',
  int menitTerlambat = 0,
  bool lewatJam = false,
  String? lokasi = 'Gedung SD',
  String? keterangan,
  bool diubahAdmin = false,
}) => {
  'id_absensi': id,
  'id_jadwal': idJadwal,
  'tanggal': '2026-11-23',
  'mata_pelajaran': mapel,
  'unit': 'SD',
  'kelas': '3B',
  'jam_mulai': mulai,
  'jam_selesai': selesai,
  'jam_absen': jamAbsen,
  'status': status,
  'menit_terlambat': menitTerlambat,
  'lewat_jam': lewatJam,
  'lokasi': jamAbsen == null ? null : lokasi,
  'jarak': jamAbsen == null ? null : 30,
  'ada_foto': jamAbsen != null,
  'keterangan': keterangan,
  'diubah_admin': diubahAdmin,
};

/// Contoh satu mapel (jadwal) hari itu beserta absensinya.
Map<String, dynamic> jsonMapelContoh({
  int idJadwal = 1,
  String mapel = 'Bahasa Indonesia',
  String kelas = '3B',
  String mulai = '07:30',
  String selesai = '09:00',
  int? idLokasi = 2,
  String? lokasi = 'Gedung SD',
  Map<String, dynamic>? absensi,
}) => {
  'id_jadwal': idJadwal,
  'mata_pelajaran': mapel,
  'unit': 'SD',
  'kelas': kelas,
  'jam_mulai': mulai,
  'jam_selesai': selesai,
  'id_lokasi': idLokasi,
  'lokasi': lokasi,
  'absensi': absensi,
};

/// 3 lokasi absen contoh (3 gedung Yayasan yang terpencar).
const List<Map<String, dynamic>> jsonLokasiContoh = [
  {
    'id_lokasi': 1,
    'nomor': 1,
    'nama': 'Gedung TK',
    'lat': -6.1702,
    'lng': 107.0251,
    'radius': 100,
    'aktif': true,
  },
  {
    'id_lokasi': 2,
    'nomor': 2,
    'nama': 'Gedung SD',
    'lat': -6.175,
    'lng': 107.03,
    'radius': 150,
    'aktif': true,
  },
  {
    'id_lokasi': 3,
    'nomor': 3,
    'nama': 'Gedung KB',
    'lat': -6.18,
    'lng': 107.02,
    'radius': 100,
    'aktif': true,
  },
];

/// Contoh data `absen/hari_ini.php` (Senin, 23 November 2026, guru SD)
/// dengan 2 mapel: 07.30-09.00 (Gedung SD) dan 09.30-10.40 (Gedung TK).
Map<String, dynamic> jsonHariIniContoh({
  String jam = '07:20:00',
  String? libur,
  List<Map<String, dynamic>>? mapel,
  bool adaLokasi = true,
}) => {
  'tanggal': '2026-11-23',
  'hari': 'Senin',
  'waktu_server': '2026-11-23 $jam',
  'libur': libur,
  'toleransi_menit': 15,
  'buka_absen_menit': 30,
  'lokasi_absen': adaLokasi ? jsonLokasiContoh : const [],
  'mapel':
      mapel ??
      [
        jsonMapelContoh(),
        jsonMapelContoh(
          idJadwal: 2,
          kelas: '3A',
          mulai: '09:30',
          selesai: '10:40',
          idLokasi: 1,
          lokasi: 'Gedung TK',
        ),
      ],
};

/// AbsenService yang memakai server palsu.
AbsenService buatAbsenPalsu(
  Future<http.Response> Function(http.Request request) server,
) {
  final api = ApiService(
    client: MockClient(server),
    sesi: SessionService(),
    baseUrl: 'http://server-tes/api',
  );
  return AbsenService(api: api);
}

/// Kamera palsu: langsung "memotret" foto kecil dan membaca lokasi dari
/// [LokasiPerangkat] yang diberikan (sama seperti kamera asli).
class KameraPalsu extends KameraAbsen {
  KameraPalsu({this.batal = false});

  final bool batal;

  /// Judul kamera terakhir yang dibuka, mis. "Foto Absen Pulang".
  String? judulTerakhir;

  @override
  Future<HasilKamera?> buka(
    BuildContext context, {
    required String judul,
    required List<LokasiAbsen> lokasiAbsen,
    required LokasiPerangkat lokasi,
  }) async {
    judulTerakhir = judul;
    if (batal) return null;
    final foto = FotoAbsen(bytes: fotoPngKecil, namaFile: 'absen.jpg');
    try {
      return HasilKamera(foto: foto, posisi: await lokasi.posisiSekarang());
    } on LokasiException catch (e) {
      return HasilKamera(foto: foto, masalahLokasi: e);
    }
  }
}

/// GPS palsu: mengembalikan posisi tertentu atau melempar [LokasiException].
class LokasiPalsu extends LokasiPerangkat {
  const LokasiPalsu({this.posisi, this.gagal});

  final PosisiAbsen? posisi;
  final String? gagal;

  @override
  Future<PosisiAbsen> posisiSekarang() async {
    if (gagal != null) throw LokasiException(gagal!);
    return posisi!;
  }
}

/// Contoh data `absen/riwayat.php` untuk satu bulan. [isi] menimpa data
/// tanggal tertentu, mis. `{3: {'mapel': [...]}}`. Hari Minggu otomatis libur.
Map<String, dynamic> jsonRiwayatContoh({
  int tahun = 2026,
  int bulan = 11,
  String hariIni = '2026-11-23',
  String jam = '10:00:00',
  String mulai = '2026-10-19',
  Map<int, Map<String, dynamic>> isi = const {},
}) {
  const namaHari = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];
  String duaDigit(int n) => n.toString().padLeft(2, '0');
  final jumlah = DateTime(tahun, bulan + 1, 0).day;
  return {
    'bulan': '$tahun-${duaDigit(bulan)}',
    'hari_ini': hariIni,
    'waktu_server': '$hariIni $jam',
    'mulai': mulai,
    'toleransi_menit': 15,
    'hari': [
      for (var d = 1; d <= jumlah; d++)
        {
          'tanggal': '$tahun-${duaDigit(bulan)}-${duaDigit(d)}',
          'hari': namaHari[DateTime(tahun, bulan, d).weekday - 1],
          'libur': DateTime(tahun, bulan, d).weekday == DateTime.sunday
              ? 'Hari Minggu'
              : null,
          'cuti': null,
          'mapel': const <Map<String, dynamic>>[],
          ...?isi[d],
        },
    ],
  };
}

/// 2 mapel contoh: 07.30-09.00 dan 09.30-10.40, dengan absensinya.
List<Map<String, dynamic>> duaMapelContoh({
  Map<String, dynamic>? absen1,
  Map<String, dynamic>? absen2,
}) => [
  jsonMapelContoh(absensi: absen1),
  jsonMapelContoh(
    idJadwal: 2,
    kelas: '3A',
    mulai: '09:30',
    selesai: '10:40',
    absensi: absen2,
  ),
];

/// Riwayat November 2026 (hari ini Senin 23 November, pukul 10.00):
/// - 2 Nov : tidak absen sama sekali (abu-abu)
/// - 3 Nov : 2 mapel hadir (hijau)
/// - 4 Nov : sakit, ditandai admin (merah)
/// - 5 Nov : hadir, 1 mapel terlambat (hijau + titik)
/// - 9 Nov : 1 dari 2 mapel diabsen (kuning)
/// - 10 Nov: libur Yayasan
/// - 12 Nov: cuti disetujui (merah)
/// - 23 Nov: mapel 1 hadir, mapel 2 sedang berlangsung
/// - 24 Nov: hari mendatang
Map<String, dynamic> jsonRiwayatNovember() {
  Map<String, dynamic> sakit(int id, int idJadwal) => jsonAbsensiContoh(
    id: id,
    idJadwal: idJadwal,
    jamAbsen: null,
    status: 'sakit',
    keterangan: 'Sakit, ada surat dokter',
    diubahAdmin: true,
  );
  return jsonRiwayatContoh(
    isi: {
      2: {'mapel': duaMapelContoh()},
      3: {
        'mapel': duaMapelContoh(
          absen1: jsonAbsensiContoh(id: 1),
          absen2: jsonAbsensiContoh(
            id: 2,
            idJadwal: 2,
            mulai: '09:30',
            selesai: '10:40',
            jamAbsen: '09:20',
          ),
        ),
      },
      4: {'mapel': duaMapelContoh(absen1: sakit(3, 1), absen2: sakit(4, 2))},
      5: {
        'mapel': duaMapelContoh(
          absen1: jsonAbsensiContoh(id: 5),
          absen2: jsonAbsensiContoh(
            id: 6,
            idJadwal: 2,
            mulai: '09:30',
            selesai: '10:40',
            jamAbsen: '09:52',
            status: 'terlambat',
            menitTerlambat: 22,
          ),
        ),
      },
      9: {
        'mapel': duaMapelContoh(
          absen2: jsonAbsensiContoh(
            id: 7,
            idJadwal: 2,
            mulai: '09:30',
            selesai: '10:40',
            jamAbsen: '09:25',
          ),
        ),
      },
      10: {'libur': 'Libur Yayasan'},
      12: {'cuti': 'cuti', 'mapel': duaMapelContoh()},
      23: {'mapel': duaMapelContoh(absen1: jsonAbsensiContoh(id: 8))},
      24: {'mapel': duaMapelContoh()},
    },
  );
}

// =============================== Cuti / Izin ===============================

/// Contoh kuota cuti seperti yang dikirim backend.
Map<String, dynamic> jsonKuotaContoh({
  int kuota = 12,
  int terpakai = 3,
  int diajukan = 2,
}) => {
  'tahun': 2026,
  'kuota': kuota,
  'terpakai': terpakai,
  'diajukan': diajukan,
  'sisa': kuota - terpakai - diajukan,
};

/// Contoh satu pengajuan cuti / izin / sakit.
Map<String, dynamic> jsonCutiContoh({
  int id = 1,
  String jenis = 'cuti',
  String mulai = '2026-12-07',
  String selesai = '2026-12-08',
  int jumlahHari = 2,
  String alasan = 'Menghadiri pernikahan saudara di Bandung',
  String status = 'menunggu',
  bool adaLampiran = false,
  String? catatan,
  bool denganGuru = false,
  int? jumlahMapel,
}) => {
  'id_cuti': id,
  'id_pengguna': 2,
  'jenis': jenis,
  'tanggal_mulai': mulai,
  'tanggal_selesai': selesai,
  'jumlah_hari': jumlahHari,
  'alasan': alasan,
  'ada_lampiran': adaLampiran,
  'status': status,
  'catatan_admin': catatan,
  'diproses_oleh': status == 'menunggu' ? null : 'Admin Yayasan',
  'diproses_pada': status == 'menunggu' ? null : '2026-11-25 10:15:00',
  'dibuat_pada': '2026-11-24 08:30:00',
  if (denganGuru)
    'guru': {
      'id_pengguna': 2,
      'nomor_induk': '12345678910',
      'nama_tampil': 'Guru Contoh, S.Pd.',
      'unit': 'SD',
    },
  'jumlah_mapel': ?jumlahMapel,
};

/// Contoh mapel yang ditinggalkan selama cuti (2 hari kerja).
List<Map<String, dynamic>> jsonHariCutiContoh() => [
  {
    'tanggal': '2026-12-07',
    'hari': 'Senin',
    'mapel': [
      jsonJadwalContoh(),
      jsonJadwalContoh(id: 2, mulai: '09:30', selesai: '10:40', kelas: '3A'),
    ],
  },
  {
    'tanggal': '2026-12-08',
    'hari': 'Selasa',
    'mapel': [jsonJadwalContoh(id: 4, hari: 'Selasa', mapel: 'Matematika')],
  },
];

CutiService buatCutiPalsu(
  Future<http.Response> Function(http.Request request) server,
) {
  final api = ApiService(
    client: MockClient(server),
    sesi: SessionService(),
    baseUrl: 'http://server-tes/api',
  );
  return CutiService(api: api);
}

/// Pemilih foto palsu: langsung mengembalikan foto kecil.
class PemilihFotoPalsu extends PemilihFoto {
  PemilihFotoPalsu();

  final List<bool> dariKamera = [];

  /// Nama file yang dikembalikan.
  String namaFile = 'surat_dokter.png';

  @override
  Future<FotoTerpilih?> ambil({
    required bool dariKamera,
    double maksSisi = 1800,
    bool kameraDepan = false,
  }) async {
    this.dariKamera.add(dariKamera);
    return FotoTerpilih(bytes: fotoPngKecil, namaFile: namaFile);
  }
}

// ============================ Profil & Pengaturan ===========================

ProfilService buatProfilPalsu(
  Future<http.Response> Function(http.Request request) server,
) {
  final sesi = SessionService();
  final api = ApiService(
    client: MockClient(server),
    sesi: sesi,
    baseUrl: 'http://server-tes/api',
  );
  return ProfilService(api: api, sesi: sesi);
}

/// Contoh data akun admin seperti yang dikirim backend.
final Map<String, dynamic> jsonAdminContoh = {
  ...jsonGuruContoh,
  'id_pengguna': 1,
  'nomor_induk': 'ADM001',
  'nama_lengkap': 'Admin Yayasan',
  'gelar': null,
  'email': 'admin@contoh.test',
  'role': 'admin',
  'jabatan': 'Staf Tata Usaha',
  'unit': null,
};

// ================================ Admin (Sesi 8) ============================

ApiService _apiPalsu(
  Future<http.Response> Function(http.Request request) server,
) => ApiService(
  client: MockClient(server),
  sesi: SessionService(),
  baseUrl: 'http://server-tes/api',
);

DashboardService buatDashboardPalsu(
  Future<http.Response> Function(http.Request request) server,
) => DashboardService(api: _apiPalsu(server));

GuruService buatGuruPalsu(
  Future<http.Response> Function(http.Request request) server,
) => GuruService(api: _apiPalsu(server));

/// Contoh data `admin/dashboard.php` (Senin 23 November 2026 pukul 10.00).
Map<String, dynamic> jsonDashboardContoh({
  int cutiMenunggu = 0,
  String? libur,
  bool kosong = false,
}) => {
  'tanggal': '2026-11-23',
  'hari': 'Senin',
  'waktu_server': '2026-11-23 10:00:00',
  'libur': libur,
  'kehadiran': {
    'mapel': kosong ? 0 : 12,
    'diabsen': kosong ? 0 : 6,
    'terlambat': kosong ? 0 : 1,
    'izin': kosong ? 0 : 2,
    'alpa': 0,
    'belum_absen': kosong ? 0 : 1,
    'berlangsung': kosong ? 0 : 1,
    'belum_mulai': kosong ? 0 : 2,
    'guru_mengajar': kosong ? 0 : 4,
  },
  'perlu_perhatian': kosong
      ? []
      : [
          {
            'id_pengguna': 2,
            'nama_tampil': 'Guru Contoh, S.Pd.',
            'mata_pelajaran': 'Matematika',
            'unit': 'SD',
            'kelas': '4A',
            'jam_mulai': '08:00',
            'jam_selesai': '09:20',
          },
        ],
  'guru_cuti': kosong
      ? []
      : [
          {
            'id_pengguna': 3,
            'nama_tampil': 'Siti Rahmawati, S.Pd.',
            'jenis': 'sakit',
          },
        ],
  'jumlah': {'guru_aktif': 5, 'cuti_menunggu': cutiMenunggu, 'info_terbit': 4},
};

/// Contoh info kegiatan versi admin (menu Kelola Info).
Map<String, dynamic> jsonInfoAdminContoh({
  int id = 1,
  String judul = 'Rapat Evaluasi Pembelajaran',
  String tanggal = '2026-12-01',
  String? jam = '08:00',
  String status = 'terbit',
  bool hapusOtomatis = true,
  bool berlampiran = false,
  int jumlahPenting = 0,
}) {
  String? waktuHapus;
  if (hapusOtomatis) {
    final t = DateTime.parse(tanggal).add(const Duration(days: 2));
    final hari =
        '${t.year}-${'${t.month}'.padLeft(2, '0')}-'
        '${'${t.day}'.padLeft(2, '0')}';
    waktuHapus = '$hari ${jam ?? '23:59'}:00';
  }
  return {
    'id_info': id,
    'judul': judul,
    'isi': 'Seluruh guru wajib hadir di ruang guru.',
    'kategori': 'Rapat',
    'tanggal_kegiatan': tanggal,
    'jam_kegiatan': jam,
    'dibuat_pada': '2026-11-20 09:00:00',
    'lampiran': berlampiran
        ? {
            'nama': 'undangan-rapat.pdf',
            'url':
                'http://server-tes/uploads/lampiran/a1b2c3d4-undangan-rapat.pdf',
          }
        : null,
    'status': status,
    'hapus_otomatis': hapusOtomatis,
    'waktu_hapus': waktuHapus,
    'dibuat_oleh': 'Admin Yayasan',
    'diubah_pada': null,
    'jumlah_penting': jumlahPenting,
  };
}

/// Contoh data guru untuk menu Data Guru.
Map<String, dynamic> jsonGuruAdminContoh({
  int id = 2,
  String nama = 'Guru Contoh',
  String? gelar = 'S.Pd.',
  String niy = '12345678910',
  String email = 'guru@contoh.test',
  String unit = 'SD',
  String status = 'aktif',
  int jumlahJadwal = 10,
}) => {
  ...jsonGuruContoh,
  'id_pengguna': id,
  'nomor_induk': niy,
  'nama_lengkap': nama,
  'gelar': gelar,
  'email': email,
  'unit': unit,
  'status': status,
  'nama_tampil': gelar == null ? nama : '$nama, $gelar',
  'jumlah_jadwal': jumlahJadwal,
  'dibuat_pada': '2026-10-01 08:00:00',
};

/// Pemilih file palsu: langsung mengembalikan file yang ditentukan.
class PemilihBerkasPalsu extends PemilihBerkas {
  PemilihBerkasPalsu({
    this.namaFile = 'undangan-rapat.pdf',
    this.ukuran = 2048,
  });

  final String namaFile;
  final int ukuran;
  final List<List<String>> diminta = [];

  @override
  Future<BerkasTerpilih?> ambil({required List<String> ekstensi}) async {
    diminta.add(ekstensi);
    return BerkasTerpilih(bytes: Uint8List(ukuran), namaFile: namaFile);
  }
}

// =============================== Laporan (Sesi 9) ==========================

LaporanService buatLaporanPalsu(
  Future<http.Response> Function(http.Request request) server,
) => LaporanService(api: _apiPalsu(server));

Map<String, dynamic> _rekapGuru(
  int id,
  String nama,
  String niy,
  String unit, {
  int hadir = 20,
  int terlambat = 2,
  int izin = 1,
  int sakit = 0,
  int tidak = 2,
}) {
  final wajib = hadir + terlambat + tidak;
  return {
    'id_pengguna': id,
    'nomor_induk': niy,
    'nama_tampil': nama,
    'unit': unit,
    'jabatan': 'Guru Kelas',
    'status_akun': 'aktif',
    'hari_mengajar': 18,
    'mapel_wajib': wajib,
    'hadir': hadir,
    'terlambat': terlambat,
    'izin': izin,
    'sakit': sakit,
    'cuti': 0,
    'tidak_absen': tidak,
    'alpa': 0,
    'menit_terlambat': terlambat * 12,
    'menit_mengajar': (hadir + terlambat) * 80,
    'persen_hadir': ((hadir + terlambat) * 1000 / wajib).round() / 10,
  };
}

/// Contoh data `admin/laporan/kehadiran.php` (November 2026).
Map<String, dynamic> jsonLaporanKehadiranContoh({String? unit}) => {
  'periode': {'dari': '2026-11-01', 'sampai': '2026-11-30'},
  'unit': unit,
  'yayasan': {
    'nama': 'Yayasan Tiara Harapan Jaya',
    'alamat':
        'PUP Sektor V Blok O2 No. 1-5, Kel. Bahagia, Kec. Babelan, '
        'Kab. Bekasi',
  },
  'dibuat_pada': '2026-11-26 11:05:00',
  'dibuat_oleh': 'Admin Yayasan',
  'toleransi_menit': 15,
  'guru': [
    _rekapGuru(2, 'Guru Contoh, S.Pd.', '12345678910', 'SD'),
    _rekapGuru(
      3,
      'Siti Rahmawati, S.Pd.',
      '12345678911',
      'TK',
      hadir: 9,
      tidak: 5,
      sakit: 2,
    ),
  ],
  'total': {
    ..._rekapGuru(
      0,
      '',
      '',
      '',
      hadir: 29,
      terlambat: 4,
      izin: 1,
      sakit: 2,
      tidak: 7,
    ),
    'id_pengguna': null,
    'jumlah_guru': 2,
  },
  'detail': [
    {
      'tanggal': '2026-11-02',
      'hari': 'Senin',
      'id_pengguna': 2,
      'nomor_induk': '12345678910',
      'nama_tampil': 'Guru Contoh, S.Pd.',
      'unit': 'SD',
      'kelas': '3B',
      'mata_pelajaran': 'Bahasa Indonesia',
      'jam_mulai': '07:30',
      'jam_selesai': '09:00',
      'status': 'terlambat',
      'jam_absen': '07:52',
      'menit_terlambat': 22,
      'lokasi': 'Gedung SD',
      'jarak': 12,
      'keterangan': null,
    },
    {
      'tanggal': '2026-11-03',
      'hari': 'Selasa',
      'id_pengguna': 3,
      'nomor_induk': '12345678911',
      'nama_tampil': 'Siti Rahmawati, S.Pd.',
      'unit': 'TK',
      'kelas': 'TK A',
      'mata_pelajaran': 'Pembelajaran Tematik',
      'jam_mulai': '07:30',
      'jam_selesai': '10:00',
      'status': 'tidak_absen',
      'jam_absen': null,
      'menit_terlambat': 0,
      'lokasi': null,
      'jarak': null,
      'keterangan': null,
    },
  ],
};

/// Contoh data `admin/laporan/cuti.php` (November 2026).
Map<String, dynamic> jsonLaporanCutiContoh() => {
  'periode': {'dari': '2026-11-01', 'sampai': '2026-11-30'},
  'unit': null,
  'yayasan': {'nama': 'Yayasan Tiara Harapan Jaya', 'alamat': null},
  'dibuat_pada': '2026-11-26 11:05:00',
  'dibuat_oleh': 'Admin Yayasan',
  'tahun_kuota': 2026,
  'pengajuan': [
    {
      ...jsonCutiContoh(
        id: 5,
        jenis: 'izin',
        mulai: '2026-11-20',
        selesai: '2026-11-20',
        jumlahHari: 1,
        alasan: 'Mengantar orang tua kontrol ke rumah sakit.',
        status: 'disetujui',
        catatan: 'Semoga lancar.',
        denganGuru: true,
      ),
      'hari_dalam_periode': 1,
    },
    {...jsonCutiContoh(id: 6, denganGuru: true), 'hari_dalam_periode': 0},
  ],
  'guru': [
    {
      'id_pengguna': 2,
      'nomor_induk': '12345678910',
      'nama_tampil': 'Guru Contoh, S.Pd.',
      'unit': 'SD',
      'status_akun': 'aktif',
      'hari_cuti': 0,
      'hari_izin': 1,
      'hari_sakit': 0,
      'jumlah_pengajuan': 2,
      'kuota': jsonKuotaContoh(),
      'ditandai_admin': {'izin': 0, 'sakit': 1, 'cuti': 0, 'hari': 1},
    },
  ],
  'jumlah': {'semua': 2, 'menunggu': 1, 'disetujui': 1, 'ditolak': 0},
  'ditandai_admin': [
    for (final (mapel, jam) in [
      ('Matematika', '07:30'),
      ('Matematika', '09:30'),
    ])
      {
        'tanggal': '2026-11-24',
        'id_pengguna': 2,
        'nomor_induk': '12345678910',
        'nama_tampil': 'Guru Contoh, S.Pd.',
        'unit': 'SD',
        'kelas': '3A',
        'mata_pelajaran': mapel,
        'jam_mulai': jam,
        'jam_selesai': jam == '07:30' ? '09:00' : '10:40',
        'status': 'sakit',
        'keterangan': 'Sakit, kabar dari wali kelas',
        'ditandai_oleh': 'Admin Yayasan',
      },
  ],
};

/// Penyimpan file palsu: mencatat file yang "diunduh".
class PenyimpanBerkasPalsu extends PenyimpanBerkas {
  final List<(Uint8List, String, String)> tersimpan = [];

  @override
  Future<String> simpan(Uint8List bytes, String namaFile, String mime) async {
    tersimpan.add((bytes, namaFile, mime));
    return '$namaFile diunduh.';
  }
}
