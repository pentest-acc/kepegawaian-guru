import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:kepegawaian_guru/models/dashboard_admin.dart';
import 'package:kepegawaian_guru/models/data_guru.dart';
import 'package:kepegawaian_guru/models/info_kegiatan.dart';
import 'package:kepegawaian_guru/services/api_service.dart';
import 'package:kepegawaian_guru/services/pemilih_berkas.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Info kegiatan: jam & hapus otomatis', () {
    test('jam kegiatan dibaca "HH:MM", kosong = sepanjang hari', () {
      final pakaiJam = InfoKegiatan.fromJson({
        ...jsonInfoContoh(),
        'jam_kegiatan': '08:00:00',
      });
      expect(pakaiJam.jamKegiatan, '08:00');
      expect(pakaiJam.jamTampil, '08.00');

      final tanpaJam = InfoKegiatan.fromJson(jsonInfoContoh());
      expect(tanpaJam.jamKegiatan, isNull);
      expect(tanpaJam.jamTampil, isNull);
    });

    test('dihapus 2 hari setelah kegiatan, pada jam yang sama', () {
      // Contoh dari pengguna: rapat 1 November 08.00 -> 3 November 08.00
      expect(
        InfoKegiatan.waktuHapusOtomatis(DateTime(2026, 11, 1), '08:00'),
        DateTime(2026, 11, 3, 8, 0),
      );
      // Tanpa jam: dianggap sampai 23.59
      expect(
        InfoKegiatan.waktuHapusOtomatis(DateTime(2026, 11, 1), null),
        DateTime(2026, 11, 3, 23, 59),
      );
      // Melewati akhir bulan / tahun
      expect(
        InfoKegiatan.waktuHapusOtomatis(DateTime(2026, 12, 30), '13:30'),
        DateTime(2027, 1, 1, 13, 30),
      );
    });

    test('InfoKegiatanAdmin membaca status, hapus otomatis, dan pembuat', () {
      final draf = InfoKegiatanAdmin.fromJson(
        jsonInfoAdminContoh(
          status: 'draf',
          berlampiran: true,
          jumlahPenting: 3,
        ),
      );
      expect(draf.terbit, isFalse);
      expect(draf.hapusOtomatis, isTrue);
      expect(draf.waktuHapus, DateTime(2026, 12, 3, 8, 0));
      expect(draf.dibuatOleh, 'Admin Yayasan');
      expect(draf.jumlahPenting, 3);
      expect(draf.info.lampiran!.nama, 'undangan-rapat.pdf');

      final tetap = InfoKegiatanAdmin.fromJson(
        jsonInfoAdminContoh(hapusOtomatis: false, jam: null),
      );
      expect(tetap.terbit, isTrue);
      expect(tetap.hapusOtomatis, isFalse);
      expect(tetap.waktuHapus, isNull);
      expect(tetap.info.jamKegiatan, isNull);
    });
  });

  group('InfoService (admin)', () {
    test('daftarAdmin mengirim filter status & kata kunci', () async {
      final diminta = <Uri>[];
      final service = buatInfoPalsu((r) async {
        diminta.add(r.url);
        return responJson(200, true, 'Daftar info kegiatan.', {
          'info': [jsonInfoAdminContoh()],
          'jumlah': {'semua': 3, 'terbit': 2, 'draf': 1},
          'baru_dihapus': 1,
          'hapus_setelah_hari': 2,
        });
      });

      final data = await service.daftarAdmin(terbit: false, cari: ' rapat ');
      expect(diminta.single.path, endsWith('admin/info/daftar.php'));
      expect(diminta.single.queryParameters, {
        'status': 'draf',
        'cari': 'rapat',
      });
      expect(data.info.single.info.judul, 'Rapat Evaluasi Pembelajaran');
      expect(data.jumlahSemua, 3);
      expect(data.jumlahDraf, 1);
      expect(data.baruDihapus, 1);

      await service.daftarAdmin();
      expect(diminta.last.queryParameters, {'status': 'semua'});
    });

    test('simpan mengirim isian + file lampiran (multipart)', () async {
      late http.Request dikirim;
      final service = buatInfoPalsu((r) async {
        dikirim = r;
        return responJson(201, true, 'Info ditambahkan.', {
          'info': jsonInfoAdminContoh(berlampiran: true),
        });
      });

      final hasil = await service.simpan(
        judul: '  Rapat Evaluasi Pembelajaran ',
        isi: 'Seluruh guru wajib hadir di ruang guru.',
        kategori: 'Rapat',
        tanggal: DateTime(2026, 12, 1),
        jam: '08:00',
        terbit: true,
        hapusOtomatis: true,
        lampiranBaru: BerkasTerpilih(
          bytes: utf8.encode('%PDF-1.4'),
          namaFile: 'undangan-rapat.pdf',
        ),
      );

      expect(dikirim.url.path, endsWith('admin/info/simpan.php'));
      expect(
        dikirim.headers['content-type'],
        startsWith('multipart/form-data'),
      );
      final isi = latin1.decode(dikirim.bodyBytes);
      expect(isi, isNot(contains('name="id_info"')));
      expect(
        isi,
        contains('name="judul"\r\n\r\nRapat Evaluasi Pembelajaran\r\n'),
      );
      expect(isi, contains('name="tanggal_kegiatan"\r\n\r\n2026-12-01'));
      expect(isi, contains('name="jam_kegiatan"\r\n\r\n08:00'));
      expect(isi, contains('name="status"\r\n\r\nterbit'));
      expect(isi, contains('name="hapus_otomatis"\r\n\r\n1'));
      expect(isi, contains('name="lampiran"; filename="undangan-rapat.pdf"'));
      expect(hasil.pesan, 'Info ditambahkan.');
      expect(hasil.info.info.lampiran, isNotNull);
    });

    test(
      'ubah info: draf, tanpa jam, tanpa hapus otomatis, buang lampiran',
      () async {
        late http.Request dikirim;
        final service = buatInfoPalsu((r) async {
          dikirim = r;
          return responJson(200, true, 'Info diperbarui.', {
            'info': jsonInfoAdminContoh(status: 'draf'),
          });
        });

        await service.simpan(
          idInfo: 7,
          judul: 'Libur Semester',
          isi: 'Libur semester ganjil untuk seluruh unit.',
          kategori: 'Libur',
          tanggal: DateTime(2026, 12, 21),
          terbit: false,
          hapusOtomatis: false,
          hapusLampiran: true,
        );
        final isi = latin1.decode(dikirim.bodyBytes);
        expect(isi, contains('name="id_info"\r\n\r\n7'));
        // Jam kosong = sepanjang hari (paket http menambah header
        // content-type untuk isian kosong)
        expect(
          isi,
          contains(RegExp(r'name="jam_kegiatan"(\r\n[^\r\n]+)*\r\n\r\n\r\n--')),
        );
        expect(isi, contains('name="status"\r\n\r\ndraf'));
        expect(isi, contains('name="hapus_otomatis"\r\n\r\n0'));
        expect(isi, contains('name="hapus_lampiran"\r\n\r\n1'));
        expect(isi, isNot(contains('filename=')));
      },
    );

    test('hapus mengirim id_info dan pesan server', () async {
      late http.Request dikirim;
      final service = buatInfoPalsu((r) async {
        dikirim = r;
        return responJson(200, true, 'Info "Rapat" dihapus.');
      });
      expect(await service.hapus(4), 'Info "Rapat" dihapus.');
      expect(dikirim.url.path, endsWith('admin/info/hapus.php'));
      expect(jsonDecode(dikirim.body), {'id_info': 4});
    });
  });

  group('Data Guru', () {
    test('GuruAdmin membaca data & ringkasan untuk jadwal/riwayat', () {
      final guru = GuruAdmin.fromJson(
        jsonGuruAdminContoh(status: 'nonaktif', jumlahJadwal: 7),
      );
      expect(guru.namaTampil, 'Guru Contoh, S.Pd.');
      expect(guru.aktif, isFalse);
      expect(guru.jumlahJadwal, 7);
      expect(guru.dibuatPada, DateTime(2026, 10, 1, 8));
      expect(guru.ringkas.idPengguna, 2);
      expect(guru.ringkas.jumlahJadwal, 7);
      expect(guru.ringkas.aktif, isFalse);
    });

    test('daftar mengirim filter status, unit, dan kata kunci', () async {
      final diminta = <Uri>[];
      final service = buatGuruPalsu((r) async {
        diminta.add(r.url);
        return responJson(200, true, 'Daftar guru.', {
          'guru': [jsonGuruAdminContoh()],
          'jumlah': {'semua': 3, 'aktif': 2, 'nonaktif': 1},
        });
      });
      final data = await service.daftar(aktif: true, unit: 'SD', cari: 'guru');
      expect(diminta.single.path, endsWith('admin/guru/daftar.php'));
      expect(diminta.single.queryParameters, {
        'status': 'aktif',
        'unit': 'SD',
        'cari': 'guru',
      });
      expect(data.guru.single.pengguna.email, 'guru@contoh.test');
      expect(data.jumlahNonaktif, 1);
    });

    test('tambah guru: kata sandi ikut dikirim, sandi awal dibaca', () async {
      late http.Request dikirim;
      final service = buatGuruPalsu((r) async {
        dikirim = r;
        return responJson(201, true, 'Guru Dewi Lestari, S.Pd. ditambahkan.', {
          'guru': jsonGuruAdminContoh(id: 5, nama: 'Dewi Lestari'),
          'sandi_awal': 'k7m2pq9x',
        });
      });
      final hasil = await service.simpan(
        nomorInduk: ' 12345678913 ',
        namaLengkap: 'Dewi Lestari',
        gelar: 'S.Pd.',
        email: 'dewi@contoh.test',
        noHp: '0812-0000 0005',
        jenisKelamin: 'P',
        unit: 'TK',
        jabatan: 'Wali Kelas',
      );
      expect(jsonDecode(dikirim.body), {
        'nomor_induk': '12345678913',
        'nama_lengkap': 'Dewi Lestari',
        'gelar': 'S.Pd.',
        'email': 'dewi@contoh.test',
        'no_hp': '081200000005',
        'jenis_kelamin': 'P',
        'unit': 'TK',
        'jabatan': 'Wali Kelas',
        'kata_sandi': '',
      });
      expect(hasil.sandiAwal, 'k7m2pq9x');
      expect(hasil.guru.idPengguna, 5);
    });

    test('ubah guru: id dikirim, kata sandi tidak', () async {
      late http.Request dikirim;
      final service = buatGuruPalsu((r) async {
        dikirim = r;
        return responJson(200, true, 'Data guru diperbarui.', {
          'guru': jsonGuruAdminContoh(),
        });
      });
      final hasil = await service.simpan(
        idPengguna: 2,
        nomorInduk: '12345678910',
        namaLengkap: 'Guru Contoh',
        gelar: 'S.Pd.',
        email: 'guru@contoh.test',
        noHp: '081200000002',
        jenisKelamin: 'L',
        unit: 'SD',
        jabatan: 'Guru Kelas',
        kataSandi: 'diabaikan',
      );
      final body = jsonDecode(dikirim.body) as Map<String, dynamic>;
      expect(body['id_pengguna'], 2);
      expect(body.containsKey('kata_sandi'), isFalse);
      expect(hasil.sandiAwal, isNull);
    });

    test('NIY/email ganda: pesan per kolom dari server', () async {
      final service = buatGuruPalsu(
        (_) async =>
            responJson(409, false, 'NIY ini sudah dipakai akun lain.', {
              'kesalahan': {
                'nomor_induk': 'NIY ini sudah dipakai akun lain.',
                'email': 'Email ini sudah dipakai akun lain.',
              },
            }),
      );
      await expectLater(
        service.simpan(
          nomorInduk: '12345678910',
          namaLengkap: 'Guru Baru',
          gelar: '',
          email: 'guru@contoh.test',
          noHp: '081200000009',
          jenisKelamin: 'L',
          unit: 'SD',
          jabatan: 'Guru Kelas',
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.kodeStatus, 'kode', 409)
              .having(
                (e) => e.kesalahan['email'],
                'email',
                'Email ini sudah dipakai akun lain.',
              ),
        ),
      );
    });

    test('ubah status & reset kata sandi', () async {
      final dikirim = <http.Request>[];
      final service = buatGuruPalsu((r) async {
        dikirim.add(r);
        if (r.url.path.endsWith('reset_sandi.php')) {
          return responJson(200, true, 'Kata sandi direset.', {
            'sandi_baru': 'h4kd8rmt',
          });
        }
        return responJson(200, true, 'Akun dinonaktifkan.', {
          'guru': jsonGuruAdminContoh(status: 'nonaktif'),
        });
      });

      final hasil = await service.ubahStatus(2, aktif: false);
      expect(jsonDecode(dikirim.first.body), {
        'id_pengguna': 2,
        'status': 'nonaktif',
      });
      expect(hasil.guru.aktif, isFalse);

      final (sandi, pesan) = await service.resetSandi(2);
      expect(dikirim.last.url.path, endsWith('admin/guru/reset_sandi.php'));
      expect(sandi, 'h4kd8rmt');
      expect(pesan, 'Kata sandi direset.');
    });
  });

  group('Dashboard admin', () {
    test('RingkasanDashboard membaca kehadiran, perhatian, dan cuti', () {
      final d = RingkasanDashboard.fromJson(
        jsonDashboardContoh(cutiMenunggu: 2),
      );
      expect(d.tanggal, DateTime(2026, 11, 23));
      expect(d.libur, isNull);
      expect(d.kehadiran.mapel, 12);
      expect(d.kehadiran.wajibAbsen, 10); // 12 mapel - 2 izin
      expect(d.kehadiran.diabsen, 6);
      expect(d.perluPerhatian.single.jamTampil, '08.00 - 09.20');
      expect(d.guruCuti.single.jenisTampil, 'Sakit');
      expect(d.guruAktif, 5);
      expect(d.cutiMenunggu, 2);
      expect(d.infoTerbit, 4);
    });

    test('hari libur', () {
      final d = RingkasanDashboard.fromJson(
        jsonDashboardContoh(libur: 'Hari Minggu', kosong: true),
      );
      expect(d.libur, 'Hari Minggu');
      expect(d.kehadiran.mapel, 0);
      expect(d.perluPerhatian, isEmpty);
    });

    test('DashboardService memanggil admin/dashboard.php', () async {
      final diminta = <Uri>[];
      final service = buatDashboardPalsu((r) async {
        diminta.add(r.url);
        return responJson(
          200,
          true,
          'Ringkasan dashboard.',
          jsonDashboardContoh(),
        );
      });
      final d = await service.ringkasan();
      expect(diminta.single.path, endsWith('admin/dashboard.php'));
      expect(d.kehadiran.guruMengajar, 4);
    });
  });
}
