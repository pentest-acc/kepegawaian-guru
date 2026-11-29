import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

/// Web: buat tautan unduhan sementara lalu "klik" otomatis.
Future<String> simpanBerkas(
  Uint8List bytes,
  String namaFile,
  String mime,
) async {
  final blob = web.Blob(
    <JSAny>[bytes.toJS].toJS,
    web.BlobPropertyBag(type: mime),
  );
  final url = web.URL.createObjectURL(blob);
  final tautan = web.HTMLAnchorElement()
    ..href = url
    ..download = namaFile
    ..style.display = 'none';
  web.document.body?.appendChild(tautan);
  tautan.click();
  tautan.remove();
  Future<void>.delayed(
    const Duration(seconds: 5),
    () => web.URL.revokeObjectURL(url),
  );
  return '$namaFile diunduh. Cek folder Unduhan (Downloads).';
}
