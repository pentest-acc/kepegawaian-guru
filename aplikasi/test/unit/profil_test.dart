import 'package:flutter_test/flutter_test.dart';
import 'package:kepegawaian_guru/models/absensi.dart';
import 'package:kepegawaian_guru/models/pengguna.dart';
import 'package:kepegawaian_guru/models/perangkat_login.dart';

import '../helpers.dart';

void main() {
  group('Profil pengguna', () {
    test('Kelengkapan profil dan data tampilan', () {
      final p = Pengguna.fromJson(jsonGuruContoh);
      expect(p.jenisKelaminTampil, 'Laki-laki');
      expect(p.tanggalLahirDate, isNull);
      expect(p.dataBelumLengkap, [
        'Foto profil',
        'Tempat lahir',
        'Tanggal lahir',
        'Alamat',
      ]);
      expect(p.persenLengkap, 33);

      final lengkap = Pengguna.fromJson({
        ...jsonGuruContoh,
        'jenis_kelamin': 'P',
        'tempat_lahir': 'Bekasi',
        'tanggal_lahir': '1990-05-12',
        'alamat': 'Jl. Melati No. 5',
        'foto': 'profil/2-abc.jpg',
      });
      expect(lengkap.jenisKelaminTampil, 'Perempuan');
      expect(lengkap.tanggalLahirDate, DateTime(1990, 5, 12));
      expect(lengkap.dataBelumLengkap, isEmpty);
      expect(lengkap.persenLengkap, 100);
    });

    test('Perangkat yang login', () {
      final p = PerangkatLogin.fromJson({
        'id_token': 7,
        'perangkat': 'Android',
        'dibuat_pada': '2026-11-26 09:12:00',
        'kedaluwarsa_pada': '2026-12-26 09:12:00',
        'ini': true,
      });
      expect(p.idToken, 7);
      expect(p.ini, isTrue);
      expect(p.dibuatPada, DateTime(2026, 11, 26, 9, 12));
    });
  });

  group('Pengingat absen di Beranda', () {
    PengingatAbsen? pengingat(
      String jam, {
      List<Map<String, dynamic>>? mapel,
      String? libur,
      String? cuti,
    }) => pengingatAbsen(
      InfoAbsenHariIni.fromJson({
        ...jsonHariIniContoh(jam: jam, mapel: mapel, libur: libur),
        'cuti': cuti,
      }),
    );

    test('Tidak ada pengingat saat libur, cuti, atau tanpa jadwal', () {
      expect(pengingat('07:20:00', libur: 'Hari Minggu'), isNull);
      expect(pengingat('07:20:00', cuti: 'sakit'), isNull);
      expect(pengingat('07:20:00', mapel: const []), isNull);
    });

    test('Absen sudah dibuka: "Saatnya absen"', () {
      final p = pengingat('07:20:00')!;
      expect(p.jenis, JenisPengingat.sekarang);
      expect(p.mapel!.jamMulai, '07:30');
      expect(p.sisa, 2);
    });

    test('Belum dibuka: "Absen berikutnya" beserta jam bukanya', () {
      final p = pengingat('06:50:00')!;
      expect(p.jenis, JenisPengingat.berikutnya);
      expect(p.jamBuka, '07.00');

      // Mapel 1 sudah diabsen, mapel 2 (09.30) dibuka 09.00
      final setelahMapel1 = pengingat(
        '08:10:00',
        mapel: [
          jsonMapelContoh(absensi: jsonAbsensiContoh()),
          jsonMapelContoh(idJadwal: 2, mulai: '09:30', selesai: '10:40'),
        ],
      )!;
      expect(setelahMapel1.jenis, JenisPengingat.berikutnya);
      expect(setelahMapel1.mapel!.idJadwal, 2);
      expect(setelahMapel1.jamBuka, '09.00');
      expect(setelahMapel1.sisa, 1);
    });

    test('Mapel yang sudah selesai tetap diingatkan (masih bisa absen)', () {
      final p = pengingat('09:10:00')!;
      expect(p.jenis, JenisPengingat.sekarang);
      expect(p.mapel!.idJadwal, 1);
    });

    test('Semua mapel sudah diabsen', () {
      final p = pengingat(
        '11:00:00',
        mapel: [
          jsonMapelContoh(absensi: jsonAbsensiContoh()),
          jsonMapelContoh(
            idJadwal: 2,
            mulai: '09:30',
            selesai: '10:40',
            absensi: jsonAbsensiContoh(id: 8, idJadwal: 2, jamAbsen: '09:25'),
          ),
        ],
      )!;
      expect(p.jenis, JenisPengingat.selesai);
    });
  });
}
