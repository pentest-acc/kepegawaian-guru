/// File lampiran pada info kegiatan (mis. PDF jadwal).
class LampiranInfo {
  const LampiranInfo({required this.nama, required this.url});

  final String nama;
  final String url;

  factory LampiranInfo.fromJson(Map<String, dynamic> json) =>
      LampiranInfo(nama: json['nama'].toString(), url: json['url'].toString());
}

/// Data satu info kegiatan, sesuai tabel `info_kegiatan` di database.
class InfoKegiatan {
  const InfoKegiatan({
    required this.idInfo,
    required this.judul,
    required this.isi,
    required this.kategori,
    required this.tanggalKegiatan,
    required this.dibuatPada,
    this.jamKegiatan,
    this.lampiran,
    this.penting = false,
  });

  final int idInfo;
  final String judul;
  final String isi;

  /// Pengumuman, Rapat, Acara, Libur, atau Lainnya.
  final String kategori;

  /// Tanggal kegiatan berlangsung.
  final DateTime tanggalKegiatan;

  /// Jam mulai kegiatan "HH:MM" (null = sepanjang hari).
  final String? jamKegiatan;

  /// Waktu info dibuat/diumumkan oleh admin.
  final DateTime dibuatPada;

  final LampiranInfo? lampiran;

  /// true jika guru menandai info ini dengan bintang.
  final bool penting;

  /// "08.00" (format jam Indonesia) atau null jika sepanjang hari.
  String? get jamTampil => jamKegiatan?.replaceAll(':', '.');

  /// Info dihapus otomatis [hari] hari setelah kegiatan. Info tanpa jam
  /// dianggap berlangsung sampai pukul 23.59 (aturan yang sama di backend).
  static DateTime waktuHapusOtomatis(
    DateTime tanggal,
    String? jam, {
    int hari = 2,
  }) {
    final bagian = (jam ?? '23:59').split(':');
    return DateTime(
      tanggal.year,
      tanggal.month,
      tanggal.day + hari,
      int.parse(bagian[0]),
      int.parse(bagian[1]),
    );
  }

  InfoKegiatan copyWith({bool? penting}) => InfoKegiatan(
    idInfo: idInfo,
    judul: judul,
    isi: isi,
    kategori: kategori,
    tanggalKegiatan: tanggalKegiatan,
    jamKegiatan: jamKegiatan,
    dibuatPada: dibuatPada,
    lampiran: lampiran,
    penting: penting ?? this.penting,
  );

  factory InfoKegiatan.fromJson(Map<String, dynamic> json) {
    final lampiran = json['lampiran'];
    final penting = json['penting'];
    final jam = json['jam_kegiatan']?.toString() ?? '';

    return InfoKegiatan(
      idInfo: int.parse(json['id_info'].toString()),
      judul: json['judul'].toString(),
      isi: json['isi']?.toString() ?? '',
      kategori: json['kategori']?.toString() ?? 'Lainnya',
      tanggalKegiatan: DateTime.parse(json['tanggal_kegiatan'].toString()),
      jamKegiatan: jam.length >= 5 ? jam.substring(0, 5) : null,
      dibuatPada: DateTime.parse(json['dibuat_pada'].toString()),
      lampiran: lampiran is Map<String, dynamic>
          ? LampiranInfo.fromJson(lampiran)
          : null,
      penting: penting == true || penting == 1 || penting == '1',
    );
  }
}

/// Info kegiatan versi admin (menu Kelola Info), termasuk draf.
class InfoKegiatanAdmin {
  const InfoKegiatanAdmin({
    required this.info,
    required this.terbit,
    required this.hapusOtomatis,
    this.waktuHapus,
    this.dibuatOleh,
    this.jumlahPenting = 0,
  });

  final InfoKegiatan info;

  /// true = tampil di aplikasi guru, false = masih draf.
  final bool terbit;

  /// Dihapus otomatis 2 hari setelah kegiatan.
  final bool hapusOtomatis;

  /// Kapan info dihapus otomatis (null jika tidak dihapus otomatis).
  final DateTime? waktuHapus;

  /// Nama admin yang membuat info.
  final String? dibuatOleh;

  /// Jumlah guru yang menandai info ini penting (bintang).
  final int jumlahPenting;

  int get idInfo => info.idInfo;

  factory InfoKegiatanAdmin.fromJson(Map<String, dynamic> json) {
    final otomatis = json['hapus_otomatis'];
    final hapus = json['waktu_hapus']?.toString();
    return InfoKegiatanAdmin(
      info: InfoKegiatan.fromJson(json),
      terbit: json['status']?.toString() != 'draf',
      hapusOtomatis: otomatis == true || otomatis == 1 || otomatis == '1',
      waktuHapus: hapus == null ? null : DateTime.tryParse(hapus),
      dibuatOleh: json['dibuat_oleh']?.toString(),
      jumlahPenting: int.tryParse('${json['jumlah_penting'] ?? 0}') ?? 0,
    );
  }
}

/// Hasil daftar info untuk admin + jumlah per status.
class DaftarInfoAdmin {
  const DaftarInfoAdmin({
    required this.info,
    required this.jumlahSemua,
    required this.jumlahTerbit,
    required this.jumlahDraf,
    this.baruDihapus = 0,
    this.hapusSetelahHari = 2,
  });

  final List<InfoKegiatanAdmin> info;
  final int jumlahSemua;
  final int jumlahTerbit;
  final int jumlahDraf;

  /// Info lama yang baru saja dihapus otomatis saat daftar dimuat.
  final int baruDihapus;
  final int hapusSetelahHari;

  factory DaftarInfoAdmin.fromJson(Map<String, dynamic> json) {
    final jumlah = (json['jumlah'] as Map?) ?? const {};
    int angka(Object? n) => int.tryParse('${n ?? 0}') ?? 0;
    return DaftarInfoAdmin(
      info: (json['info'] as List)
          .map((e) => InfoKegiatanAdmin.fromJson(e as Map<String, dynamic>))
          .toList(),
      jumlahSemua: angka(jumlah['semua']),
      jumlahTerbit: angka(jumlah['terbit']),
      jumlahDraf: angka(jumlah['draf']),
      baruDihapus: angka(json['baru_dihapus']),
      hapusSetelahHari: angka(json['hapus_setelah_hari'] ?? 2),
    );
  }
}
