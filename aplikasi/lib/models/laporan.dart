import 'package:intl/intl.dart';

import '../utils/tahun_ajaran.dart';
import 'cuti.dart';

/// Jenis periode laporan.
enum JenisPeriode { bulan, semester }

/// Rentang tanggal laporan, mis. November 2026 atau Semester Ganjil
/// 2026/2027 (Juli–Desember 2026).
class PeriodeLaporan {
  const PeriodeLaporan._(this.jenis, this.dari, this.sampai, this.label);

  /// Satu bulan penuh.
  factory PeriodeLaporan.bulan(DateTime bulan) {
    final dari = DateTime(bulan.year, bulan.month);
    final sampai = DateTime(bulan.year, bulan.month + 1, 0);
    return PeriodeLaporan._(
      JenisPeriode.bulan,
      dari,
      sampai,
      DateFormat('MMMM yyyy', 'id_ID').format(dari),
    );
  }

  /// Satu semester: Ganjil = Juli–Desember, Genap = Januari–Juni.
  factory PeriodeLaporan.semester(TahunAjaran ta, {required bool ganjil}) {
    final dari = ganjil
        ? DateTime(ta.tahunAwal, 7)
        : DateTime(ta.tahunAwal + 1, 1);
    final sampai = ganjil
        ? DateTime(ta.tahunAwal, 12, 31)
        : DateTime(ta.tahunAwal + 1, 6, 30);
    return PeriodeLaporan._(
      JenisPeriode.semester,
      dari,
      sampai,
      'Semester ${ganjil ? 'Ganjil' : 'Genap'} ${ta.label}',
    );
  }

  /// Periode yang memuat [tanggal] (bulan / semester berjalan).
  factory PeriodeLaporan.berjalan(JenisPeriode jenis, DateTime tanggal) =>
      jenis == JenisPeriode.bulan
      ? PeriodeLaporan.bulan(tanggal)
      : PeriodeLaporan.semester(
          TahunAjaran.dari(tanggal),
          ganjil: tanggal.month >= 7,
        );

  final JenisPeriode jenis;
  final DateTime dari;
  final DateTime sampai;

  /// "November 2026" / "Semester Ganjil 2026/2027".
  final String label;

  bool get ganjil => dari.month == 7;

  /// "1 November 2026 – 30 November 2026"
  String get rentang {
    final f = DateFormat('d MMMM yyyy', 'id_ID');
    return '${f.format(dari)} – ${f.format(sampai)}';
  }

  /// Periode sebelumnya (-1) / berikutnya (+1).
  PeriodeLaporan geser(int langkah) {
    if (jenis == JenisPeriode.bulan) {
      return PeriodeLaporan.bulan(DateTime(dari.year, dari.month + langkah));
    }
    // Semester: Ganjil 2026 -> Genap 2026/2027 -> Ganjil 2027 ...
    var ta = TahunAjaran.dari(dari);
    var g = ganjil;
    for (var i = 0; i < langkah.abs(); i++) {
      if (langkah > 0) {
        if (!g) ta = ta.geser(1);
        g = !g;
      } else {
        if (g) ta = ta.geser(-1);
        g = !g;
      }
    }
    return PeriodeLaporan.semester(ta, ganjil: g);
  }

  /// Bagian nama file, mis. "2026-11" atau "2026-2027-ganjil".
  String get kodeFile => jenis == JenisPeriode.bulan
      ? DateFormat('yyyy-MM').format(dari)
      : '${TahunAjaran.dari(dari).tahunAwal}-'
            '${TahunAjaran.dari(dari).tahunAwal + 1}-'
            '${ganjil ? 'ganjil' : 'genap'}';

  static final _formatApi = DateFormat('yyyy-MM-dd');
  String get dariApi => _formatApi.format(dari);
  String get sampaiApi => _formatApi.format(sampai);
}

/// Identitas Yayasan untuk kop laporan.
class IdentitasYayasan {
  const IdentitasYayasan({required this.nama, this.alamat});

  final String nama;
  final String? alamat;

  factory IdentitasYayasan.fromJson(Map<String, dynamic> json) =>
      IdentitasYayasan(
        nama: json['nama']?.toString() ?? 'Yayasan Tiara Harapan Jaya',
        alamat: json['alamat']?.toString(),
      );
}

int _angka(Object? n) => int.tryParse('${n ?? 0}') ?? 0;

double? _desimal(Object? n) => n == null ? null : double.tryParse('$n');

