import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:intl/date_symbol_data_local.dart';
import 'package:kepegawaian_guru/config/app_colors.dart';
import 'package:kepegawaian_guru/config/app_theme.dart';
import 'package:kepegawaian_guru/models/pengguna.dart';
import 'package:kepegawaian_guru/screens/admin/dashboard_admin_screen.dart';
import 'package:kepegawaian_guru/screens/akun/pengaturan_screen.dart';
import 'package:kepegawaian_guru/screens/akun/profil_screen.dart';
import 'package:kepegawaian_guru/screens/guru/beranda_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';

Widget bungkus(Widget halaman) =>
    MaterialApp(theme: AppTheme.terang, home: halaman);

/// Server palsu untuk API profil, pengaturan akun, dan Beranda.
class ServerProfilPalsu {
  /// Jam server untuk absen/hari_ini.php (pengingat di Beranda).
  String jamServer = '07:20:00';

  final List<http.Request> permintaan = [];

  Map<String, dynamic> pengguna = Map.of(jsonGuruContoh);
  List<Map<String, dynamic>> perangkat = [
    {
      'id_token': 5,
      'perangkat': 'Android',
      'dibuat_pada': '2026-11-26 09:12:00',
      'kedaluwarsa_pada': '2026-12-26 09:12:00',
      'ini': true,
    },
    {
      'id_token': 7,
      'perangkat': 'Web',
      'dibuat_pada': '2026-11-20 13:05:00',
      'kedaluwarsa_pada': '2026-12-20 13:05:00',
      'ini': false,
    },
    {
      'id_token': 8,
      'perangkat': 'iOS',
      'dibuat_pada': '2026-11-02 19:40:00',
      'kedaluwarsa_pada': '2026-12-02 19:40:00',
      'ini': false,
    },
  ];

  List<http.Request> ke(String endpoint) =>
      permintaan.where((r) => r.url.path.endsWith(endpoint)).toList();

  Map<String, dynamic> get _dataPengguna => {'pengguna': pengguna};

