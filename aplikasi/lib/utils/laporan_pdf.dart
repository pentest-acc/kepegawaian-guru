import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/cuti.dart';
import '../models/laporan.dart';

/// Font & logo untuk laporan PDF (dimuat sekali dari assets aplikasi).
class AsetLaporan {
  const AsetLaporan({
    required this.regular,
    required this.semiBold,
    required this.bold,
    this.logo,
  });

  final pw.Font regular;
  final pw.Font semiBold;
  final pw.Font bold;

  /// Logo Yayasan (null = kop tanpa logo).
  final Uint8List? logo;

  static AsetLaporan? _cache;

  static Future<AsetLaporan> muat() async {
    final cache = _cache;
    if (cache != null) return cache;
    Future<pw.Font> font(String nama) async =>
        pw.Font.ttf(await rootBundle.load('assets/fonts/$nama'));
    Uint8List? logo;
    try {
      final data = await rootBundle.load('assets/images/logo_yayasan.png');
      logo = data.buffer.asUint8List();
    } catch (_) {
      logo = null; // laporan tetap dibuat walau logo tidak ada
    }
    return _cache = AsetLaporan(
      regular: await font('Poppins-Regular.ttf'),
      semiBold: await font('Poppins-SemiBold.ttf'),
      bold: await font('Poppins-Bold.ttf'),
      logo: logo,
    );
  }
}

/// Nama file laporan, mis. "laporan-kehadiran-guru_2026-11_semua-unit.pdf".
String namaFileLaporan(
  String jenis,
  PeriodeLaporan periode,
  String? unit,
  String ekstensi,
) =>
    'laporan-${jenis}_${periode.kodeFile}_'
    '${unit == null ? 'semua-unit' : 'unit-${unit.toLowerCase()}'}.$ekstensi';

/// "35 j 40 m" (jam mengajar dalam tabel).
String durasiSingkat(int menit) {
  final jam = menit ~/ 60;
  final sisa = menit % 60;
  if (jam == 0) return '$sisa m';
  return sisa == 0 ? '$jam j' : '$jam j $sisa m';
}

/// "80,6%" atau "-" jika belum ada mapel wajib.
String persenTampil(double? persen) =>
    persen == null ? '-' : '${NumberFormat('0.0', 'id_ID').format(persen)}%';

/// Kota untuk tanda tangan, diambil dari alamat Yayasan ("... Kab. Bekasi").
String? kotaDariAlamat(String? alamat) {
  if (alamat == null) return null;
  final cocok = RegExp(
    r'(?:Kab\.|Kabupaten|Kota)\s+([A-Za-z ]+)',
  ).firstMatch(alamat);
  return cocok?.group(1)?.trim();
}

// =============================== Gaya umum ================================

const _navy = PdfColor.fromInt(0xFF140B2D);
const _abu = PdfColor.fromInt(0xFF6B7280);
const _garis = PdfColor.fromInt(0xFFCBD2DB);
const _zebra = PdfColor.fromInt(0xFFF3F5F8);
const _total = PdfColor.fromInt(0xFFE6EEF8);

class _Gaya {
  _Gaya(this.aset);

  final AsetLaporan aset;

  pw.TextStyle teks([double ukuran = 8.5, PdfColor warna = PdfColors.black]) =>
      pw.TextStyle(font: aset.regular, fontSize: ukuran, color: warna);

  pw.TextStyle tebal([double ukuran = 8.5, PdfColor warna = PdfColors.black]) =>
      pw.TextStyle(font: aset.bold, fontSize: ukuran, color: warna);

  pw.TextStyle sedang([
    double ukuran = 8.5,
    PdfColor warna = PdfColors.black,
  ]) => pw.TextStyle(font: aset.semiBold, fontSize: ukuran, color: warna);
}

pw.Document _dokumen(AsetLaporan aset, String judul) => pw.Document(
  title: judul,
  author: 'Sistem Informasi Kepegawaian Guru',
  creator: 'Sistem Informasi Kepegawaian Guru',
  theme: pw.ThemeData.withFont(base: aset.regular, bold: aset.bold),
);

