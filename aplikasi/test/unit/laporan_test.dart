import 'package:excel/excel.dart' as xl;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:intl/date_symbol_data_local.dart';
import 'package:kepegawaian_guru/models/laporan.dart';
import 'package:kepegawaian_guru/utils/laporan_excel.dart';
import 'package:kepegawaian_guru/utils/laporan_pdf.dart';
import 'package:kepegawaian_guru/utils/tahun_ajaran.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => initializeDateFormatting('id_ID'));
  setUp(() => SharedPreferences.setMockInitialValues({}));

  late final november = PeriodeLaporan.bulan(DateTime(2026, 11, 26));

  group('Periode laporan', () {
    test('per bulan: tanggal 1 sampai akhir bulan', () {
      expect(november.dari, DateTime(2026, 11));
      expect(november.sampai, DateTime(2026, 11, 30));
      expect(november.label, 'November 2026');
      expect(november.rentang, '1 November 2026 – 30 November 2026');
      expect(november.dariApi, '2026-11-01');
      expect(november.sampaiApi, '2026-11-30');
      expect(november.kodeFile, '2026-11');

      final des = november.geser(1);
      expect(des.label, 'Desember 2026');
      expect(des.geser(1).label, 'Januari 2027');
      expect(PeriodeLaporan.bulan(DateTime(2027, 2)).sampai.day, 28);
    });

    test('per semester: Ganjil Juli–Desember, Genap Januari–Juni', () {
      final ganjil = PeriodeLaporan.semester(
        const TahunAjaran(2026),
        ganjil: true,
      );
      expect(ganjil.dari, DateTime(2026, 7));
      expect(ganjil.sampai, DateTime(2026, 12, 31));
      expect(ganjil.label, 'Semester Ganjil 2026/2027');
      expect(ganjil.kodeFile, '2026-2027-ganjil');

      final genap = ganjil.geser(1);
      expect(genap.label, 'Semester Genap 2026/2027');
      expect(genap.dari, DateTime(2027, 1));
      expect(genap.sampai, DateTime(2027, 6, 30));
      expect(genap.geser(1).label, 'Semester Ganjil 2027/2028');
      expect(ganjil.geser(-1).label, 'Semester Genap 2025/2026');
      expect(ganjil.geser(-2).label, 'Semester Ganjil 2025/2026');

      // Semester berjalan dari tanggal hari ini
      expect(
        PeriodeLaporan.berjalan(
          JenisPeriode.semester,
          DateTime(2027, 3, 5),
        ).label,
        'Semester Genap 2026/2027',
      );
    });
  });

  group('Format laporan', () {
    test('nama file, persen, durasi, kota', () {
      expect(
        namaFileLaporan('kehadiran-guru', november, null, 'pdf'),
        'laporan-kehadiran-guru_2026-11_semua-unit.pdf',
      );
      expect(
        namaFileLaporan('cuti-izin-sakit', november, 'SD', 'xlsx'),
        'laporan-cuti-izin-sakit_2026-11_unit-sd.xlsx',
      );
      expect(persenTampil(80.6), '80,6%');
      expect(persenTampil(100), '100,0%');
      expect(persenTampil(null), '-');
      expect(durasiSingkat(2140), '35 j 40 m');
      expect(durasiSingkat(120), '2 j');
      expect(durasiSingkat(45), '45 m');
      expect(
        kotaDariAlamat('PUP Sektor V Blok O2, Kec. Babelan, Kab. Bekasi'),
        'Bekasi',
      );
      expect(kotaDariAlamat('Jl. Merdeka 1, Kota Bandung'), 'Bandung');
      expect(kotaDariAlamat(null), isNull);
    });
  });

  group('LaporanService', () {
    test('kehadiran: periode & unit dikirim, data dibaca', () async {
      final diminta = <Uri>[];
      final service = buatLaporanPalsu((http.Request r) async {
        diminta.add(r.url);
        return responJson(
          200,
          true,
          'ok',
          jsonLaporanKehadiranContoh(unit: 'SD'),
        );
      });
      final data = await service.kehadiran(november, unit: 'SD');
      expect(diminta.single.path, endsWith('admin/laporan/kehadiran.php'));
      expect(diminta.single.queryParameters, {
        'dari': '2026-11-01',
        'sampai': '2026-11-30',
        'unit': 'SD',
      });
      expect(data.unit, 'SD');
      expect(data.unitTampil, 'SD');
      expect(data.guru, hasLength(2));
      final g = data.guru.first;
      expect(g.namaTampil, 'Guru Contoh, S.Pd.');
      expect(g.mapelWajib, 24);
      expect(g.diabsen, 22);
      expect(g.persenHadir, 91.7);
      expect(data.total.tidakHadir, 7);
      expect(data.detail.first.statusTampil, 'Terlambat');
      expect(data.detail.last.statusTampil, 'Tidak absen');
      expect(data.yayasan.nama, 'Yayasan Tiara Harapan Jaya');
    });

    test('cuti: semua unit tanpa parameter unit', () async {
      final diminta = <Uri>[];
      final service = buatLaporanPalsu((http.Request r) async {
        diminta.add(r.url);
        return responJson(200, true, 'ok', jsonLaporanCutiContoh());
      });
      final data = await service.cuti(november);
      expect(diminta.single.path, endsWith('admin/laporan/cuti.php'));
      expect(diminta.single.queryParameters.containsKey('unit'), isFalse);
      expect(data.unitTampil, 'Semua unit (KB, TK, SD)');
      expect(data.jumlahSemua, 2);
      expect(data.jumlahDisetujui, 1);
      expect(data.pengajuan.first.cuti.guru!.namaTampil, isNotEmpty);
      expect(data.pengajuan.first.hariDalamPeriode, 1);
      expect(data.totalHariIzin, 1);
      expect(data.guru.single.kuota!.sisa, 7);
      // Ditandai admin tanpa pengajuan: terpisah dari hari resmi
      expect(data.guru.single.hariSakit, 0);
      expect(data.guru.single.ditandaiSakit, 1);
      expect(data.guru.single.hariDitandai, 1);
      expect(data.totalHariDitandai, 1);
      expect(data.ditandaiAdmin, hasLength(2));
      expect(data.ditandaiAdmin.first.statusTampil, 'Sakit');
      expect(data.ditandaiAdmin.first.ditandaiOleh, 'Admin Yayasan');
    });

    test('tanda admin dikelompokkan per guru per hari', () {
      final data = LaporanCuti.fromJson(jsonLaporanCutiContoh(), november);
      final hari = kelompokTandaAdmin(data.ditandaiAdmin);
      expect(hari, hasLength(1));
      expect(hari.single.status, 'Sakit');
      expect(hari.single.mapel, '07.30 Matematika (3A); 09.30 Matematika (3A)');
      expect(hari.single.keterangan, 'Sakit, kabar dari wali kelas');
    });
  });

  group('File laporan', () {
    late final kehadiran = LaporanKehadiran.fromJson(
      jsonLaporanKehadiranContoh(),
      november,
    );
    late final cuti = LaporanCuti.fromJson(jsonLaporanCutiContoh(), november);

    test('PDF kehadiran & cuti terbentuk', () async {
      final aset = await AsetLaporan.muat();
      expect(aset.logo, isNotNull);
      for (final pdf in [
        await buatPdfKehadiran(kehadiran, aset),
        await buatPdfCuti(cuti, aset),
      ]) {
        expect(String.fromCharCodes(pdf.take(5)), '%PDF-');
        expect(pdf.length, greaterThan(10000));
      }
    });

    test('Excel kehadiran: 2 lembar, angka tersimpan sebagai angka', () {
      final buku = xl.Excel.decodeBytes(buatExcelKehadiran(kehadiran));
      expect(buku.tables.keys, ['Rekap Kehadiran', 'Detail Absensi']);

      final rekap = buku.tables['Rekap Kehadiran']!;
      final kepala = rekap.rows.indexWhere(
        (r) => r.isNotEmpty && r.first?.value == xl.TextCellValue('No'),
      );
      expect(kepala, greaterThan(0));
      final baris = rekap.rows[kepala + 1];
      expect(baris[2]?.value, xl.TextCellValue('Guru Contoh, S.Pd.'));
      expect(baris[7]?.value, xl.IntCellValue(24)); // mapel wajib
      expect(baris[17]?.value, xl.DoubleCellValue(91.7)); // persen

      final detail = buku.tables['Detail Absensi']!;
      expect(
        detail.rows.any(
          (r) => r.length > 9 && r[9]?.value == xl.TextCellValue('Terlambat'),
        ),
        isTrue,
      );
    });

    test('Excel cuti: ringkasan per guru & daftar pengajuan', () {
      final buku = xl.Excel.decodeBytes(buatExcelCuti(cuti));
      expect(buku.tables.keys, [
        'Ringkasan per Guru',
        'Daftar Pengajuan',
        'Ditandai Admin',
      ]);
      final tanda = buku.tables['Ditandai Admin']!;
      expect(
        tanda.rows
            .where(
              (r) => r.length > 8 && r[8]?.value == xl.TextCellValue('Sakit'),
            )
            .length,
        2,
      );
      final ringkasan = buku.tables['Ringkasan per Guru']!;
      final kepala = ringkasan.rows.firstWhere(
        (r) => r.isNotEmpty && r.first?.value == xl.TextCellValue('No'),
      );
      expect(
        kepala.last?.value,
        xl.TextCellValue('Ditandai Admin: Total Hari*'),
      );
      final daftar = buku.tables['Daftar Pengajuan']!;
      expect(
        daftar.rows.any(
          (r) =>
              r.length > 9 &&
              r[9]?.value ==
                  xl.TextCellValue(
                    'Mengantar orang tua kontrol ke rumah sakit.',
                  ),
        ),
        isTrue,
      );
    });
  });
}