  Future<http.Response> tangani(http.Request req) async {
    permintaan.add(req);
    final path = req.url.path;
    Map<String, dynamic> body() => jsonDecode(req.body) as Map<String, dynamic>;

    if (path.endsWith('profil/ubah.php')) {
      final isi = body();
      if (isi['email'] == 'siti@contoh.test') {
        return responJson(409, false, 'Email ini sudah dipakai akun lain.', {
          'kesalahan': {'email': 'Email ini sudah dipakai akun lain.'},
        });
      }
      pengguna = {
        ...pengguna,
        ...isi,
        'gelar': isi['gelar'] == '' ? null : isi['gelar'],
      };
      return responJson(200, true, 'Profil berhasil disimpan.', _dataPengguna);
    }
    if (path.endsWith('profil/unggah_foto.php')) {
      pengguna = {...pengguna, 'foto': 'profil/2-baru.png'};
      return responJson(200, true, 'Foto profil diperbarui.', _dataPengguna);
    }
    if (path.endsWith('profil/hapus_foto.php')) {
      pengguna = {...pengguna, 'foto': null};
      return responJson(200, true, 'Foto profil dihapus.', _dataPengguna);
    }
    if (path.endsWith('profil/foto.php')) {
      return http.Response.bytes(
        fotoPngKecil,
        200,
        headers: {'content-type': 'image/png'},
      );
    }
    if (path.endsWith('profil/pengingat.php')) {
      pengguna = {...pengguna, 'notifikasi_aktif': body()['notifikasi_aktif']};
      return responJson(200, true, 'ok', _dataPengguna);
    }
    if (path.endsWith('auth/ubah_sandi.php')) {
      if (body()['sandi_lama'] != 'guru123') {
        return responJson(422, false, 'Kata sandi lama salah.', {
          'kesalahan': {'sandi_lama': 'Kata sandi lama salah.'},
        });
      }
      return responJson(
        200,
        true,
        'Kata sandi berhasil diubah. Akun dikeluarkan dari 2 perangkat lain.',
        {'perangkat_dikeluarkan': 2},
      );
    }
    if (path.endsWith('auth/perangkat.php')) {
      return responJson(200, true, 'ok', {'perangkat': perangkat});
    }
    if (path.endsWith('auth/keluar_perangkat.php')) {
      final isi = body();
      if (isi['semua_lain'] == true) {
        perangkat = perangkat.where((p) => p['ini'] == true).toList();
        return responJson(200, true, 'Akun dikeluarkan dari 1 perangkat lain.');
      }
      perangkat = perangkat
          .where((p) => p['id_token'] != isi['id_token'])
          .toList();
      return responJson(200, true, 'Akun dikeluarkan dari perangkat tersebut.');
    }
    if (path.endsWith('absen/hari_ini.php')) {
      return responJson(200, true, 'ok', jsonHariIniContoh(jam: jamServer));
    }
    if (path.endsWith('info/daftar.php')) {
      return responJson(200, true, 'ok', {'info': <Object>[]});
    }
    if (path.endsWith('admin/cuti/daftar.php')) {
      return responJson(200, true, 'ok', {
        'jumlah_menunggu': 0,
        'pengajuan': <Object>[],
      });
    }
    return responJson(404, false, 'tidak ada: $path');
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

  Future<void> gulirSampai(WidgetTester tester, Finder target) async {
    await tester.scrollUntilVisible(
      target,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
  }

  group('Profil', () {
    Future<(ServerProfilPalsu, PemilihFotoPalsu, List<Pengguna>)> bukaProfil(
      WidgetTester tester, {
      Map<String, dynamic> pengguna = jsonGuruContoh,
    }) async {
      layarHp(tester);
      final server = ServerProfilPalsu()..pengguna = Map.of(pengguna);
      final pemilih = PemilihFotoPalsu()..namaFile = 'foto_saya.png';
      final berubah = <Pengguna>[];
      await tester.pumpWidget(
        bungkus(
          ProfilScreen(
            pengguna: Pengguna.fromJson(pengguna),
            profilService: buatProfilPalsu(server.tangani),
            pemilihFoto: pemilih,
            onBerubah: berubah.add,
          ),
        ),
      );
      await tester.pumpAndSettle();
      return (server, pemilih, berubah);
    }

    testWidgets('menampilkan data & ajakan melengkapi profil', (tester) async {
      await bukaProfil(tester);

      expect(find.text('Guru Contoh, S.Pd.'), findsOneWidget);
      expect(find.text('Guru Kelas • Unit SD'), findsOneWidget);
      expect(find.text('NIY 12345678910'), findsOneWidget);
      expect(find.text('Profil 33% lengkap'), findsOneWidget);
      expect(
        find.text(
          'Belum diisi: Foto profil, Tempat lahir, Tanggal lahir, '
          'Alamat.',
        ),
        findsOneWidget,
      );
      await gulirSampai(tester, find.text('Kontak'));
      expect(find.text('Laki-laki'), findsOneWidget);
      expect(find.text('Belum diisi'), findsNWidgets(2));
      expect(find.text('guru@contoh.test'), findsOneWidget);
      expect(find.text('Diatur oleh admin'), findsOneWidget);
    });

    testWidgets('ubah profil: validasi, email dipakai, lalu tersimpan', (
      tester,
    ) async {
      final (server, _, berubah) = await bukaProfil(tester);

      final ubah = find.widgetWithText(FilledButton, 'Ubah Profil');
      await gulirSampai(tester, ubah);
      await tester.tap(ubah);
      await tester.pumpAndSettle();
      expect(find.text('Ubah Profil'), findsOneWidget);
      expect(
        find.textContaining('hanya bisa diubah oleh admin'),
        findsOneWidget,
      );

      final nama = find.widgetWithText(TextFormField, 'Guru Contoh');
      await tester.enterText(nama, 'Gu');
      final simpan = find.widgetWithText(FilledButton, 'Simpan Profil');
      await gulirSampai(tester, simpan);
      await tester.tap(simpan);
      await tester.pumpAndSettle();
      // Kembali ke atas formulir
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
      await tester.pumpAndSettle();
      expect(find.text('Nama lengkap minimal 3 karakter.'), findsOneWidget);
      expect(server.ke('profil/ubah.php'), isEmpty);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Gu'),
        'Guru Contoh Baru',
      );
      final tempat = find.widgetWithText(TextFormField, 'contoh: Bekasi');
      await gulirSampai(tester, tempat);
      await tester.enterText(tempat, 'Bekasi');
      final alamat = find.widgetWithText(
        TextFormField,
        'contoh: Jl. Melati No. 5, Babelan, Bekasi',
      );
      await gulirSampai(tester, alamat);
      await tester.enterText(alamat, 'Jl. Melati No. 5, Babelan');
      final email = find.widgetWithText(TextFormField, 'guru@contoh.test');
      await gulirSampai(tester, email);
      await tester.enterText(email, 'siti@contoh.test');
      await gulirSampai(tester, simpan);
      await tester.tap(simpan);
      await tester.pumpAndSettle();
      expect(find.text('Email ini sudah dipakai akun lain.'), findsWidgets);
      // Tunggu pesan (snackbar) hilang agar tidak menutupi tombol Simpan
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'siti@contoh.test'),
        'guru.baru@contoh.test',
      );
      await gulirSampai(tester, simpan);
      await tester.tap(simpan);
      await tester.pumpAndSettle();

      final kirim =
          jsonDecode(server.ke('profil/ubah.php').last.body)
              as Map<String, dynamic>;
      expect(kirim, {
        'nama_lengkap': 'Guru Contoh Baru',
        'gelar': 'S.Pd.',
        'email': 'guru.baru@contoh.test',
        'no_hp': '081200000002',
        'jenis_kelamin': 'L',
        'tempat_lahir': 'Bekasi',
        'tanggal_lahir': '',
        'alamat': 'Jl. Melati No. 5, Babelan',
      });

      // Kembali ke Profil dengan data baru
      expect(find.text('Simpan Profil'), findsNothing);
      expect(find.text('Profil berhasil disimpan.'), findsOneWidget);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
      await tester.pumpAndSettle();
      expect(find.text('Guru Contoh Baru, S.Pd.'), findsOneWidget);
      expect(find.text('Profil 67% lengkap'), findsOneWidget);
      expect(berubah.last.namaLengkap, 'Guru Contoh Baru');
    });

    testWidgets('ganti foto profil dari galeri, lalu hapus', (tester) async {
      final (server, pemilih, berubah) = await bukaProfil(tester);
      expect(find.byType(Image), findsNothing);

      await tester.tap(find.byTooltip('Ganti foto profil'));
      await tester.pumpAndSettle();
      expect(find.text('Hapus foto'), findsNothing);
      await tester.tap(find.text('Pilih dari galeri'));
      await tester.pumpAndSettle();

      expect(pemilih.dariKamera, [false]);
      final unggah = server.ke('profil/unggah_foto.php').single;
      expect(
        latin1.decode(unggah.bodyBytes),
        contains('name="foto"; filename="foto_saya.png"'),
      );
      expect(find.text('Foto profil diperbarui.'), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);
      // Foto yang baru dipilih langsung dipakai (tidak diunduh ulang)
      expect(server.ke('profil/foto.php'), isEmpty);
      expect(berubah.last.foto, 'profil/2-baru.png');

      await tester.tap(find.byTooltip('Ganti foto profil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus foto'));
      await tester.pumpAndSettle();
      expect(server.ke('profil/hapus_foto.php'), hasLength(1));
      expect(find.byType(Image), findsNothing);
      expect(berubah.last.foto, isNull);
    });

    testWidgets('foto profil yang sudah ada diunduh dari server', (
      tester,
    ) async {
      final (server, _, _) = await bukaProfil(
        tester,
        pengguna: {...jsonGuruContoh, 'foto': 'profil/2-lama.png'},
      );
      expect(server.ke('profil/foto.php'), hasLength(1));
      expect(
        server.ke('profil/foto.php').single.url.queryParameters['id_pengguna'],
        '2',
      );
      expect(find.byType(Image), findsOneWidget);
    });
  });

  group('Pengaturan', () {
    Future<(ServerProfilPalsu, List<Pengguna>)> bukaPengaturan(
      WidgetTester tester, {
      Map<String, dynamic> pengguna = jsonGuruContoh,
    }) async {
      layarHp(tester);
      final server = ServerProfilPalsu()..pengguna = Map.of(pengguna);
      final berubah = <Pengguna>[];
      await tester.pumpWidget(
        bungkus(
          PengaturanScreen(
            pengguna: Pengguna.fromJson(pengguna),
            profilService: buatProfilPalsu(server.tangani),
            onBerubah: berubah.add,
          ),
        ),
      );
      await tester.pumpAndSettle();
      return (server, berubah);
    }

    testWidgets('pengingat absen & tentang aplikasi', (tester) async {
      final (server, berubah) = await bukaPengaturan(tester);

      final saklar = find.byKey(const Key('saklar-pengingat'));
      expect(tester.widget<SwitchListTile>(saklar).value, isTrue);
      await tester.tap(saklar);
      await tester.pumpAndSettle();
      expect(jsonDecode(server.ke('profil/pengingat.php').single.body), {
        'notifikasi_aktif': false,
      });
      expect(find.text('Pengingat absen dimatikan.'), findsOneWidget);
      expect(tester.widget<SwitchListTile>(saklar).value, isFalse);
      expect(berubah.single.notifikasiAktif, isFalse);

      await tester.tap(find.text('Tentang aplikasi'));
      await tester.pumpAndSettle();
      expect(find.text('Tentang Aplikasi'), findsOneWidget);
      expect(find.text('0.8.0'), findsOneWidget);
      expect(find.text('http://server-tes/api'), findsNothing);
    });

    testWidgets('admin tidak punya pengingat absen', (tester) async {
      await bukaPengaturan(tester, pengguna: jsonAdminContoh);
      expect(find.text('Ubah kata sandi'), findsOneWidget);
      expect(find.text('Pengingat absen di Beranda'), findsNothing);
    });

    testWidgets('ubah kata sandi: validasi, sandi lama salah, berhasil', (
      tester,
    ) async {
      final (server, _) = await bukaPengaturan(tester);
      await tester.tap(find.text('Ubah kata sandi'));
      await tester.pumpAndSettle();
      expect(find.text('Ubah Kata Sandi'), findsOneWidget);

      final simpan = find.widgetWithText(FilledButton, 'Simpan Kata Sandi');
      await tester.tap(simpan);
      await tester.pumpAndSettle();
      expect(find.text('Kata sandi lama wajib diisi.'), findsOneWidget);
      expect(find.text('Kata sandi wajib diisi.'), findsOneWidget);

      final isian = find.byType(TextFormField);
      await tester.enterText(isian.at(0), 'salah123');
      await tester.enterText(isian.at(1), 'salah123');
      await tester.enterText(isian.at(2), 'beda');
      await tester.tap(simpan);
      await tester.pumpAndSettle();
      expect(
        find.text('Kata sandi baru harus berbeda dengan yang lama.'),
        findsOneWidget,
      );
      expect(find.text('Konfirmasi kata sandi tidak sama.'), findsOneWidget);
      expect(server.ke('auth/ubah_sandi.php'), isEmpty);

      await tester.enterText(isian.at(1), 'rahasia456');
      await tester.enterText(isian.at(2), 'rahasia456');
      await tester.tap(simpan);
      await tester.pumpAndSettle();
      expect(find.text('Kata sandi lama salah.'), findsWidgets);

      await tester.enterText(isian.at(0), 'guru123');
      await tester.tap(find.text('Keluarkan akun dari perangkat lain'));
      await tester.pump();
      await tester.tap(simpan);
      await tester.pumpAndSettle();
      expect(jsonDecode(server.ke('auth/ubah_sandi.php').last.body), {
        'sandi_lama': 'guru123',
        'sandi_baru': 'rahasia456',
        'konfirmasi_sandi': 'rahasia456',
        'keluar_perangkat_lain': false,
      });
      expect(find.text('Ubah Kata Sandi'), findsNothing);
      expect(
        find.text(
          'Kata sandi berhasil diubah. Akun dikeluarkan dari 2 perangkat lain.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('perangkat yang login: keluarkan satu & semua', (tester) async {
      final (server, _) = await bukaPengaturan(tester);
      await tester.tap(find.text('Perangkat yang login'));
      await tester.pumpAndSettle();

      expect(find.text('Perangkat ini'), findsOneWidget);
      expect(find.text('Android'), findsOneWidget);
      expect(find.text('Web'), findsOneWidget);
      expect(find.text('iOS'), findsOneWidget);
      expect(find.text('Keluarkan'), findsNWidgets(2));

      await tester.tap(find.text('Keluarkan').first);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Keluarkan'));
      await tester.pumpAndSettle();
      expect(jsonDecode(server.ke('auth/keluar_perangkat.php').single.body), {
        'id_token': 7,
      });
      expect(find.text('Web'), findsNothing);

      await tester.tap(find.text('Keluarkan semua perangkat lain'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Keluarkan'));
      await tester.pumpAndSettle();
      expect(jsonDecode(server.ke('auth/keluar_perangkat.php').last.body), {
        'semua_lain': true,
      });
      expect(find.text('iOS'), findsNothing);
      expect(find.text('Keluarkan semua perangkat lain'), findsNothing);
    });
  });

  group('Beranda & Dashboard', () {
    Future<ServerProfilPalsu> bukaBeranda(
      WidgetTester tester,
      Map<String, dynamic> pengguna, {
      String jam = '07:20:00',
    }) async {
      layarHp(tester);
      final server = ServerProfilPalsu()
        ..pengguna = Map.of(pengguna)
        ..jamServer = jam;
      await tester.pumpWidget(
        bungkus(
          BerandaScreen(
            pengguna: Pengguna.fromJson(pengguna),
            infoService: buatInfoPalsu(server.tangani),
            absenService: buatAbsenPalsu(server.tangani),
            profilService: buatProfilPalsu(server.tangani),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return server;
    }

    testWidgets('kartu pengingat absen & avatar membuka Profil', (
      tester,
    ) async {
      final server = await bukaBeranda(tester, jsonGuruContoh);
      expect(server.ke('absen/hari_ini.php'), hasLength(1));
      expect(find.text('Saatnya absen'), findsOneWidget);
      expect(
        find.textContaining('07.30 - 09.00 • SD 3B • Gedung SD'),
        findsOneWidget,
      );
      expect(find.text('2 mapel hari ini belum diabsen'), findsOneWidget);

      await tester.tap(find.byTooltip('Profil'));
      await tester.pumpAndSettle();
      expect(find.text('NIY 12345678910'), findsOneWidget);
    });

    testWidgets('absen berikutnya: tulisan tombol terbaca (kontras)', (
      tester,
    ) async {
      await bukaBeranda(tester, jsonGuruContoh, jam: '06:30:00');
      expect(find.text('Absen berikutnya'), findsOneWidget);

      // Warna tulisan tombol "Lihat" tidak boleh sama dengan latarnya
      final tombol = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Lihat'),
      );
      final latar = tombol.style!.backgroundColor!.resolve({});
      final tulisan = tombol.style!.foregroundColor!.resolve({});
      expect(latar, isNot(tulisan));
      expect(latar, AppColors.biru);
      expect(tulisan, AppColors.navy);
    });

    testWidgets('pengingat dimatikan: kartu tidak tampil', (tester) async {
      final server = await bukaBeranda(tester, {
        ...jsonGuruContoh,
        'notifikasi_aktif': false,
      });
      expect(server.ke('absen/hari_ini.php'), isEmpty);
      expect(find.text('Saatnya absen'), findsNothing);
    });

    testWidgets('admin membuka profil dari Dashboard', (tester) async {
      layarHp(tester);
      final server = ServerProfilPalsu()..pengguna = Map.of(jsonAdminContoh);
      await tester.pumpWidget(
        bungkus(
          DashboardAdminScreen(
            pengguna: Pengguna.fromJson(jsonAdminContoh),
            cutiService: buatCutiPalsu(server.tangani),
            profilService: buatProfilPalsu(server.tangani),
            dashboardService: buatDashboardPalsu(
              (_) async => responJson(
                200,
                true,
                'Ringkasan dashboard.',
                jsonDashboardContoh(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Profil & pengaturan akun'));
      await tester.pumpAndSettle();
      expect(find.text('Profil'), findsOneWidget);
      expect(find.text('Staf Tata Usaha'), findsWidgets);
      expect(find.text('Unit'), findsNothing);

      await tester.tap(find.byTooltip('Pengaturan'));
      await tester.pumpAndSettle();
      expect(find.text('Ubah kata sandi'), findsOneWidget);
      expect(find.text('Pengingat absen di Beranda'), findsNothing);
    });
  });
}
