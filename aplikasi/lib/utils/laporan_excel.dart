import 'dart:typed_data';

import 'package:excel/excel.dart' as xl;
import 'package:intl/intl.dart';

import '../models/cuti.dart';
import '../models/laporan.dart';

/// Pembuat file Excel (.xlsx) laporan. Angka disimpan sebagai angka (bukan
/// teks) agar bisa langsung dijumlah / diurutkan / dibuat grafik di Excel.
class _Lembar {
  _Lembar(this.sheet);

  final xl.Sheet sheet;
  int baris = 0;

  static final _judul = xl.CellStyle(
    bold: true,
    fontSize: 14,
    fontColorHex: xl.ExcelColor.fromHexString('#140B2D'),
  );
  static final _sub = xl.CellStyle(
    fontColorHex: xl.ExcelColor.fromHexString('#4B5563'),
  );
  static final _kepala = xl.CellStyle(
    bold: true,
    fontColorHex: xl.ExcelColor.white,
    backgroundColorHex: xl.ExcelColor.fromHexString('#140B2D'),
    horizontalAlign: xl.HorizontalAlign.Center,
    verticalAlign: xl.VerticalAlign.Center,
    textWrapping: xl.TextWrapping.WrapText,
  );
  static final _total = xl.CellStyle(
    bold: true,
    backgroundColorHex: xl.ExcelColor.fromHexString('#E6EEF8'),
  );

  xl.CellIndex _sel(int kolom, int b) =>
      xl.CellIndex.indexByColumnRow(columnIndex: kolom, rowIndex: b);

  static xl.CellValue? nilai(Object? isi) => switch (isi) {
    null => null,
    int n => xl.IntCellValue(n),
    double d => xl.DoubleCellValue(d),
    _ => xl.TextCellValue('$isi'),
  };

  void teks(String isi, {xl.CellStyle? gaya}) {
    sheet.updateCell(_sel(0, baris), xl.TextCellValue(isi), cellStyle: gaya);
    baris++;
  }

  void kosong() => baris++;

  void kepala(List<String> judul) {
    for (var i = 0; i < judul.length; i++) {
      sheet.updateCell(
        _sel(i, baris),
        xl.TextCellValue(judul[i]),
        cellStyle: _kepala,
      );
    }
    sheet.setRowHeight(baris, 30);
    baris++;
  }

  void isi(List<Object?> data, {bool total = false}) {
    for (var i = 0; i < data.length; i++) {
      final v = nilai(data[i]);
      if (v == null && !total) continue;
      sheet.updateCell(_sel(i, baris), v, cellStyle: total ? _total : null);
    }
    baris++;
  }

  void lebar(List<double> kolom) {
    for (var i = 0; i < kolom.length; i++) {
      sheet.setColumnWidth(i, kolom[i]);
    }
  }

  /// Kop: nama Yayasan, judul laporan, periode, unit, waktu cetak.
  void kop(LaporanDasar laporan, String judul) {
    teks(laporan.yayasan.nama.toUpperCase(), gaya: _judul);
    if (laporan.yayasan.alamat != null) {
      teks(laporan.yayasan.alamat!, gaya: _sub);
    }
    kosong();
    teks(judul, gaya: _judul);
    teks(
      'Periode: ${laporan.periode.label} (${laporan.periode.rentang})',
      gaya: _sub,
    );
    teks('Unit: ${laporan.unitTampil}', gaya: _sub);
    teks(
      'Dicetak: ${DateFormat('d MMMM yyyy HH.mm', 'id_ID').format(laporan.dibuatPada)} '
      'WIB oleh ${laporan.dibuatOleh}',
      gaya: _sub,
    );
    kosong();
  }
}

xl.Excel _bukuBaru(String lembarPertama) {
  final buku = xl.Excel.createExcel();
  buku.rename(buku.getDefaultSheet() ?? 'Sheet1', lembarPertama);
  buku.setDefaultSheet(lembarPertama);
  return buku;
}

Uint8List _simpan(xl.Excel buku) => Uint8List.fromList(buku.encode()!);

final _tanggal = DateFormat('yyyy-MM-dd');