/// Rekap kehadiran seorang guru (atau total seluruh guru).
class RekapKehadiranGuru {
  const RekapKehadiranGuru({
    this.idPengguna,
    this.nomorInduk = '',
    this.namaTampil = '',
    this.unit,
    this.jabatan,
    this.aktif = true,
    this.hariMengajar = 0,
    this.mapelWajib = 0,
    this.hadir = 0,
    this.terlambat = 0,
    this.izin = 0,
    this.sakit = 0,
    this.cuti = 0,
    this.tidakAbsen = 0,
    this.alpa = 0,
    this.menitTerlambat = 0,
    this.menitMengajar = 0,
    this.persenHadir,
  });

  final int? idPengguna;
  final String nomorInduk;
  final String namaTampil;
  final String? unit;
  final String? jabatan;
  final bool aktif;

  /// Hari yang ada mapelnya (sudah selesai) dalam periode.
  final int hariMengajar;

  /// Mapel yang wajib diabsen = hadir + terlambat + tidak absen + alpa.
  final int mapelWajib;
  final int hadir;
  final int terlambat;
  final int izin;
  final int sakit;
  final int cuti;
  final int tidakAbsen;
  final int alpa;
  final int menitTerlambat;
  final int menitMengajar;

  /// (hadir + terlambat) / mapel wajib × 100, null jika belum ada mapel.
  final double? persenHadir;

  int get diabsen => hadir + terlambat;
  int get izinSakitCuti => izin + sakit + cuti;
  int get tidakHadir => tidakAbsen + alpa;

  factory RekapKehadiranGuru.fromJson(Map<String, dynamic> json) =>
      RekapKehadiranGuru(
        idPengguna: json['id_pengguna'] == null
            ? null
            : _angka(json['id_pengguna']),
        nomorInduk: json['nomor_induk']?.toString() ?? '',
        namaTampil: json['nama_tampil']?.toString() ?? '',
        unit: json['unit']?.toString(),
        jabatan: json['jabatan']?.toString(),
        aktif: (json['status_akun'] ?? 'aktif') == 'aktif',
        hariMengajar: _angka(json['hari_mengajar']),
        mapelWajib: _angka(json['mapel_wajib']),
        hadir: _angka(json['hadir']),
        terlambat: _angka(json['terlambat']),
        izin: _angka(json['izin']),
        sakit: _angka(json['sakit']),
        cuti: _angka(json['cuti']),
        tidakAbsen: _angka(json['tidak_absen']),
        alpa: _angka(json['alpa']),
        menitTerlambat: _angka(json['menit_terlambat']),
        menitMengajar: _angka(json['menit_mengajar']),
        persenHadir: _desimal(json['persen_hadir']),
      );
}

/// Satu mapel pada satu tanggal (lembar "Detail Absensi").
class DetailAbsenLaporan {
  const DetailAbsenLaporan({
    required this.tanggal,
    required this.hari,
    required this.nomorInduk,
    required this.namaTampil,
    required this.unit,
    required this.kelas,
    required this.mataPelajaran,
    required this.jamMulai,
    required this.jamSelesai,
    required this.status,
    this.jamAbsen,
    this.menitTerlambat = 0,
    this.lokasi,
    this.jarak,
    this.keterangan,
  });

  final DateTime tanggal;
  final String hari;
  final String nomorInduk;
  final String namaTampil;
  final String unit;
  final String kelas;
  final String mataPelajaran;
  final String jamMulai;
  final String jamSelesai;

  /// hadir, terlambat, izin, sakit, cuti, alpa, tidak_absen
  final String status;
  final String? jamAbsen;
  final int menitTerlambat;
  final String? lokasi;
  final int? jarak;
  final String? keterangan;

  static const Map<String, String> labelStatus = {
    'hadir': 'Hadir',
    'terlambat': 'Terlambat',
    'izin': 'Izin',
    'sakit': 'Sakit',
    'cuti': 'Cuti',
    'alpa': 'Alpa',
    'tidak_absen': 'Tidak absen',
  };

  String get statusTampil => labelStatus[status] ?? status;

  factory DetailAbsenLaporan.fromJson(Map<String, dynamic> json) =>
      DetailAbsenLaporan(
        tanggal: DateTime.parse(json['tanggal'].toString()),
        hari: json['hari'].toString(),
        nomorInduk: json['nomor_induk'].toString(),
        namaTampil: json['nama_tampil'].toString(),
        unit: json['unit'].toString(),
        kelas: json['kelas'].toString(),
        mataPelajaran: json['mata_pelajaran'].toString(),
        jamMulai: json['jam_mulai'].toString(),
        jamSelesai: json['jam_selesai'].toString(),
        status: json['status'].toString(),
        jamAbsen: json['jam_absen']?.toString(),
        menitTerlambat: _angka(json['menit_terlambat']),
        lokasi: json['lokasi']?.toString(),
        jarak: json['jarak'] == null ? null : _angka(json['jarak']),
        keterangan: json['keterangan']?.toString(),
      );
}