/// Kop surat: logo + nama Yayasan + unit + alamat, diakhiri garis ganda.
pw.Widget _kop(_Gaya g, LaporanDasar laporan) {
  final logo = g.aset.logo;
  return pw.Column(
    children: [
      pw.Row(
        children: [
          if (logo != null)
            pw.Image(pw.MemoryImage(logo), width: 58, height: 58)
          else
            pw.SizedBox(width: 58),
          pw.Expanded(
            child: pw.Column(
              children: [
                pw.Text(
                  laporan.yayasan.nama.toUpperCase(),
                  style: g.tebal(15, _navy),
                ),
                pw.Text(
                  'Kelompok Bermain (KB) • Taman Kanak-kanak (TK) • '
                  'Sekolah Dasar (SD)',
                  style: g.sedang(9, _navy),
                ),
                if (laporan.yayasan.alamat != null)
                  pw.Text(
                    laporan.yayasan.alamat!,
                    style: g.teks(8.5, _abu),
                    textAlign: pw.TextAlign.center,
                  ),
              ],
            ),
          ),
          pw.SizedBox(width: 58),
        ],
      ),
      pw.SizedBox(height: 4),
      pw.Container(height: 2, color: _navy),
      pw.SizedBox(height: 1.5),
      pw.Container(height: 0.6, color: _navy),
      pw.SizedBox(height: 10),
    ],
  );
}

pw.Widget _judul(_Gaya g, String judul, LaporanDasar laporan) => pw.Container(
  width: double.infinity,
  alignment: pw.Alignment.center,
  child: pw.Column(
    children: [
      pw.Text(judul, style: g.tebal(13, _navy)),
      pw.SizedBox(height: 2),
      pw.Text(
        'Periode: ${laporan.periode.label} (${laporan.periode.rentang})',
        style: g.teks(9),
      ),
      pw.Text('Unit: ${laporan.unitTampil}', style: g.teks(9)),
      pw.SizedBox(height: 10),
    ],
  ),
);

/// Kotak-kotak angka ringkasan di bawah judul.
pw.Widget _ringkasan(_Gaya g, List<(String, String)> isi) => pw.Row(
  children: [
    for (final (label, nilai) in isi)
      pw.Expanded(
        child: pw.Container(
          margin: const pw.EdgeInsets.symmetric(horizontal: 3),
          padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 6),
          decoration: pw.BoxDecoration(
            color: _zebra,
            borderRadius: pw.BorderRadius.circular(6),
            border: pw.Border.all(color: _garis, width: 0.6),
          ),
          child: pw.Column(
            children: [
              pw.Text(nilai, style: g.tebal(12, _navy)),
              pw.Text(
                label,
                style: g.teks(7.5, _abu),
                textAlign: pw.TextAlign.center,
              ),
            ],
          ),
        ),
      ),
  ],
);

/// Tabel dengan judul kolom yang diulang di setiap halaman.
pw.Widget _tabel(
  _Gaya g, {
  required List<String> judul,
  required List<List<String>> baris,
  required Map<int, pw.TableColumnWidth> lebar,
  Set<int> rataTengah = const {},
  List<String>? barisTotal,
}) {
  pw.Widget sel(String teks, pw.TextStyle gaya, int kolom) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3.5),
    child: pw.Text(
      teks,
      style: gaya,
      textAlign: rataTengah.contains(kolom)
          ? pw.TextAlign.center
          : pw.TextAlign.left,
    ),
  );

  return pw.Table(
    columnWidths: lebar,
    border: const pw.TableBorder(
      top: pw.BorderSide(color: _garis, width: 0.6),
      bottom: pw.BorderSide(color: _garis, width: 0.6),
      left: pw.BorderSide(color: _garis, width: 0.6),
      right: pw.BorderSide(color: _garis, width: 0.6),
      horizontalInside: pw.BorderSide(color: _garis, width: 0.4),
      verticalInside: pw.BorderSide(color: _garis, width: 0.4),
    ),
    defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
    children: [
      pw.TableRow(
        repeat: true,
        decoration: const pw.BoxDecoration(color: _navy),
        children: [
          for (var i = 0; i < judul.length; i++)
            sel(judul[i], g.sedang(8, PdfColors.white), i),
        ],
      ),
      for (var r = 0; r < baris.length; r++)
        pw.TableRow(
          decoration: r.isOdd ? const pw.BoxDecoration(color: _zebra) : null,
          children: [
            for (var i = 0; i < baris[r].length; i++)
              sel(baris[r][i], g.teks(8), i),
          ],
        ),
      if (barisTotal != null)
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: _total),
          children: [
            for (var i = 0; i < barisTotal.length; i++)
              sel(barisTotal[i], g.tebal(8, _navy), i),
          ],
        ),
    ],
  );
}

