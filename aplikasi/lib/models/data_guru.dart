import 'jadwal_mengajar.dart';
import 'pengguna.dart';

/// Data seorang guru untuk menu Data Guru (admin).
class GuruAdmin {
  const GuruAdmin({
    required this.pengguna,
    required this.jumlahJadwal,
    this.dibuatPada,
  });

  /// Data profil lengkap (NIY, nama, gelar, kontak, unit, foto, status).
  final Pengguna pengguna;

  /// Jumlah jam pelajaran per minggu.
  final int jumlahJadwal;

  /// Waktu akun dibuat (mendaftar / ditambahkan admin).
  final DateTime? dibuatPada;

  int get idPengguna => pengguna.idPengguna;
  String get namaTampil => pengguna.namaTampil;
  bool get aktif => pengguna.status == 'aktif';

  /// Ringkasan untuk halaman Jadwal / Riwayat Absen guru.
  GuruRingkas get ringkas => GuruRingkas(
    idPengguna: pengguna.idPengguna,
    nomorInduk: pengguna.nomorInduk,
    namaTampil: pengguna.namaTampil,
    unit: pengguna.unit,
    jabatan: pengguna.jabatan,
    status: pengguna.status,
    jumlahJadwal: jumlahJadwal,
  );

  factory GuruAdmin.fromJson(Map<String, dynamic> json) {
    final dibuat = json['dibuat_pada']?.toString();
    return GuruAdmin(
      pengguna: Pengguna.fromJson(json),
      jumlahJadwal: int.tryParse('${json['jumlah_jadwal'] ?? 0}') ?? 0,
      dibuatPada: dibuat == null ? null : DateTime.tryParse(dibuat),
    );
  }
}

/// Daftar guru + jumlah per status.
class DaftarGuruAdmin {
  const DaftarGuruAdmin({
    required this.guru,
    required this.jumlahSemua,
    required this.jumlahAktif,
    required this.jumlahNonaktif,
  });

  final List<GuruAdmin> guru;
  final int jumlahSemua;
  final int jumlahAktif;
  final int jumlahNonaktif;

  factory DaftarGuruAdmin.fromJson(Map<String, dynamic> json) {
    final jumlah = (json['jumlah'] as Map?) ?? const {};
    int angka(Object? n) => int.tryParse('${n ?? 0}') ?? 0;
    return DaftarGuruAdmin(
      guru: (json['guru'] as List)
          .map((e) => GuruAdmin.fromJson(e as Map<String, dynamic>))
          .toList(),
      jumlahSemua: angka(jumlah['semua']),
      jumlahAktif: angka(jumlah['aktif']),
      jumlahNonaktif: angka(jumlah['nonaktif']),
    );
  }
}

/// Hasil menambah / mengubah / mengubah status guru.
class HasilGuru {
  const HasilGuru({required this.guru, required this.pesan, this.sandiAwal});

  final GuruAdmin guru;
  final String pesan;

  /// Kata sandi awal buatan sistem (hanya saat menambah guru tanpa
  /// mengisi kata sandi). Ditampilkan sekali ke admin.
  final String? sandiAwal;
}