/// Data dasar setiap laporan (kop, periode, pembuat).
abstract class LaporanDasar {
  const LaporanDasar({
    required this.periode,
    required this.yayasan,
    required this.dibuatPada,
    required this.dibuatOleh,
    this.unit,
  });

  final PeriodeLaporan periode;

  /// KB / TK / SD, null = semua unit.
  final String? unit;
  final IdentitasYayasan yayasan;
  final DateTime dibuatPada;
  final String dibuatOleh;

  String get unitTampil => unit == null ? 'Semua unit (KB, TK, SD)' : unit!;
}

/// Laporan rekap kehadiran guru (`admin/laporan/kehadiran.php`).
class LaporanKehadiran extends LaporanDasar {
  const LaporanKehadiran({
    required super.periode,
    required super.yayasan,
    required super.dibuatPada,
    required super.dibuatOleh,
    super.unit,
    required this.guru,
    required this.total,
    required this.detail,
    this.toleransiMenit = 15,
  });

  final List<RekapKehadiranGuru> guru;
  final RekapKehadiranGuru total;
  final List<DetailAbsenLaporan> detail;
  final int toleransiMenit;

  factory LaporanKehadiran.fromJson(
    Map<String, dynamic> json,
    PeriodeLaporan periode,
  ) => LaporanKehadiran(
    periode: periode,
    unit: json['unit']?.toString(),
    yayasan: IdentitasYayasan.fromJson(
      (json['yayasan'] as Map).cast<String, dynamic>(),
    ),
    dibuatPada: DateTime.parse(json['dibuat_pada'].toString()),
    dibuatOleh: json['dibuat_oleh']?.toString() ?? 'Admin',
    toleransiMenit: _angka(json['toleransi_menit'] ?? 15),
    guru: [
      for (final g in json['guru'] as List)
        RekapKehadiranGuru.fromJson(g as Map<String, dynamic>),
    ],
    total: RekapKehadiranGuru.fromJson(
      (json['total'] as Map).cast<String, dynamic>(),
    ),
    detail: [
      for (final d in json['detail'] as List)
        DetailAbsenLaporan.fromJson(d as Map<String, dynamic>),
    ],
  );
}

/// Ringkasan cuti/izin/sakit seorang guru dalam periode laporan.
class RingkasanCutiGuru {
  const RingkasanCutiGuru({
    required this.idPengguna,
    required this.nomorInduk,
    required this.namaTampil,
    this.unit,
    this.hariCuti = 0,
    this.hariIzin = 0,
    this.hariSakit = 0,
    this.jumlahPengajuan = 0,
    this.kuota,
    this.ditandaiIzin = 0,
    this.ditandaiSakit = 0,
    this.ditandaiCuti = 0,
    this.hariDitandai = 0,
  });

  final int idPengguna;
  final String nomorInduk;
  final String namaTampil;
  final String? unit;

  /// Hari kerja yang DISETUJUI di dalam periode.
  final int hariCuti;
  final int hariIzin;
  final int hariSakit;
  final int jumlahPengajuan;

  /// Kuota cuti tahun tanggal akhir periode.
  final KuotaCuti? kuota;

  /// Hari yang DITANDAI ADMIN izin/sakit/cuti di Monitoring Absensi tanpa
  /// pengajuan yang disetujui (hanya informasi, bukan hari resmi).
  final int ditandaiIzin;
  final int ditandaiSakit;
  final int ditandaiCuti;

  /// Jumlah tanggal berbeda yang ditandai admin.
  final int hariDitandai;

  int get totalHari => hariCuti + hariIzin + hariSakit;

  factory RingkasanCutiGuru.fromJson(Map<String, dynamic> json) {
    final tanda = (json['ditandai_admin'] as Map?) ?? const {};
    return RingkasanCutiGuru(
      idPengguna: _angka(json['id_pengguna']),
      nomorInduk: json['nomor_induk'].toString(),
      namaTampil: json['nama_tampil'].toString(),
      unit: json['unit']?.toString(),
      hariCuti: _angka(json['hari_cuti']),
      hariIzin: _angka(json['hari_izin']),
      hariSakit: _angka(json['hari_sakit']),
      jumlahPengajuan: _angka(json['jumlah_pengajuan']),
      kuota: json['kuota'] == null
          ? null
          : KuotaCuti.fromJson(json['kuota'] as Map<String, dynamic>),
      ditandaiIzin: _angka(tanda['izin']),
      ditandaiSakit: _angka(tanda['sakit']),
      ditandaiCuti: _angka(tanda['cuti']),
      hariDitandai: _angka(tanda['hari']),
    );
  }
}