pw.Widget _kosong(_Gaya g, String teks) => pw.Container(
  width: double.infinity,
  padding: const pw.EdgeInsets.all(16),
  decoration: pw.BoxDecoration(
    border: pw.Border.all(color: _garis, width: 0.6),
  ),
  child: pw.Text(teks, style: g.teks(9, _abu), textAlign: pw.TextAlign.center),
);

pw.Widget _subjudul(_Gaya g, String teks) => pw.Padding(
  padding: const pw.EdgeInsets.only(top: 12, bottom: 6),
  child: pw.Text(teks, style: g.tebal(10, _navy)),
);

pw.Widget _keterangan(_Gaya g, List<String> butir) => pw.Padding(
  padding: const pw.EdgeInsets.only(top: 8),
  child: pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Text('Keterangan:', style: g.sedang(8, _abu)),
      for (final b in butir) pw.Text('• $b', style: g.teks(7.5, _abu)),
    ],
  ),
);

/// Tanda tangan: "Mengetahui, Kepala Sekolah" (kiri) dan pembuat laporan
/// (kanan).
pw.Widget _tandaTangan(_Gaya g, LaporanDasar laporan) {
  final kota = kotaDariAlamat(laporan.yayasan.alamat);
  final tanggal = DateFormat('d MMMM yyyy', 'id_ID').format(laporan.dibuatPada);
  pw.Widget blok(String atas, String jabatan, String nama) => pw.SizedBox(
    width: 200,
    child: pw.Column(
      children: [
        pw.Text(atas, style: g.teks(9)),
        pw.Text(jabatan, style: g.teks(9)),
        pw.SizedBox(height: 38),
        pw.Text(nama, style: g.tebal(9)),
      ],
    ),
  );
  return pw.Padding(
    padding: const pw.EdgeInsets.only(top: 10),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        blok(
          'Mengetahui,',
          'Kepala Sekolah',
          '( ................................ )',
        ),
        blok(
          kota == null ? tanggal : '$kota, $tanggal',
          'Admin Kepegawaian',
          laporan.dibuatOleh,
        ),
      ],
    ),
  );
}

pw.Widget _kaki(_Gaya g, pw.Context konteks, LaporanDasar laporan) {
  final waktu = DateFormat(
    'dd/MM/yyyy HH.mm',
    'id_ID',
  ).format(laporan.dibuatPada);
  return pw.Container(
    margin: const pw.EdgeInsets.only(top: 8),
    padding: const pw.EdgeInsets.only(top: 4),
    decoration: const pw.BoxDecoration(
      border: pw.Border(top: pw.BorderSide(color: _garis, width: 0.6)),
    ),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(
          'Dicetak dari Sistem Informasi Kepegawaian Guru • $waktu WIB',
          style: g.teks(7, _abu),
        ),
        pw.Text(
          'Halaman ${konteks.pageNumber} dari ${konteks.pagesCount}',
          style: g.teks(7, _abu),
        ),
      ],
    ),
  );
}

pw.MultiPage _halaman(
  _Gaya g,
  LaporanDasar laporan,
  List<pw.Widget> Function(pw.Context) isi,
) => pw.MultiPage(
  pageFormat: PdfPageFormat.a4.landscape,
  margin: const pw.EdgeInsets.fromLTRB(32, 26, 32, 22),
  footer: (konteks) => _kaki(g, konteks, laporan),
  build: isi,
);

// ============================ Laporan kehadiran ===========================

