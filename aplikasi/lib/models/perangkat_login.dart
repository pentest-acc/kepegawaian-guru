/// Satu perangkat (HP / browser) yang sedang login dengan akun ini.
class PerangkatLogin {
  const PerangkatLogin({
    required this.idToken,
    required this.perangkat,
    required this.dibuatPada,
    required this.kedaluwarsaPada,
    this.ini = false,
  });

  final int idToken;

  /// "Android", "Web", "iOS", ...
  final String perangkat;

  /// Waktu login di perangkat tersebut.
  final DateTime dibuatPada;

  /// Setelah waktu ini perangkat harus login ulang.
  final DateTime kedaluwarsaPada;

  /// true = perangkat yang sedang dipakai sekarang.
  final bool ini;

  factory PerangkatLogin.fromJson(Map<String, dynamic> json) => PerangkatLogin(
    idToken: json['id_token'] as int,
    perangkat: json['perangkat'] as String,
    dibuatPada: DateTime.parse(json['dibuat_pada'] as String),
    kedaluwarsaPada: DateTime.parse(json['kedaluwarsa_pada'] as String),
    ini: json['ini'] as bool? ?? false,
  );
}
