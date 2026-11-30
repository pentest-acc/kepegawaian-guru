import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:intl/date_symbol_data_local.dart';
import 'package:kepegawaian_guru/config/app_theme.dart';
import 'package:kepegawaian_guru/models/pengguna.dart';
import 'package:kepegawaian_guru/screens/admin/dashboard_admin_screen.dart';
import 'package:kepegawaian_guru/screens/admin/laporan_screen.dart';
import 'package:kepegawaian_guru/services/penyimpan_berkas.dart';
import 'package:kepegawaian_guru/utils/laporan_pdf.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';

Widget bungkus(Widget halaman) =>
    MaterialApp(theme: AppTheme.terang, home: halaman);

DateTime sekarangUji() => DateTime(2026, 11, 26, 11, 5);

class ServerLaporanPalsu {
  final List<Uri> diminta = [];
  bool gagal = false;

  Future<http.Response> tangani(http.Request r) async {
    diminta.add(r.url);
    if (gagal) return responJson(500, false, 'Server sedang bermasalah.');
    final path = r.url.path;
    if (path.endsWith('admin/laporan/kehadiran.php')) {
      return responJson(
        200,
        true,
        'ok',
        jsonLaporanKehadiranContoh(unit: r.url.queryParameters['unit']),
      );
    }
    if (path.endsWith('admin/laporan/cuti.php')) {
      return responJson(200, true, 'ok', {
        ...jsonLaporanCutiContoh(),
        'unit': r.url.queryParameters['unit'],
      });
    }
    if (path.endsWith('admin/dashboard.php')) {
      return responJson(200, true, 'ok', jsonDashboardContoh());
    }
    return responJson(404, false, 'tidak dikenal');
  }
}

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));
  setUp(() => SharedPreferences.setMockInitialValues({}));

  void layarHp(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  Future<(ServerLaporanPalsu, PenyimpanBerkasPalsu)> buka(
    WidgetTester tester,
  ) async {
    layarHp(tester);
    final server = ServerLaporanPalsu();
    final penyimpan = PenyimpanBerkasPalsu();
    await tester.pumpWidget(
      bungkus(
        LaporanScreen(
          laporanService: buatLaporanPalsu(server.tangani),
          penyimpanBerkas: penyimpan,
          sekarang: sekarangUji,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (server, penyimpan);
  }

  testWidgets('pratinjau kehadiran bulan ini, ganti semester & unit', (
    tester,
  ) async {
    final (server, _) = await buka(tester);

    expect(server.diminta.single.queryParameters, {
      'dari': '2026-11-01',
      'sampai': '2026-11-30',
    });
    expect(find.text('November 2026'), findsOneWidget);
    expect(find.text('Guru Contoh, S.Pd.'), findsOneWidget);
    expect(find.text('91,7%'), findsOneWidget);
    expect(
      find.text('Hadir 20 • Terlambat 2 • Izin/Sakit/Cuti 1 • Tidak hadir 2'),
      findsOneWidget,
    );
    // Bulan depan belum bisa dipilih
    final maju = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.chevron_right_rounded),
    );
    expect(maju.onPressed, isNull);

    await tester.tap(find.byTooltip('Periode sebelumnya'));
    await tester.pumpAndSettle();
    expect(find.text('Oktober 2026'), findsOneWidget);
    expect(server.diminta.last.queryParameters['dari'], '2026-10-01');

    await tester.tap(find.text('Per Semester'));
    await tester.pumpAndSettle();
    expect(find.text('Semester Ganjil 2026/2027'), findsOneWidget);
    expect(server.diminta.last.queryParameters, {
      'dari': '2026-07-01',
      'sampai': '2026-12-31',
    });

    await tester.ensureVisible(find.text('SD'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('SD'));
    await tester.pumpAndSettle();
    expect(server.diminta.last.queryParameters['unit'], 'SD');
  });

  testWidgets('laporan cuti menampilkan ringkasan & daftar pengajuan', (
    tester,
  ) async {
    final (server, _) = await buka(tester);
    await tester.tap(find.text('Cuti, Izin & Sakit'));
    await tester.pumpAndSettle();

    expect(server.diminta.last.path, endsWith('admin/laporan/cuti.php'));
    expect(find.text('Hari disetujui per guru'), findsOneWidget);
    expect(find.byKey(const Key('info-ditandai-admin')), findsOneWidget);
    expect(
      find.textContaining('Ditandai admin tanpa pengajuan: 1 hari'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text('Daftar pengajuan'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Daftar pengajuan'), findsOneWidget);
    expect(find.textContaining('Izin'), findsWidgets);
  });

  testWidgets('unduh PDF & Excel', (tester) async {
    // Font & logo dibaca dari file (butuh waktu nyata), jadi dimuat dulu
    final aset = (await tester.runAsync(AsetLaporan.muat))!;
    layarHp(tester);
    final server = ServerLaporanPalsu();
    final penyimpan = PenyimpanBerkasPalsu();
    await tester.pumpWidget(
      bungkus(
        LaporanScreen(
          laporanService: buatLaporanPalsu(server.tangani),
          penyimpanBerkas: penyimpan,
          muatAset: () async => aset,
          sekarang: sekarangUji,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('tombol-excel')));
    await tester.pumpAndSettle();
    expect(penyimpan.tersimpan, hasLength(1));
    final (excel, namaExcel, mimeExcelDipakai) = penyimpan.tersimpan.last;
    expect(namaExcel, 'laporan-kehadiran-guru_2026-11_semua-unit.xlsx');
    expect(mimeExcelDipakai, mimeExcel);
    expect(excel.take(2), [0x50, 0x4B]); // file .xlsx = arsip ZIP ("PK")
    expect(
      find.text('laporan-kehadiran-guru_2026-11_semua-unit.xlsx diunduh.'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('tombol-pdf')));
    await tester.pumpAndSettle();
    expect(penyimpan.tersimpan, hasLength(2));
    final (pdf, namaPdf, mimePdfDipakai) = penyimpan.tersimpan.last;
    expect(namaPdf, 'laporan-kehadiran-guru_2026-11_semua-unit.pdf');
    expect(mimePdfDipakai, mimePdf);
    expect(String.fromCharCodes(pdf.take(5)), '%PDF-');
  });

  testWidgets('gagal memuat: tombol unduh nonaktif & bisa coba lagi', (
    tester,
  ) async {
    layarHp(tester);
    final server = ServerLaporanPalsu()..gagal = true;
    await tester.pumpWidget(
      bungkus(
        LaporanScreen(
          laporanService: buatLaporanPalsu(server.tangani),
          penyimpanBerkas: PenyimpanBerkasPalsu(),
          sekarang: sekarangUji,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Server sedang bermasalah.'), findsOneWidget);
    final pdf = tester.widget<ButtonStyleButton>(
      find.byKey(const Key('tombol-pdf')),
    );
    expect(pdf.onPressed, isNull);

    server.gagal = false;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Guru Contoh, S.Pd.'), findsOneWidget);
  });

  testWidgets('menu Laporan di Dashboard membuka halaman Laporan', (
    tester,
  ) async {
    layarHp(tester);
    final server = ServerLaporanPalsu();
    await tester.pumpWidget(
      bungkus(
        DashboardAdminScreen(
          pengguna: Pengguna.fromJson(jsonAdminContoh),
          dashboardService: buatDashboardPalsu(server.tangani),
          laporanService: buatLaporanPalsu(server.tangani),
          penyimpanBerkas: PenyimpanBerkasPalsu(),
          profilService: buatProfilPalsu(server.tangani),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final menu = find.text('Laporan');
    await tester.scrollUntilVisible(
      menu,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(menu);
    await tester.pumpAndSettle();
    expect(find.text('PDF & Excel'), findsOneWidget);
    await tester.tap(menu);
    await tester.pumpAndSettle();
    expect(find.text('Pratinjau laporan'), findsOneWidget);
  });
}