/// Excel rekap kehadiran: lembar "Rekap Kehadiran" + "Detail Absensi".
Uint8List buatExcelKehadiran(LaporanKehadiran laporan) {
  final buku = _bukuBaru('Rekap Kehadiran');

  final rekap = _Lembar(buku['Rekap Kehadiran'])
    ..kop(laporan, 'LAPORAN REKAP KEHADIRAN GURU')
    ..kepala(const [
      'No',
      'NIY',
      'Nama Guru',
      'Unit',
      'Jabatan',
      'Status Akun',
      'Hari Mengajar',
      'Mapel Wajib',
      'Hadir',
      'Terlambat',
      'Izin',
      'Sakit',
      'Cuti',
      'Tidak Absen',
      'Alpa',
      'Total Terlambat (menit)',
      'Jam Mengajar (menit)',
      'Kehadiran (%)',
    ]);
  List<Object?> angka(RekapKehadiranGuru r) => [
    r.hariMengajar,
    r.mapelWajib,
    r.hadir,
    r.terlambat,
    r.izin,
    r.sakit,
    r.cuti,
    r.tidakAbsen,
    r.alpa,
    r.menitTerlambat,
    r.menitMengajar,
    r.persenHadir,
  ];
  for (var i = 0; i < laporan.guru.length; i++) {
    final g = laporan.guru[i];
    rekap.isi([
      i + 1,
      g.nomorInduk,
      g.namaTampil,
      g.unit,
      g.jabatan,
      g.aktif ? 'Aktif' : 'Nonaktif',
      ...angka(g),
    ]);
  }
  rekap
    ..isi([
      null,
      null,
      'TOTAL (${laporan.guru.length} guru)',
      null,
      null,
      null,
      ...angka(laporan.total),
    ], total: true)
    ..kosong()
    ..teks(
      'Kehadiran (%) = (Hadir + Terlambat) / Mapel Wajib × 100. Mapel wajib = '
      'hadir + terlambat + tidak absen + alpa; izin/sakit/cuti tidak '
      'mengurangi persentase.',
    )
    ..teks(
      'Terlambat = absen lebih dari ${laporan.toleransiMenit} menit setelah '
      'jam mulai mapel. Rincian setiap mapel ada di lembar "Detail Absensi".',
    )
    ..lebar(const [
      5,
      14,
      30,
      7,
      16,
      12,
      10,
      10,
      8,
      10,
      8,
      8,
      8,
      11,
      8,
      14,
      14,
      12,
    ]);

  final detail = _Lembar(buku['Detail Absensi'])
    ..kop(laporan, 'DETAIL ABSENSI PER MATA PELAJARAN')
    ..kepala(const [
      'Tanggal',
      'Hari',
      'NIY',
      'Nama Guru',
      'Unit',
      'Kelas',
      'Mata Pelajaran',
      'Jam Mulai',
      'Jam Selesai',
      'Status',
      'Jam Absen',
      'Terlambat (menit)',
      'Lokasi',
      'Jarak (m)',
      'Keterangan',
    ]);
  for (final d in laporan.detail) {
    detail.isi([
      _tanggal.format(d.tanggal),
      d.hari,
      d.nomorInduk,
      d.namaTampil,
      d.unit,
      d.kelas,
      d.mataPelajaran,
      d.jamMulai,
      d.jamSelesai,
      d.statusTampil,
      d.jamAbsen,
      d.menitTerlambat == 0 ? null : d.menitTerlambat,
      d.lokasi,
      d.jarak,
      d.keterangan,
    ]);
  }
  if (laporan.detail.isEmpty) detail.teks('Tidak ada data pada periode ini.');
  detail.lebar(const [12, 9, 14, 28, 6, 8, 26, 9, 10, 12, 10, 12, 16, 9, 30]);

  return _simpan(buku);
}

