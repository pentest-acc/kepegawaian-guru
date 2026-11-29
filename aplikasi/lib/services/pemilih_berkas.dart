import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

/// File yang dipilih admin dari penyimpanan perangkat (mis. lampiran info).
class BerkasTerpilih {
  const BerkasTerpilih({required this.bytes, required this.namaFile});

  final Uint8List bytes;
  final String namaFile;

  int get ukuran => bytes.length;

  /// "pdf", "docx", ... (huruf kecil, tanpa titik).
  String get ekstensi =>
      namaFile.contains('.') ? namaFile.split('.').last.toLowerCase() : '';
}

/// Memilih satu file dari perangkat. Dibuat sebagai kelas terpisah agar
/// bisa diganti saat pengujian.
abstract class PemilihBerkas {
  const PemilihBerkas();

  /// null jika pengguna membatalkan. [ekstensi] = jenis file yang boleh
  /// dipilih, mis. ['pdf', 'jpg'].
  Future<BerkasTerpilih?> ambil({required List<String> ekstensi});
}

class PemilihBerkasPerangkat extends PemilihBerkas {
  const PemilihBerkasPerangkat();

  @override
  Future<BerkasTerpilih?> ambil({required List<String> ekstensi}) async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ekstensi,
    );
    if (file == null) return null;
    return BerkasTerpilih(bytes: await file.readAsBytes(), namaFile: file.name);
  }
}
