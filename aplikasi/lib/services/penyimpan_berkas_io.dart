import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

/// Android: buka menu bagikan (simpan ke File/Drive, kirim ke WhatsApp, dll.).
Future<String> simpanBerkas(
  Uint8List bytes,
  String namaFile,
  String mime,
) async {
  final hasil = await SharePlus.instance.share(
    ShareParams(
      files: [XFile.fromData(bytes, mimeType: mime, name: namaFile)],
      fileNameOverrides: [namaFile],
      subject: namaFile,
    ),
  );
  return switch (hasil.status) {
    ShareResultStatus.dismissed => 'Batal menyimpan $namaFile.',
    _ => '$namaFile siap disimpan / dibagikan.',
  };
}