/// Excel laporan cuti: lembar "Ringkasan per Guru", "Daftar Pengajuan", dan
/// "Ditandai Admin" (izin/sakit/cuti dari Monitoring tanpa pengajuan).
Uint8List buatExcelCuti(LaporanCuti laporan) {
  final buku = _bukuBaru('Ringkasan per Guru');

  final ringkasan = _Lembar(buku['Ringkasan per Guru'])
    ..kop(laporan, 'LAPORAN CUTI, IZIN, DAN SAKIT GURU — RINGKASAN')
    ..kepala([
      'No',
      'NIY',
      'Nama Guru',
      'Unit',
      'Cuti (hari)',
      'Izin (hari)',
      'Sakit (hari)',
      'Jumlah Pengajuan',
      'Kuota Cuti ${laporan.tahunKuota}',
      'Cuti Terpakai ${laporan.tahunKuota}',
      'Menunggu ${laporan.tahunKuota}',
      'Sisa Kuota ${laporan.tahunKuota}',
      'Ditandai Admin: Izin (hari)*',
      'Ditandai Admin: Sakit (hari)*',
      'Ditandai Admin: Cuti (hari)*',
      'Ditandai Admin: Total Hari*',
    ]);
  for (var i = 0; i < laporan.guru.length; i++) {
    final g = laporan.guru[i];
    ringkasan.isi([
      i + 1,
      g.nomorInduk,
      g.namaTampil,
      g.unit,
      g.hariCuti,
      g.hariIzin,
      g.hariSakit,
      g.jumlahPengajuan,
      g.kuota?.kuota,
      g.kuota?.terpakai,
      g.kuota?.diajukan,
      g.kuota?.sisa,
      g.ditandaiIzin,
      g.ditandaiSakit,
      g.ditandaiCuti,
      g.hariDitandai,
    ]);
  }
  ringkasan
    ..isi([
      null,
      null,
      'TOTAL',
      null,
      laporan.totalHariCuti,
      laporan.totalHariIzin,
      laporan.totalHariSakit,
      laporan.jumlahSemua,
      null,
      null,
      null,
      null,
      null,
      null,
      null,
      laporan.totalHariDitandai,
    ], total: true)
    ..kosong()
    ..teks(
      'Hari = hari kerja yang DISETUJUI di dalam periode laporan (Minggu & '
      'hari libur tidak dihitung). Cuti memotong kuota tahunan; izin & sakit '
      'tidak.',
    )
    ..teks(
      '*Ditandai Admin = hari ketika admin menandai izin/sakit/cuti di '
      'Monitoring Absensi TANPA pengajuan yang disetujui (rincian di lembar '
      '"Ditandai Admin"). Hanya informasi: tidak memotong kuota dan tidak '
      'termasuk hari resmi.',
    )
    ..lebar(const [
      5,
      14,
      30,
      7,
      11,
      11,
      11,
      12,
      13,
      15,
      13,
      13,
      15,
      15,
      15,
      15,
    ]);

  final daftar = _Lembar(buku['Daftar Pengajuan'])
    ..kop(laporan, 'LAPORAN CUTI, IZIN, DAN SAKIT GURU — DAFTAR PENGAJUAN')
    ..kepala(const [
      'No',
      'NIY',
      'Nama Guru',
      'Unit',
      'Jenis',
      'Tanggal Mulai',
      'Tanggal Selesai',
      'Jumlah Hari',
      'Hari dalam Periode',
      'Alasan',
      'Status',
      'Diajukan',
      'Diproses Oleh',
      'Diproses Pada',
      'Catatan Admin',
    ]);
  final waktu = DateFormat('yyyy-MM-dd HH:mm');
  for (var i = 0; i < laporan.pengajuan.length; i++) {
    final p = laporan.pengajuan[i];
    final PengajuanCuti c = p.cuti;
    daftar.isi([
      i + 1,
      c.guru?.nomorInduk,
      c.guru?.namaTampil,
      c.guru?.unit,
      c.jenis.label,
      _tanggal.format(c.tanggalMulai),
      _tanggal.format(c.tanggalSelesai),
      c.jumlahHari,
      p.hariDalamPeriode,
      c.alasan,
      c.status.label,
      waktu.format(c.dibuatPada),
      c.diprosesOleh,
      c.diprosesPada == null ? null : waktu.format(c.diprosesPada!),
      c.catatanAdmin,
    ]);
  }
  if (laporan.pengajuan.isEmpty) {
    daftar.teks('Tidak ada pengajuan pada periode ini.');
  }
  daftar.lebar(const [5, 14, 28, 6, 8, 13, 14, 11, 12, 40, 11, 17, 22, 17, 30]);

  final tanda = _Lembar(buku['Ditandai Admin'])
    ..kop(laporan, 'IZIN / SAKIT / CUTI DITANDAI ADMIN TANPA PENGAJUAN')
    ..kepala(const [
      'Tanggal',
      'NIY',
      'Nama Guru',
      'Unit',
      'Kelas',
      'Mata Pelajaran',
      'Jam Mulai',
      'Jam Selesai',
      'Status',
      'Keterangan',
      'Ditandai Oleh',
    ]);
  for (final t in laporan.ditandaiAdmin) {
    tanda.isi([
      _tanggal.format(t.tanggal),
      t.nomorInduk,
      t.namaTampil,
      t.unit,
      t.kelas,
      t.mataPelajaran,
      t.jamMulai,
      t.jamSelesai,
      t.statusTampil,
      t.keterangan,
      t.ditandaiOleh,
    ]);
  }
  if (laporan.ditandaiAdmin.isEmpty) {
    tanda.teks(
      'Tidak ada izin / sakit / cuti yang ditandai admin tanpa pengajuan.',
    );
  }
  tanda
    ..kosong()
    ..teks(
      'Satu baris = satu mapel yang ditandai admin di Monitoring Absensi pada '
      'tanggal yang tidak memiliki pengajuan cuti/izin/sakit yang disetujui.',
    )
    ..lebar(const [12, 14, 28, 6, 8, 26, 10, 11, 10, 36, 22]);

  return _simpan(buku);
}