/// PDF rekap kehadiran guru (A4 mendatar).
Future<Uint8List> buatPdfKehadiran(
  LaporanKehadiran laporan,
  AsetLaporan aset,
) async {
  final g = _Gaya(aset);
  final t = laporan.total;
  final doc = _dokumen(aset, 'Laporan Rekap Kehadiran Guru');

  List<String> kolom(RekapKehadiranGuru r) => [
    '${r.hariMengajar}',
    '${r.mapelWajib}',
    '${r.hadir}',
    '${r.terlambat}',
    '${r.izin}',
    '${r.sakit}',
    '${r.cuti}',
    '${r.tidakHadir}',
    durasiSingkat(r.menitMengajar),
    persenTampil(r.persenHadir),
  ];

  doc.addPage(
    _halaman(
      g,
      laporan,
      (_) => [
        _kop(g, laporan),
        _judul(g, 'LAPORAN REKAP KEHADIRAN GURU', laporan),
        _ringkasan(g, [
          ('Jumlah guru', '${laporan.guru.length}'),
          ('Mapel wajib diabsen', '${t.mapelWajib}'),
          ('Diabsen (hadir + terlambat)', '${t.diabsen}'),
          ('Izin / sakit / cuti (mapel)', '${t.izinSakitCuti}'),
          ('Tidak hadir (mapel)', '${t.tidakHadir}'),
          ('Persentase kehadiran', persenTampil(t.persenHadir)),
        ]),
        pw.SizedBox(height: 12),
        if (laporan.guru.isEmpty)
          _kosong(g, 'Tidak ada data guru pada periode & unit ini.')
        else
          _tabel(
            g,
            judul: const [
              'No',
              'Nama Guru / NIY',
              'Unit',
              'Hari',
              'Mapel Wajib',
              'Hadir',
              'Terlambat',
              'Izin',
              'Sakit',
              'Cuti',
              'Tidak Hadir',
              'Jam Mengajar',
              'Kehadiran',
            ],
            lebar: const {
              0: pw.FixedColumnWidth(24),
              1: pw.FlexColumnWidth(4),
              2: pw.FixedColumnWidth(32),
              3: pw.FixedColumnWidth(34),
              4: pw.FixedColumnWidth(46),
              5: pw.FixedColumnWidth(38),
              6: pw.FixedColumnWidth(58),
              7: pw.FixedColumnWidth(32),
              8: pw.FixedColumnWidth(34),
              9: pw.FixedColumnWidth(32),
              10: pw.FixedColumnWidth(46),
              11: pw.FixedColumnWidth(62),
              12: pw.FixedColumnWidth(56),
            },
            rataTengah: const {0, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12},
            baris: [
              for (var i = 0; i < laporan.guru.length; i++)
                [
                  '${i + 1}',
                  '${laporan.guru[i].namaTampil}\nNIY ${laporan.guru[i].nomorInduk}'
                      '${laporan.guru[i].aktif ? '' : ' (nonaktif)'}',
                  laporan.guru[i].unit ?? '-',
                  ...kolom(laporan.guru[i]),
                ],
            ],
            barisTotal: ['', 'TOTAL', '', ...kolom(t)],
          ),
        // Keterangan & tanda tangan selalu satu halaman (tidak terpisah)
        pw.Inseparable(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              _keterangan(g, [
                'Dihitung per mata pelajaran sesuai jadwal mengajar mingguan; hari '
                    'Minggu dan hari libur tidak dihitung.',
                'Mapel wajib = hadir + terlambat + tidak hadir. Izin, sakit, dan '
                    'cuti (yang disetujui) tidak mengurangi persentase kehadiran.',
                'Terlambat = absen lebih dari ${laporan.toleransiMenit} menit '
                    'setelah jam mulai mapel. Tidak hadir = tidak absen atau '
                    'ditandai alpa oleh admin.',
                'Jam mengajar = total durasi mapel yang diabsen '
                    '(j = jam, m = menit).',
                'Mapel yang belum selesai (hari ini / tanggal mendatang) belum '
                    'ikut dihitung. Rincian per mapel tersedia di laporan Excel.',
              ]),
              _tandaTangan(g, laporan),
            ],
          ),
        ),
      ],
    ),
  );
  return doc.save();
}

// ============================== Laporan cuti ==============================

