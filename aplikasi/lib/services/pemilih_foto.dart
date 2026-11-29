import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

/// Foto yang dipilih pengguna (dari kamera atau galeri).
class FotoTerpilih {
  const FotoTerpilih({required this.bytes, required this.namaFile});

  final Uint8List bytes;
  final String namaFile;
}

/// Mengambil foto dari kamera atau galeri (lampiran cuti, foto profil).
/// Dibuat sebagai kelas terpisah agar bisa diganti saat pengujian.
abstract class PemilihFoto {
  const PemilihFoto();

  /// null jika pengguna membatalkan.
  /// [maksSisi] = sisi terpanjang foto setelah diperkecil (piksel).
  /// [kameraDepan] = pakai kamera depan (selfie) jika tersedia.
  Future<FotoTerpilih?> ambil({
    required bool dariKamera,
    double maksSisi = 1800,
    bool kameraDepan = false,
  });
}

class PemilihFotoPerangkat extends PemilihFoto {
  PemilihFotoPerangkat({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<FotoTerpilih?> ambil({
    required bool dariKamera,
    double maksSisi = 1800,
    bool kameraDepan = false,
  }) async {
    final file = await _picker.pickImage(
      source: dariKamera ? ImageSource.camera : ImageSource.gallery,
      preferredCameraDevice: kameraDepan
          ? CameraDevice.front
          : CameraDevice.rear,
      // Diperkecil agar cepat diunggah tetapi tetap jelas
      maxWidth: maksSisi,
      maxHeight: maksSisi,
      imageQuality: 85,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    // Di browser, foto yang diperkecil diberi awalan "scaled_"
    final nama = file.name.contains('.')
        ? file.name.replaceFirst(RegExp(r'^scaled_'), '')
        : 'foto.jpg';
    return FotoTerpilih(bytes: bytes, namaFile: nama);
  }
}
