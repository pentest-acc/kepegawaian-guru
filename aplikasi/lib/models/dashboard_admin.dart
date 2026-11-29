/// Jumlah mapel hari ini per keadaan (Dashboard admin).
class KehadiranHariIni {
  const KehadiranHariIni({
    this.mapel = 0,
    this.diabsen = 0,
    this.terlambat = 0,
    this.izin = 0,
    this.alpa = 0,
    this.belumAbsen = 0,
    this.berlangsung = 0,
    this.belumMulai = 0,
    this.guruMengajar = 0,
  });

  /// Semua mapel hari ini (guru aktif).
  final int mapel;

  /// Sudah diabsen (hadir + terlambat).
  final int diabsen;
  final int terlambat;

  /// Izin / sakit / cuti.
  final int izin;
  final int alpa;

  /// Sudah selesai tetapi belum diabsen.
  final int belumAbsen;

  /// Sedang berlangsung, belum diabsen.
  final int berlangsung;
  final int belumMulai;

  /// Jumlah guru yang punya jadwal hari ini.
  final int guruMengajar;

  /// Mapel yang wajib diabsen (tidak termasuk izin/sakit/cuti).
  int get wajibAbsen => mapel - izin;

  factory KehadiranHariIni.fromJson(Map<String, dynamic> json) {
    int angka(String kunci) => int.tryParse('${json[kunci] ?? 0}') ?? 0;
    return KehadiranHariIni(
      mapel: angka('mapel'),
      diabsen: angka('diabsen'),
      terlambat: angka('terlambat'),
      izin: angka('izin'),
      alpa: angka('alpa'),
      belumAbsen: angka('belum_absen'),
      berlangsung: angka('berlangsung'),
      belumMulai: angka('belum_mulai'),
      guruMengajar: angka('guru_mengajar'),
    );
  }
}

/// Mapel yang sudah selesai tetapi belum diabsen guru.
class MapelPerhatian {
  const MapelPerhatian({
    required this.idPengguna,
    required this.namaTampil,
    required this.mataPelajaran,
    required this.unit,
    required this.kelas,
    required this.jamMulai,
    required this.jamSelesai,
  });

  final int idPengguna;
  final String namaTampil;
  final String mataPelajaran;
  final String unit;
  final String kelas;
  final String jamMulai;
  final String jamSelesai;

  /// "09.20 - 10.40"
  String get jamTampil =>
      '${jamMulai.replaceAll(':', '.')} - ${jamSelesai.replaceAll(':', '.')}';

  factory MapelPerhatian.fromJson(Map<String, dynamic> json) => MapelPerhatian(
    idPengguna: int.parse(json['id_pengguna'].toString()),
    namaTampil: json['nama_tampil'].toString(),
    mataPelajaran: json['mata_pelajaran'].toString(),
    unit: json['unit'].toString(),
    kelas: json['kelas'].toString(),
    jamMulai: json['jam_mulai'].toString().substring(0, 5),
    jamSelesai: json['jam_selesai'].toString().substring(0, 5),
  );
}

/// Guru yang cuti / izin / sakit hari ini (pengajuan disetujui).
class GuruCutiHariIni {
  const GuruCutiHariIni({
    required this.idPengguna,
    required this.namaTampil,
    required this.jenis,
  });

  final int idPengguna;
  final String namaTampil;

  /// cuti, izin, atau sakit
  final String jenis;

  String get jenisTampil => switch (jenis) {
    'sakit' => 'Sakit',
    'izin' => 'Izin',
    _ => 'Cuti',
  };

  factory GuruCutiHariIni.fromJson(Map<String, dynamic> json) =>
      GuruCutiHariIni(
        idPengguna: int.parse(json['id_pengguna'].toString()),
        namaTampil: json['nama_tampil'].toString(),
        jenis: json['jenis'].toString(),
      );
}

/// Ringkasan untuk Dashboard admin (`admin/dashboard.php`).
class RingkasanDashboard {
  const RingkasanDashboard({
    required this.tanggal,
    required this.waktuServer,
    required this.kehadiran,
    this.libur,
    this.perluPerhatian = const [],
    this.guruCuti = const [],
    this.guruAktif = 0,
    this.cutiMenunggu = 0,
    this.infoTerbit = 0,
  });

  final DateTime tanggal;
  final DateTime waktuServer;

  /// Keterangan libur (mis. "Hari Minggu"), null jika hari sekolah.
  final String? libur;
  final KehadiranHariIni kehadiran;
  final List<MapelPerhatian> perluPerhatian;
  final List<GuruCutiHariIni> guruCuti;
  final int guruAktif;
  final int cutiMenunggu;
  final int infoTerbit;

  factory RingkasanDashboard.fromJson(Map<String, dynamic> json) {
    final jumlah = (json['jumlah'] as Map?) ?? const {};
    int angka(Object? n) => int.tryParse('${n ?? 0}') ?? 0;
    return RingkasanDashboard(
      tanggal: DateTime.parse(json['tanggal'].toString()),
      waktuServer: DateTime.parse(json['waktu_server'].toString()),
      libur: json['libur']?.toString(),
      kehadiran: KehadiranHariIni.fromJson(
        (json['kehadiran'] as Map).cast<String, dynamic>(),
      ),
      perluPerhatian: ((json['perlu_perhatian'] as List?) ?? const [])
          .map((e) => MapelPerhatian.fromJson(e as Map<String, dynamic>))
          .toList(),
      guruCuti: ((json['guru_cuti'] as List?) ?? const [])
          .map((e) => GuruCutiHariIni.fromJson(e as Map<String, dynamic>))
          .toList(),
      guruAktif: angka(jumlah['guru_aktif']),
      cutiMenunggu: angka(jumlah['cuti_menunggu']),
      infoTerbit: angka(jumlah['info_terbit']),
    );
  }
}