/// PDF laporan cuti / izin / sakit (A4 mendatar).
Future<Uint8List> buatPdfCuti(LaporanCuti laporan, AsetLaporan aset) async {
  final g = _Gaya(aset);
  final doc = _dokumen(aset, 'Laporan Cuti, Izin, dan Sakit Guru');
  final tgl = DateFormat('d MMM yyyy', 'id_ID');

  String tanggal(PengajuanCuti c) => c.satuHari
      ? tgl.format(c.tanggalMulai)
      : '${tgl.format(c.tanggalMulai)} – ${tgl.format(c.tanggalSelesai)}';

  String proses(PengajuanCuti c) {
    if (c.status == StatusCuti.menunggu) return 'Belum diproses';
    final catatan = c.catatanAdmin == null || c.catatanAdmin!.isEmpty
        ? ''
        : '\n"${c.catatanAdmin}"';
    return '${c.diprosesOleh ?? '-'}$catatan';
  }

  doc.addPage(
    _halaman(
      g,
      laporan,
      (_) => [
        _kop(g, laporan),
        _judul(g, 'LAPORAN CUTI, IZIN, DAN SAKIT GURU', laporan),
        _ringkasan(g, [
          ('Pengajuan', '${laporan.jumlahSemua}'),
          ('Disetujui', '${laporan.jumlahDisetujui}'),
          ('Menunggu', '${laporan.jumlahMenunggu}'),
          ('Ditolak', '${laporan.jumlahDitolak}'),
          ('Hari cuti disetujui', '${laporan.totalHariCuti}'),
          ('Hari izin disetujui', '${laporan.totalHariIzin}'),
          ('Hari sakit disetujui', '${laporan.totalHariSakit}'),
          ('Hari ditandai admin*', '${laporan.totalHariDitandai}'),
        ]),
        _subjudul(g, 'A. Ringkasan per Guru'),
        if (laporan.guru.isEmpty)
          _kosong(g, 'Tidak ada guru pada unit ini.')
        else
          _tabel(
            g,
            judul: [
              'No',
              'Nama Guru / NIY',
              'Unit',
              'Cuti (hari)',
              'Izin (hari)',
              'Sakit (hari)',
              'Pengajuan',
              'Kuota Cuti ${laporan.tahunKuota}',
              'Terpakai',
              'Sisa',
              'Ditandai Admin* (hari)',
            ],
            lebar: const {
              0: pw.FixedColumnWidth(24),
              1: pw.FlexColumnWidth(4),
              2: pw.FixedColumnWidth(34),
              3: pw.FixedColumnWidth(52),
              4: pw.FixedColumnWidth(52),
              5: pw.FixedColumnWidth(54),
              6: pw.FixedColumnWidth(54),
              7: pw.FixedColumnWidth(72),
              8: pw.FixedColumnWidth(52),
              9: pw.FixedColumnWidth(40),
              10: pw.FixedColumnWidth(78),
            },
            rataTengah: const {0, 2, 3, 4, 5, 6, 7, 8, 9, 10},
            baris: [
              for (var i = 0; i < laporan.guru.length; i++)
                [
                  '${i + 1}',
                  '${laporan.guru[i].namaTampil}\nNIY ${laporan.guru[i].nomorInduk}',
                  laporan.guru[i].unit ?? '-',
                  '${laporan.guru[i].hariCuti}',
                  '${laporan.guru[i].hariIzin}',
                  '${laporan.guru[i].hariSakit}',
                  '${laporan.guru[i].jumlahPengajuan}',
                  '${laporan.guru[i].kuota?.kuota ?? '-'}',
                  '${laporan.guru[i].kuota?.terpakai ?? '-'}',
                  '${laporan.guru[i].kuota?.sisa ?? '-'}',
                  _rincianTanda(laporan.guru[i]),
                ],
            ],
            barisTotal: [
              '',
              'TOTAL',
              '',
              '${laporan.totalHariCuti}',
              '${laporan.totalHariIzin}',
              '${laporan.totalHariSakit}',
              '${laporan.jumlahSemua}',
              '',
              '',
              '',
              '${laporan.totalHariDitandai}',
            ],
          ),
        _subjudul(g, 'B. Daftar Pengajuan'),
        if (laporan.pengajuan.isEmpty)
          _kosong(
            g,
            'Tidak ada pengajuan cuti / izin / sakit pada periode ini.',
          )
        else
          _tabel(
            g,
            judul: const [
              'No',
              'Guru',
              'Jenis',
              'Tanggal',
              'Hari',
              'Alasan',
              'Status',
              'Diproses oleh / Catatan',
            ],
            lebar: const {
              0: pw.FixedColumnWidth(24),
              1: pw.FlexColumnWidth(2.6),
              2: pw.FixedColumnWidth(38),
              3: pw.FixedColumnWidth(110),
              4: pw.FixedColumnWidth(30),
              5: pw.FlexColumnWidth(3.4),
              6: pw.FixedColumnWidth(52),
              7: pw.FlexColumnWidth(2.6),
            },
            rataTengah: const {0, 2, 4, 6},
            baris: [
              for (var i = 0; i < laporan.pengajuan.length; i++)
                () {
                  final c = laporan.pengajuan[i].cuti;
                  return [
                    '${i + 1}',
                    '${c.guru?.namaTampil ?? '-'}\nNIY ${c.guru?.nomorInduk ?? '-'}',
                    c.jenis.label,
                    tanggal(c),
                    '${c.jumlahHari}',
                    c.alasan,
                    c.status.label,
                    proses(c),
                  ];
                }(),
            ],
          ),
        _subjudul(g, 'C. Ditandai Admin tanpa Pengajuan*'),
        if (laporan.ditandaiAdmin.isEmpty)
          _kosong(
            g,
            'Tidak ada izin / sakit / cuti yang ditandai admin tanpa '
            'pengajuan pada periode ini.',
          )
        else
          _tabel(
            g,
            judul: const [
              'No',
              'Guru',
              'Tanggal',
              'Status',
              'Mapel yang ditandai',
              'Keterangan',
              'Ditandai oleh',
            ],
            lebar: const {
              0: pw.FixedColumnWidth(24),
              1: pw.FlexColumnWidth(2.6),
              2: pw.FixedColumnWidth(78),
              3: pw.FixedColumnWidth(48),
              4: pw.FlexColumnWidth(3.2),
              5: pw.FlexColumnWidth(3),
              6: pw.FlexColumnWidth(1.8),
            },
            rataTengah: const {0, 3},
            baris: [
              for (final (i, t) in kelompokTandaAdmin(
                laporan.ditandaiAdmin,
              ).indexed)
                [
                  '${i + 1}',
                  '${t.namaTampil}\nNIY ${t.nomorInduk}',
                  tgl.format(t.tanggal),
                  t.status,
                  t.mapel,
                  t.keterangan ?? '-',
                  t.ditandaiOleh ?? '-',
                ],
            ],
          ),
        // Keterangan & tanda tangan selalu satu halaman (tidak terpisah)
        pw.Inseparable(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              _keterangan(g, [
                'Hari = hari kerja (Minggu & hari libur tidak dihitung). Ringkasan '
                    'per guru hanya menghitung hari yang DISETUJUI dan berada di '
                    'dalam periode laporan.',
                'Cuti memotong kuota cuti tahunan; izin & sakit tidak. Kuota '
                    'dihitung per tahun ${laporan.tahunKuota} (sisa sudah dikurangi '
                    'pengajuan cuti yang masih menunggu).',
                '*Ditandai admin = hari ketika admin menandai izin/sakit/cuti '
                    'di Monitoring Absensi TANPA pengajuan yang disetujui. Hanya '
                    'informasi untuk ditindaklanjuti (mis. pengajuan susulan / '
                    'surat dokter): tidak memotong kuota dan tidak termasuk hari '
                    'resmi di atas.',
              ]),
              _tandaTangan(g, laporan),
            ],
          ),
        ),
      ],
    ),
  );
  return doc.save();
}

