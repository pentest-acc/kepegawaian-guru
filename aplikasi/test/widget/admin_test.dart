import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:intl/date_symbol_data_local.dart';
import 'package:kepegawaian_guru/config/app_theme.dart';
import 'package:kepegawaian_guru/models/info_kegiatan.dart';
import 'package:kepegawaian_guru/models/pengguna.dart';
import 'package:kepegawaian_guru/screens/admin/dashboard_admin_screen.dart';
import 'package:kepegawaian_guru/screens/admin/data_guru_screen.dart';
import 'package:kepegawaian_guru/screens/admin/form_info_screen.dart';
import 'package:kepegawaian_guru/screens/admin/kelola_info_screen.dart';
import 'package:kepegawaian_guru/widgets/input_field.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';

Widget bungkus(Widget halaman) =>
    MaterialApp(theme: AppTheme.terang, home: halaman);

/// Hari ini menurut pengujian: Senin, 23 November 2026 pukul 10.00.
DateTime sekarangUji() => DateTime(2026, 11, 23, 10);

/// Server palsu untuk API admin (dashboard, info, guru) + riwayat absen.
class ServerAdminPalsu {
  final List<http.Request> permintaan = [];

  Map<String, dynamic> dashboard = jsonDashboardContoh(cutiMenunggu: 2);

  List<Map<String, dynamic>> info = [
    jsonInfoAdminContoh(jumlahPenting: 3, berlampiran: true),
    jsonInfoAdminContoh(
      id: 2,
      judul: 'Libur Semester Ganjil',
      tanggal: '2026-12-21',
      jam: null,
      status: 'draf',
      hapusOtomatis: false,
    ),
  ];
  int baruDihapus = 0;

  List<Map<String, dynamic>> guru = [
    jsonGuruAdminContoh(),
    jsonGuruAdminContoh(
      id: 4,
      nama: 'Ahmad Fauzi',
      gelar: 'S.Pd.I.',
      niy: '12345678912',
      email: 'ahmad@contoh.test',
      status: 'nonaktif',
      jumlahJadwal: 4,
    ),
  ];

  /// Isian multipart terakhir yang dikirim ke admin/info/simpan.php.
  String isiSimpanInfo = '';

  List<http.Request> ke(String akhiran) =>
      permintaan.where((r) => r.url.path.endsWith(akhiran)).toList();