/// Satu mapel yang ditandai admin izin/sakit/cuti di Monitoring Absensi
/// pada tanggal yang tidak punya pengajuan disetujui.
class TandaAdminLaporan {
  const TandaAdminLaporan({
    required this.tanggal,
    required this.nomorInduk,
    required this.namaTampil,
    required this.unit,
    required this.kelas,
    required this.mataPelajaran,
    required this.jamMulai,
    required this.jamSelesai,
    required this.status,
    this.keterangan,
    this.ditandaiOleh,
  });

  final DateTime tanggal;
  final String nomorInduk;
  final String namaTampil;
  final String unit;
  final String kelas;
  final String mataPelajaran;
  final String jamMulai;
  final String jamSelesai;

  /// izin, sakit, atau cuti
  final String status;
  final String? keterangan;
  final String? ditandaiOleh;

  String get statusTampil => DetailAbsenLaporan.labelStatus[status] ?? status;

  factory TandaAdminLaporan.fromJson(Map<String, dynamic> json) =>
      TandaAdminLaporan(
        tanggal: DateTime.parse(json['tanggal'].toString()),
        nomorInduk: json['nomor_induk'].toString(),
        namaTampil: json['nama_tampil'].toString(),
        unit: json['unit'].toString(),
        kelas: json['kelas'].toString(),
        mataPelajaran: json['mata_pelajaran'].toString(),
        jamMulai: json['jam_mulai'].toString(),
        jamSelesai: json['jam_selesai'].toString(),
        status: json['status'].toString(),
        keterangan: json['keterangan']?.toString(),
        ditandaiOleh: json['ditandai_oleh']?.toString(),
      );
}

/// Satu pengajuan dalam laporan cuti (+ hari kerja di dalam periode).
class PengajuanLaporan {
  const PengajuanLaporan({required this.cuti, required this.hariDalamPeriode});

  final PengajuanCuti cuti;
  final int hariDalamPeriode;
}

/// Laporan cuti / izin / sakit (`admin/laporan/cuti.php`).
class LaporanCuti extends LaporanDasar {
  const LaporanCuti({
    required super.periode,
    required super.yayasan,
    required super.dibuatPada,
    required super.dibuatOleh,
    super.unit,
    required this.pengajuan,
    required this.guru,
    required this.tahunKuota,
    this.jumlahMenunggu = 0,
    this.jumlahDisetujui = 0,
    this.jumlahDitolak = 0,
    this.ditandaiAdmin = const [],
  });

  final List<PengajuanLaporan> pengajuan;

  /// Mapel yang ditandai admin tanpa pengajuan (per mapel, urut tanggal).
  final List<TandaAdminLaporan> ditandaiAdmin;
  final List<RingkasanCutiGuru> guru;
  final int tahunKuota;
  final int jumlahMenunggu;
  final int jumlahDisetujui;
  final int jumlahDitolak;

  int get jumlahSemua => pengajuan.length;
  int get totalHariCuti => guru.fold(0, (n, g) => n + g.hariCuti);
  int get totalHariIzin => guru.fold(0, (n, g) => n + g.hariIzin);
  int get totalHariSakit => guru.fold(0, (n, g) => n + g.hariSakit);
  int get totalHariDitandai => guru.fold(0, (n, g) => n + g.hariDitandai);

  factory LaporanCuti.fromJson(
    Map<String, dynamic> json,
    PeriodeLaporan periode,
  ) {
    final jumlah = (json['jumlah'] as Map?) ?? const {};
    return LaporanCuti(
      periode: periode,
      unit: json['unit']?.toString(),
      yayasan: IdentitasYayasan.fromJson(
        (json['yayasan'] as Map).cast<String, dynamic>(),
      ),
      dibuatPada: DateTime.parse(json['dibuat_pada'].toString()),
      dibuatOleh: json['dibuat_oleh']?.toString() ?? 'Admin',
      tahunKuota: _angka(json['tahun_kuota']),
      pengajuan: [
        for (final p in json['pengajuan'] as List)
          PengajuanLaporan(
            cuti: PengajuanCuti.fromJson(p as Map<String, dynamic>),
            hariDalamPeriode: _angka(p['hari_dalam_periode']),
          ),
      ],
      guru: [
        for (final g in json['guru'] as List)
          RingkasanCutiGuru.fromJson(g as Map<String, dynamic>),
      ],
      jumlahMenunggu: _angka(jumlah['menunggu']),
      jumlahDisetujui: _angka(jumlah['disetujui']),
      jumlahDitolak: _angka(jumlah['ditolak']),
      ditandaiAdmin: [
        for (final t in (json['ditandai_admin'] as List?) ?? const [])
          TandaAdminLaporan.fromJson(t as Map<String, dynamic>),
      ],
    );
  }
}