/// "2 (S 2)" / "3 (I 1, S 2)": total hari ditandai admin + rincian per jenis.
String _rincianTanda(RingkasanCutiGuru g) {
  if (g.hariDitandai == 0) return '0';
  final rincian = [
    if (g.ditandaiIzin > 0) 'I ${g.ditandaiIzin}',
    if (g.ditandaiSakit > 0) 'S ${g.ditandaiSakit}',
    if (g.ditandaiCuti > 0) 'C ${g.ditandaiCuti}',
  ].join(', ');
  return '${g.hariDitandai} ($rincian)';
}

/// Tanda admin dikelompokkan per guru per tanggal (satu baris per hari).
class TandaAdminPerHari {
  const TandaAdminPerHari({
    required this.tanggal,
    required this.nomorInduk,
    required this.namaTampil,
    required this.status,
    required this.mapel,
    this.keterangan,
    this.ditandaiOleh,
  });

  final DateTime tanggal;
  final String nomorInduk;
  final String namaTampil;

  /// "Sakit" atau gabungan, mis. "Izin, Sakit".
  final String status;

  /// "07.30 Bahasa Indonesia (3B); 09.30 Matematika (3B)"
  final String mapel;
  final String? keterangan;
  final String? ditandaiOleh;
}

List<TandaAdminPerHari> kelompokTandaAdmin(List<TandaAdminLaporan> daftar) {
  final kelompok = <String, List<TandaAdminLaporan>>{};
  for (final t in daftar) {
    final kunci = '${t.nomorInduk}|${t.tanggal.toIso8601String()}';
    kelompok.putIfAbsent(kunci, () => []).add(t);
  }
  return [
    for (final isi in kelompok.values)
      TandaAdminPerHari(
        tanggal: isi.first.tanggal,
        nomorInduk: isi.first.nomorInduk,
        namaTampil: isi.first.namaTampil,
        status: {for (final t in isi) t.statusTampil}.join(', '),
        mapel: isi
            .map(
              (t) =>
                  '${t.jamMulai.replaceAll(':', '.')} ${t.mataPelajaran} '
                  '(${t.kelas})',
            )
            .join('; '),
        keterangan: isi
            .map((t) => t.keterangan)
            .firstWhere((k) => k != null && k.isNotEmpty, orElse: () => null),
        ditandaiOleh: isi.first.ditandaiOleh,
      ),
  ];
}