  Future<http.Response> tangani(http.Request req) async {
    permintaan.add(req);
    final path = req.url.path;
    final q = req.url.queryParameters;

    if (path.endsWith('admin/dashboard.php')) {
      return responJson(200, true, 'Ringkasan dashboard.', dashboard);
    }
    if (path.endsWith('admin/info/daftar.php')) {
      final status = q['status'] ?? 'semua';
      final dihapus = baruDihapus;
      baruDihapus = 0;
      return responJson(200, true, 'Daftar info kegiatan.', {
        'info': info
            .where((i) => status == 'semua' || i['status'] == status)
            .toList(),
        'jumlah': {
          'semua': info.length,
          'terbit': info.where((i) => i['status'] == 'terbit').length,
          'draf': info.where((i) => i['status'] == 'draf').length,
        },
        'baru_dihapus': dihapus,
        'hapus_setelah_hari': 2,
      });
    }
    if (path.endsWith('admin/info/simpan.php')) {
      isiSimpanInfo = latin1.decode(req.bodyBytes);
      final ubah = isiSimpanInfo.contains('name="id_info"');
      return responJson(
        ubah ? 200 : 201,
        true,
        ubah ? 'Info diperbarui.' : 'Info ditambahkan.',
        {'info': jsonInfoAdminContoh(id: 9)},
      );
    }
    if (path.endsWith('admin/info/hapus.php')) {
      return responJson(200, true, 'Info "Kegiatan Lama" dihapus.');
    }
    if (path.endsWith('admin/guru/daftar.php')) {
      final status = q['status'] ?? 'semua';
      return responJson(200, true, 'Daftar guru.', {
        'guru': guru
            .where((g) => status == 'semua' || g['status'] == status)
            .where((g) => q['unit'] == null || g['unit'] == q['unit'])
            .toList(),
        'jumlah': {
          'semua': guru.length,
          'aktif': guru.where((g) => g['status'] == 'aktif').length,
          'nonaktif': guru.where((g) => g['status'] == 'nonaktif').length,
        },
      });
    }
    if (path.endsWith('admin/guru/simpan.php')) {
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      final baru = jsonGuruAdminContoh(
        id: 9,
        nama: body['nama_lengkap'] as String,
        gelar: (body['gelar'] as String).isEmpty ? null : body['gelar'],
        niy: body['nomor_induk'] as String,
        email: body['email'] as String,
        unit: body['unit'] as String,
      );
      guru.add(baru);
      return responJson(201, true, 'Guru ${baru['nama_tampil']} ditambahkan.', {
        'guru': baru,
        'sandi_awal': 'k7m2pq9x',
      });
    }
    if (path.endsWith('admin/guru/status.php')) {
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      final g = guru.firstWhere((g) => g['id_pengguna'] == body['id_pengguna']);
      g['status'] = body['status'];
      return responJson(
        200,
        true,
        body['status'] == 'aktif'
            ? 'Akun ${g['nama_tampil']} diaktifkan kembali.'
            : 'Akun ${g['nama_tampil']} dinonaktifkan dan dikeluarkan dari '
                  'semua perangkat.',
        {'guru': g},
      );
    }
    if (path.endsWith('admin/guru/reset_sandi.php')) {
      return responJson(200, true, 'Kata sandi direset.', {
        'sandi_baru': 'h4kd8rmt',
      });
    }
    if (path.endsWith('absen/riwayat.php')) {
      return responJson(200, true, 'ok', jsonRiwayatNovember());
    }
    return responJson(404, false, 'Endpoint tidak dikenal: $path');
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

  /// Gulir halaman (dari atas) sampai [target] terlihat.
  Future<void> gulirSampai(WidgetTester tester, Finder target) async {
    final halaman = find.byType(Scrollable).first;
    // Kembali ke atas tanpa memicu tarik-untuk-memuat-ulang
    tester.state<ScrollableState>(halaman).position.jumpTo(0);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(target, 200, scrollable: halaman);
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
  }

  /// Tekan [target] setelah memastikan terlihat di layar.
  Future<void> tekan(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  final admin = Pengguna.fromJson(jsonAdminContoh);

  group('Dashboard admin', () {
    Future<ServerAdminPalsu> bukaDashboard(
      WidgetTester tester, {
      ServerAdminPalsu? server,
    }) async {
      layarHp(tester);
      final s = server ?? ServerAdminPalsu();
      await tester.pumpWidget(
        bungkus(
          DashboardAdminScreen(
            pengguna: admin,
            dashboardService: buatDashboardPalsu(s.tangani),
            infoService: buatInfoPalsu(s.tangani),
            guruService: buatGuruPalsu(s.tangani),
            profilService: buatProfilPalsu(s.tangani),
            cutiService: buatCutiPalsu(s.tangani),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return s;
    }

    testWidgets('ringkasan kehadiran hari ini, perhatian, dan guru cuti', (
      tester,
    ) async {
      await bukaDashboard(tester);

      expect(find.text('Kehadiran Hari Ini'), findsOneWidget);
      expect(find.text('Senin, 23 November 2026'), findsOneWidget);
      expect(
        find.text('dari 10 mapel sudah diabsen  •  4 guru mengajar'),
        findsOneWidget,
      );
      expect(find.text('Tepat waktu'), findsOneWidget);
      expect(find.text('Belum absen'), findsOneWidget);
      expect(find.text('Selesai tapi belum diabsen (1)'), findsOneWidget);
      expect(find.textContaining('Matematika (SD 4A)'), findsOneWidget);
      expect(find.text('Siti Rahmawati, S.Pd. • Sakit'), findsOneWidget);

      await gulirSampai(tester, find.text('Laporan'));
      expect(find.text('5 guru aktif'), findsOneWidget);
      expect(find.text('2 menunggu'), findsOneWidget);
      expect(find.text('PDF & Excel'), findsOneWidget);
    });

    testWidgets('hari libur: tidak ada jadwal', (tester) async {
      await bukaDashboard(
        tester,
        server: ServerAdminPalsu()
          ..dashboard = jsonDashboardContoh(libur: 'Hari Minggu', kosong: true),
      );
      expect(
        find.text('Hari ini libur (Hari Minggu). Tidak ada jadwal mengajar.'),
        findsOneWidget,
      );
      expect(find.textContaining('belum diabsen'), findsNothing);
    });

    testWidgets('menu membuka Kelola Info & Data Guru, lalu dimuat ulang', (
      tester,
    ) async {
      final server = await bukaDashboard(tester);
      expect(server.ke('admin/dashboard.php'), hasLength(1));

      await gulirSampai(tester, find.text('Kelola Info'));
      await tester.tap(find.text('Kelola Info'));
      await tester.pumpAndSettle();
      expect(find.text('Kelola Info Kegiatan'), findsOneWidget);

      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();
      expect(server.ke('admin/dashboard.php'), hasLength(2));

      await tester.tap(find.text('Data Guru'));
      await tester.pumpAndSettle();
      expect(find.text('Guru Contoh, S.Pd.'), findsOneWidget);
    });
  });

  group('Kelola Info', () {
    Future<(ServerAdminPalsu, PemilihBerkasPalsu)> bukaKelola(
      WidgetTester tester, {
      ServerAdminPalsu? server,
    }) async {
      layarHp(tester);
      final s = server ?? ServerAdminPalsu();
      final pemilih = PemilihBerkasPalsu();
      await tester.pumpWidget(
        bungkus(
          KelolaInfoScreen(
            infoService: buatInfoPalsu(s.tangani),
            pemilihBerkas: pemilih,
            sekarang: sekarangUji,
          ),
        ),
      );
      await tester.pumpAndSettle();
      return (s, pemilih);
    }

    testWidgets('daftar: draf, waktu hapus otomatis, dan filter', (
      tester,
    ) async {
      final (server, _) = await bukaKelola(
        tester,
        server: ServerAdminPalsu()..baruDihapus = 1,
      );

      expect(find.text('Semua (2)'), findsOneWidget);
      expect(find.text('Rapat Evaluasi Pembelajaran'), findsOneWidget);
      expect(find.text('Sel, 1 Des 2026  •  08.00 WIB'), findsOneWidget);
      expect(
        find.text('Terhapus otomatis Kam, 3 Des 2026, 08.00'),
        findsOneWidget,
      );
      expect(find.text('undangan-rapat.pdf'), findsOneWidget);
      expect(find.text('3'), findsOneWidget); // ditandai penting 3 guru

      expect(find.text('Draf'), findsOneWidget);
      expect(find.text('Sen, 21 Des 2026  •  Sepanjang hari'), findsOneWidget);
      expect(find.text('Tidak dihapus otomatis'), findsOneWidget);
      expect(
        find.text('1 info lama dihapus otomatis (sudah lewat 2 hari).'),
        findsOneWidget,
      );

      await tekan(tester, find.text('Draf (1)'));
      expect(server.ke('info/daftar.php').last.url.queryParameters, {
        'status': 'draf',
      });
      expect(find.text('Rapat Evaluasi Pembelajaran'), findsNothing);
      expect(find.text('Libur Semester Ganjil'), findsOneWidget);
    });

    testWidgets('tambah info: validasi, tanggal, lampiran, lalu simpan', (
      tester,
    ) async {
      final (server, pemilih) = await bukaKelola(tester);

      await tester.tap(find.text('Tambah Info'));
      await tester.pumpAndSettle();
      expect(find.text('Sepanjang hari'), findsOneWidget);

      await gulirSampai(tester, find.text('Simpan Info'));
      await tester.tap(find.text('Simpan Info'));
      await tester.pumpAndSettle();
      expect(server.ke('info/simpan.php'), isEmpty);
      await gulirSampai(tester, find.text('Judul minimal 5 karakter.'));
      expect(find.text('Judul minimal 5 karakter.'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('isian-judul')),
        'Rapat Persiapan Ujian',
      );
      await tester.tap(find.text('Rapat').first);
      await tester.tap(find.byKey(const Key('pilih-tanggal')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('30'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('Sen, 30 Nov 2026'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('isian-isi')),
        'Rapat persiapan ujian akhir semester di ruang guru.',
      );
      await gulirSampai(tester, find.text('Pilih file lampiran'));
      await tester.tap(find.text('Pilih file lampiran'));
      await tester.pumpAndSettle();
      expect(pemilih.diminta.single, contains('pdf'));
      expect(find.text('undangan-rapat.pdf'), findsOneWidget);
      expect(find.text('2 KB  •  file baru'), findsOneWidget);

      await gulirSampai(tester, find.text('Simpan Info'));
      expect(
        find.text('Akan terhapus otomatis Rabu, 2 Desember 2026 pukul 23.59.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Simpan Info'));
      await tester.pumpAndSettle();

      final isi = server.isiSimpanInfo;
      expect(isi, contains('name="judul"\r\n\r\nRapat Persiapan Ujian'));
      expect(isi, contains('name="kategori"\r\n\r\nRapat'));
      expect(isi, contains('name="tanggal_kegiatan"\r\n\r\n2026-11-30'));
      expect(isi, contains('name="status"\r\n\r\nterbit'));
      expect(isi, contains('name="hapus_otomatis"\r\n\r\n1'));
      expect(isi, contains('filename="undangan-rapat.pdf"'));

      // Kembali ke daftar + pesan dari server
      expect(find.text('Kelola Info Kegiatan'), findsOneWidget);
      expect(find.text('Info ditambahkan.'), findsOneWidget);
      expect(server.ke('info/daftar.php'), hasLength(2));
    });

    testWidgets('ubah info: jam bisa dikosongkan, lampiran lama dibuang', (
      tester,
    ) async {
      final (server, _) = await bukaKelola(tester);
      await tester.tap(find.text('Rapat Evaluasi Pembelajaran'));
      await tester.pumpAndSettle();

      expect(find.text('Ubah Info'), findsOneWidget);
      expect(find.text('08.00'), findsOneWidget);
      expect(find.text('Lampiran saat ini'), findsOneWidget);

      await tester.tap(find.byTooltip('Kosongkan jam'));
      await tester.pumpAndSettle();
      expect(find.text('Sepanjang hari'), findsOneWidget);

      await gulirSampai(tester, find.byTooltip('Hapus lampiran'));
      await tester.tap(find.byTooltip('Hapus lampiran'));
      await tester.pumpAndSettle();
      expect(find.text('Pilih file lampiran'), findsOneWidget);

      await gulirSampai(tester, find.text('Simpan Perubahan'));
      expect(
        find.text('Akan terhapus otomatis Kamis, 3 Desember 2026 pukul 23.59.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Simpan Perubahan'));
      await tester.pumpAndSettle();

      final isi = server.isiSimpanInfo;
      expect(isi, contains('name="id_info"\r\n\r\n1'));
      expect(isi, contains('name="hapus_lampiran"\r\n\r\n1'));
      expect(isi, isNot(contains('filename=')));
      expect(find.text('Info diperbarui.'), findsOneWidget);
    });

    testWidgets('kegiatan lama ditolak kecuali hapus otomatis dimatikan', (
      tester,
    ) async {
      layarHp(tester);
      final server = ServerAdminPalsu();
      await tester.pumpWidget(
        bungkus(
          FormInfoScreen(
            info: InfoKegiatanAdmin.fromJson(
              jsonInfoAdminContoh(
                id: 5,
                judul: 'Kegiatan Lama',
                tanggal: '2026-11-15',
              ),
            ),
            infoService: buatInfoPalsu(server.tangani),
            sekarang: sekarangUji,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await gulirSampai(tester, find.text('Simpan Perubahan'));
      expect(find.textContaining('langsung terhapus'), findsOneWidget);
      await tester.tap(find.text('Simpan Perubahan'));
      await tester.pumpAndSettle();
      expect(server.ke('info/simpan.php'), isEmpty);
      expect(
        find.text(
          'Kegiatan ini sudah lewat lebih dari 2 hari. Periksa tanggalnya, '
          'atau matikan hapus otomatis.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('sakelar-hapus-otomatis')));
      await tester.pumpAndSettle();
      expect(
        find.text('Info tetap tersimpan sampai dihapus manual.'),
        findsOneWidget,
      );
    });

    testWidgets('hapus info dengan konfirmasi', (tester) async {
      final (server, _) = await bukaKelola(tester);
      await tester.tap(find.text('Rapat Evaluasi Pembelajaran'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Hapus info'));
      await tester.pumpAndSettle();
      expect(find.text('Hapus info ini?'), findsOneWidget);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(server.ke('info/hapus.php'), isEmpty);

      await tester.tap(find.byTooltip('Hapus info'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
      await tester.pumpAndSettle();
      expect(jsonDecode(server.ke('info/hapus.php').single.body), {
        'id_info': 1,
      });
      expect(find.text('Kelola Info Kegiatan'), findsOneWidget);
      expect(find.text('Info "Kegiatan Lama" dihapus.'), findsOneWidget);
    });
  });

  group('Data Guru', () {
    Future<ServerAdminPalsu> bukaDataGuru(WidgetTester tester) async {
      layarHp(tester);
      final s = ServerAdminPalsu();
      await tester.pumpWidget(
        bungkus(
          DataGuruScreen(
            guruService: buatGuruPalsu(s.tangani),
            profilService: buatProfilPalsu(s.tangani),
            absenService: buatAbsenPalsu(s.tangani),
            jadwalService: buatJadwalPalsu(s.tangani),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return s;
    }

    testWidgets('daftar guru, nonaktif, dan filter unit', (tester) async {
      final server = await bukaDataGuru(tester);

      expect(find.text('Semua (2)'), findsOneWidget);
      expect(find.text('Guru Contoh, S.Pd.'), findsOneWidget);
      expect(find.text('NIY 12345678910  •  10 jam/minggu'), findsOneWidget);
      expect(find.text('Ahmad Fauzi, S.Pd.I.'), findsOneWidget);
      expect(find.text('Nonaktif'), findsOneWidget); // lencana

      await tekan(tester, find.text('Nonaktif (1)'));
      expect(find.text('Guru Contoh, S.Pd.'), findsNothing);

      await tekan(tester, find.text('TK'));
      expect(server.ke('guru/daftar.php').last.url.queryParameters, {
        'status': 'nonaktif',
        'unit': 'TK',
      });
      expect(find.text('Guru tidak ditemukan.'), findsOneWidget);
    });

    testWidgets('tambah guru: validasi lalu tampil kata sandi awal', (
      tester,
    ) async {
      final server = await bukaDataGuru(tester);
      await tester.tap(find.text('Tambah Guru'));
      await tester.pumpAndSettle();

      final tombol = find.widgetWithText(FilledButton, 'Tambah Guru');
      await gulirSampai(tester, tombol);
      await tester.tap(tombol);
      await tester.pumpAndSettle();
      expect(server.ke('guru/simpan.php'), isEmpty);
      await gulirSampai(tester, find.text('Pilih unit tempat mengajar.'));
      expect(find.text('Pilih unit tempat mengajar.'), findsOneWidget);

      Future<void> isi(String label, String teks) async {
        final kolom = find.descendant(
          of: find.widgetWithText(InputField, label),
          matching: find.byType(TextFormField),
        );
        await gulirSampai(tester, kolom);
        await tester.enterText(kolom, teks);
      }

      await isi('Nomor Induk Yayasan (NIY)', '12345678920');
      await isi('Nama Lengkap (tanpa gelar)', 'Dewi Lestari');
      await isi('Email', 'dewi@contoh.test');
      await isi('Nomor HP / WhatsApp', '081200000005');
      await gulirSampai(tester, find.text('Perempuan'));
      await tester.tap(find.text('Perempuan'));
      await tester.tap(find.text('TK'));
      await tester.tap(find.text('Wali Kelas'));
      await tester.pumpAndSettle();

      await gulirSampai(tester, tombol);
      await tester.tap(tombol);
      await tester.pumpAndSettle();

      final body =
          jsonDecode(server.ke('guru/simpan.php').single.body)
              as Map<String, dynamic>;
      expect(body['nomor_induk'], '12345678920');
      expect(body['jenis_kelamin'], 'P');
      expect(body['unit'], 'TK');
      expect(body['jabatan'], 'Wali Kelas');
      expect(body['kata_sandi'], '');

      expect(find.text('Akun guru dibuat'), findsOneWidget);
      expect(find.text('k7m2pq9x'), findsOneWidget);
      expect(
        find.text('dewi@contoh.test atau NIY 12345678920'),
        findsOneWidget,
      );
      await tester.tap(find.text('Sudah dicatat'));
      await tester.pumpAndSettle();

      expect(find.text('Data Guru'), findsOneWidget);
      expect(find.text('Guru Dewi Lestari ditambahkan.'), findsOneWidget);
      expect(find.text('Dewi Lestari'), findsOneWidget);
    });

    testWidgets('detail guru: rekap, reset sandi, dan nonaktifkan', (
      tester,
    ) async {
      final server = await bukaDataGuru(tester);
      await tester.tap(find.text('Guru Contoh, S.Pd.'));
      await tester.pumpAndSettle();

      expect(find.text('Detail Guru'), findsOneWidget);
      expect(find.text('Akun aktif'), findsOneWidget);
      expect(find.text('Kehadiran November 2026'), findsOneWidget);
      expect(server.ke('absen/riwayat.php').single.url.queryParameters, {
        'bulan': isNotNull,
        'id_pengguna': '2',
      });

      await gulirSampai(tester, find.text('Reset Kata Sandi'));
      await tester.tap(find.text('Reset Kata Sandi'));
      await tester.pumpAndSettle();
      expect(find.text('Reset kata sandi?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Reset'));
      await tester.pumpAndSettle();
      expect(find.text('Kata sandi direset'), findsOneWidget);
      expect(find.text('h4kd8rmt'), findsOneWidget);
      await tester.tap(find.text('Sudah dicatat'));
      await tester.pumpAndSettle();

      await gulirSampai(tester, find.text('Nonaktifkan Akun'));
      await tester.tap(find.text('Nonaktifkan Akun'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Nonaktifkan'));
      await tester.pumpAndSettle();
      expect(jsonDecode(server.ke('guru/status.php').single.body), {
        'id_pengguna': 2,
        'status': 'nonaktif',
      });
      expect(find.text('Aktifkan Kembali'), findsOneWidget);
      expect(
        find.text(
          'Akun Guru Contoh, S.Pd. dinonaktifkan dan dikeluarkan dari '
          'semua perangkat.',
        ),
        findsOneWidget,
      );

      // Kembali: daftar dimuat ulang karena ada perubahan
      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();
      expect(server.ke('guru/daftar.php'), hasLength(2));
      expect(find.text('Nonaktif'), findsNWidgets(2));
    });
  });
}
