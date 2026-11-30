import 'dart:typed_data';

import 'penyimpan_berkas_io.dart'
    if (dart.library.js_interop) 'penyimpan_berkas_web.dart'
    as platform;

/// Menyimpan file buatan aplikasi (laporan PDF/Excel) ke perangkat.
/// - Web (Chrome): file langsung terunduh ke folder Unduhan (Downloads).
/// - Android: muncul menu bagikan untuk menyimpan ke File/Drive atau
///   mengirim lewat WhatsApp/email.
/// Dibuat sebagai kelas terpisah agar bisa diganti saat pengujian.
abstract class PenyimpanBerkas {
  const PenyimpanBerkas();

  /// Mengembalikan pesan untuk ditampilkan ke pengguna.
  Future<String> simpan(Uint8List bytes, String namaFile, String mime);
}

class PenyimpanBerkasPerangkat extends PenyimpanBerkas {
  const PenyimpanBerkasPerangkat();

  @override
  Future<String> simpan(Uint8List bytes, String namaFile, String mime) =>
      platform.simpanBerkas(bytes, namaFile, mime);
}

const String mimePdf = 'application/pdf';
const String mimeExcel =
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
