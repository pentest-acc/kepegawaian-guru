import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../config/app_colors.dart';
import '../../models/absensi.dart';
import '../../models/data_guru.dart';
import '../../services/absen_service.dart';
import '../../services/api_service.dart';
import '../../services/guru_service.dart';
import '../../services/jadwal_service.dart';
import '../../services/profil_service.dart';
import '../../utils/pesan.dart';
import '../../widgets/avatar_pengguna.dart';
import '../../widgets/dialog_sandi.dart';
import '../../widgets/loading_overlay.dart';
import '../guru/riwayat_absen_screen.dart';
import 'admin_jadwal_guru_screen.dart';
import 'form_guru_screen.dart';

/// Admin: detail seorang guru — data kepegawaian, rekap kehadiran bulan
/// ini, jadwal, riwayat absen, reset kata sandi, dan aktif/nonaktifkan akun.
///
/// Halaman ditutup dengan `true` jika ada data yang berubah.
class DetailGuruScreen extends StatefulWidget {
  const DetailGuruScreen({
    super.key,
    required this.guru,
    this.guruService,
    this.profilService,
    this.absenService,
    this.jadwalService,
  });

  final GuruAdmin guru;
  final GuruService? guruService;
  final ProfilService? profilService;
  final AbsenService? absenService;
  final JadwalService? jadwalService;

  @override
  State<DetailGuruScreen> createState() => _DetailGuruScreenState();
}

class _DetailGuruScreenState extends State<DetailGuruScreen> {
  late final GuruService _service = widget.guruService ?? GuruService();
  late final AbsenService _absen = widget.absenService ?? AbsenService();
  late GuruAdmin _guru = widget.guru;

  bool _berubah = false;
  bool _memproses = false;
  String _teksProses = 'Mohon tunggu...';

  RiwayatBulan? _riwayat;
  bool _memuatRekap = true;

  @override
  void initState() {
    super.initState();
    _muatRekap();
  }

  Future<void> _muatRekap() async {
    setState(() => _memuatRekap = true);
    try {
      final data = await _absen.riwayat(
        DateTime.now(),
        idPengguna: _guru.idPengguna,
      );
      if (!mounted) return;
      setState(() {
        _riwayat = data;
        _memuatRekap = false;
      });
    } on ApiException {
      if (!mounted) return;
      setState(() => _memuatRekap = false);
    }
  }

  void _tutup() => Navigator.of(context).pop(_berubah);

  Future<void> _ubah() async {
    final hasil = await Navigator.of(context).push<HasilGuru>(
      MaterialPageRoute(
        builder: (_) => FormGuruScreen(guru: _guru, guruService: _service),
      ),
    );
    if (hasil == null || !mounted) return;
    setState(() {
      _guru = hasil.guru;
      _berubah = true;
    });
    tampilkanPesan(context, hasil.pesan);
  }

  Future<void> _bukaJadwal() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AdminJadwalGuruScreen(
          guru: _guru.ringkas,
          jadwalService: widget.jadwalService,
          absenService: widget.absenService,
        ),
      ),
    );
    _berubah = true; // jumlah jadwal mungkin berubah
  }

  void _bukaRiwayat() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RiwayatAbsenScreen(
          guru: _guru.ringkas,
          absenService: widget.absenService,
        ),
      ),
    );
  }

  Future<bool> _konfirmasi({
    required String judul,
    required String isi,
    required String tombol,
    bool bahaya = false,
  }) async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(judul),
        content: Text(isi),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: bahaya
                ? FilledButton.styleFrom(
                    backgroundColor: AppColors.merah,
                    foregroundColor: Colors.white,
                  )
                : null,
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(tombol),
          ),
        ],
      ),
    );
    return ya == true;
  }

  Future<void> _resetSandi() async {
    final ya = await _konfirmasi(
      judul: 'Reset kata sandi?',
      isi:
          'Kata sandi ${_guru.namaTampil} diganti dengan kata sandi baru '
          'dan guru dikeluarkan dari semua perangkat. Pakai ini jika guru '
          'lupa kata sandinya.',
      tombol: 'Reset',
    );
    if (!ya || !mounted) return;
    setState(() {
      _memproses = true;
      _teksProses = 'Membuat kata sandi baru...';
    });
    try {
      final (sandi, _) = await _service.resetSandi(_guru.idPengguna);
      if (!mounted) return;
      setState(() => _memproses = false);
      await tampilkanSandiBaru(
        context,
        judul: 'Kata sandi direset',
        nama: _guru.namaTampil,
        login: '${_guru.pengguna.email} atau NIY ${_guru.pengguna.nomorInduk}',
        sandi: sandi,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _memproses = false);
      tampilkanPesan(context, e.pesan, gagal: true);
    }
  }

  Future<void> _ubahStatus() async {
    final aktifkan = !_guru.aktif;
    final ya = await _konfirmasi(
      judul: aktifkan ? 'Aktifkan kembali akun?' : 'Nonaktifkan akun?',
      isi: aktifkan
          ? '${_guru.namaTampil} bisa login dan absen lagi.'
          : '${_guru.namaTampil} langsung keluar dari semua perangkat, tidak '
                'bisa login, dan tidak muncul di Monitoring Absensi. Riwayat '
                'absen dan cuti tetap tersimpan.',
      tombol: aktifkan ? 'Aktifkan' : 'Nonaktifkan',
      bahaya: !aktifkan,
    );
    if (!ya || !mounted) return;
    setState(() {
      _memproses = true;
      _teksProses = aktifkan ? 'Mengaktifkan akun...' : 'Menonaktifkan...';
    });
    try {
      final hasil = await _service.ubahStatus(
        _guru.idPengguna,
        aktif: aktifkan,
      );
      if (!mounted) return;
      setState(() {
        _guru = hasil.guru;
        _berubah = true;
        _memproses = false;
      });
      tampilkanPesan(context, hasil.pesan);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _memproses = false);
      tampilkanPesan(context, e.pesan, gagal: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _guru.pengguna;
    final lahir = [
      if (p.tempatLahir != null) p.tempatLahir!,
      if (p.tanggalLahirDate != null)
        DateFormat('d MMMM yyyy', 'id_ID').format(p.tanggalLahirDate!),
    ].join(', ');

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _tutup();
      },
      child: LoadingOverlay(
        sedangMemuat: _memproses,
        teks: _teksProses,
        child: Scaffold(
          backgroundColor: AppColors.putih,
          appBar: AppBar(
            leading: IconButton(
              tooltip: 'Kembali',
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: _tutup,
            ),
            title: const Text('Detail Guru'),
            actions: [
              IconButton(
                tooltip: 'Ubah data guru',
                onPressed: _ubah,
                icon: const Icon(Icons.edit_rounded),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              _kepala(),
              const SizedBox(height: 16),
              _rekap(),
              const SizedBox(height: 16),
              _Bagian(
                judul: 'Data Kepegawaian',
                children: [
                  _Baris('NIY', p.nomorInduk),
                  _Baris('Unit', p.unit ?? '-'),
                  _Baris('Jabatan', p.jabatan),
                  _Baris('Jenis kelamin', p.jenisKelaminTampil ?? '-'),
                  _Baris('Tempat, tgl. lahir', lahir.isEmpty ? '-' : lahir),
                  _Baris('Alamat', p.alamat ?? '-'),
                  _Baris(
                    'Terdaftar',
                    _guru.dibuatPada == null
                        ? '-'
                        : DateFormat(
                            'd MMMM yyyy',
                            'id_ID',
                          ).format(_guru.dibuatPada!),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _Bagian(
                judul: 'Kontak',
                children: [
                  _Baris('Email', p.email),
                  _Baris('Nomor HP', p.noHp ?? '-'),
                ],
              ),
              const SizedBox(height: 16),
              _Bagian(
                judul: 'Kelola',
                children: [
                  _Aksi(
                    ikon: Icons.calendar_month_rounded,
                    teks: 'Jadwal Mengajar',
                    keterangan:
                        '${_guru.jumlahJadwal} jam pelajaran per minggu',
                    onTap: _bukaJadwal,
                  ),
                  _Aksi(
                    ikon: Icons.manage_history_rounded,
                    teks: 'Riwayat Absen',
                    keterangan: 'Kalender kehadiran per bulan',
                    onTap: _bukaRiwayat,
                  ),
                  _Aksi(
                    ikon: Icons.lock_reset_rounded,
                    teks: 'Reset Kata Sandi',
                    keterangan: 'Jika guru lupa kata sandi',
                    onTap: _resetSandi,
                  ),
                  _Aksi(
                    ikon: _guru.aktif
                        ? Icons.person_off_outlined
                        : Icons.person_rounded,
                    teks: _guru.aktif ? 'Nonaktifkan Akun' : 'Aktifkan Kembali',
                    keterangan: _guru.aktif
                        ? 'Guru tidak bisa login (data tetap tersimpan)'
                        : 'Guru bisa login dan absen lagi',
                    warna: _guru.aktif ? AppColors.merah : AppColors.hijau,
                    onTap: _ubahStatus,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _kepala() {
    final p = _guru.pengguna;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [AppColors.navy, AppColors.navyTerang],
        ),
      ),
      child: Row(
        children: [
          AvatarPenggunaFoto(
            pengguna: p,
            profilService: widget.profilService,
            lebar: 68,
            tinggi: 78,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _guru.namaTampil,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${p.jabatan} • ${p.unit ?? '-'}',
                  style: const TextStyle(color: AppColors.mint, fontSize: 13),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: (_guru.aktif ? AppColors.mint : AppColors.merah)
                        .withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _guru.aktif ? 'Akun aktif' : 'Akun nonaktif',
                    style: TextStyle(
                      color: _guru.aktif
                          ? AppColors.mint
                          : const Color(0xFFFFA4A6),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _rekap() {
    final data = _riwayat;
    if (_memuatRekap && data == null) {
      return const _Bagian(
        judul: 'Kehadiran Bulan Ini',
        children: [
          Padding(
            padding: EdgeInsets.all(16),
            child: LinearProgressIndicator(minHeight: 2),
          ),
        ],
      );
    }
    if (data == null) return const SizedBox.shrink();

    final rekap = rekapRiwayat(
      data.hari,
      hariIni: data.hariIni,
      menitSekarang: data.menitSekarang,
    );
    final persen = rekap.mapelSelesai == 0
        ? null
        : (rekap.mapelDiabsen * 100 / rekap.mapelSelesai).round();
    final judul =
        'Kehadiran ${DateFormat('MMMM yyyy', 'id_ID').format(data.bulan)}';

    return _Bagian(
      judul: judul,
      tambahan: persen == null
          ? null
          : Text(
              '$persen%',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: persen >= 90
                    ? AppColors.hijau
                    : (persen >= 75
                          ? const Color(0xFFB7791F)
                          : AppColors.merah),
              ),
            ),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
          child: Row(
            children: [
              _Angka('Diabsen', rekap.mapelDiabsen, AppColors.hijau),
              _Angka('Terlambat', rekap.kaliTerlambat, const Color(0xFFB7791F)),
              _Angka('Tidak absen', rekap.mapelTidakDiabsen, AppColors.merah),
              _Angka('Hari izin', rekap.hariIzin, const Color(0xFF2B7BC4)),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Text(
            'Dihitung per mapel sampai hari ini (izin/sakit/cuti tidak '
            'mengurangi persentase).',
            style: TextStyle(fontSize: 11.5, color: AppColors.teksAbu),
          ),
        ),
      ],
    );
  }
}

class _Bagian extends StatelessWidget {
  const _Bagian({required this.judul, required this.children, this.tambahan});

  final String judul;
  final List<Widget> children;
  final Widget? tambahan;

  @override
  Widget build(BuildContext context) {
    // Material (bukan Container berwarna) agar efek sentuh ListTile terlihat
    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.garis),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    judul,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.teks,
                    ),
                  ),
                ),
                ?tambahan,
              ],
            ),
          ),
          ...children,
        ],
      ),
    );
  }
}

class _Baris extends StatelessWidget {
  const _Baris(this.label, this.nilai);

  final String label;
  final String nilai;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 118,
            child: Text(
              label,
              style: const TextStyle(fontSize: 12.5, color: AppColors.teksAbu),
            ),
          ),
          Expanded(
            child: SelectableText(
              nilai,
              style: const TextStyle(fontSize: 13, color: AppColors.teks),
            ),
          ),
        ],
      ),
    );
  }
}

class _Angka extends StatelessWidget {
  const _Angka(this.label, this.angka, this.warna);

  final String label;
  final int angka;
  final Color warna;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            '$angka',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: warna,
            ),
          ),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11, color: AppColors.teksAbu),
          ),
        ],
      ),
    );
  }
}

class _Aksi extends StatelessWidget {
  const _Aksi({
    required this.ikon,
    required this.teks,
    required this.keterangan,
    required this.onTap,
    this.warna = AppColors.navyTerang,
  });

  final IconData ikon;
  final String teks;
  final String keterangan;
  final VoidCallback onTap;
  final Color warna;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Icon(ikon, color: warna),
      title: Text(
        teks,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: warna == AppColors.navyTerang ? AppColors.teks : warna,
        ),
      ),
      subtitle: Text(keterangan, style: const TextStyle(fontSize: 12)),
      trailing: const Icon(Icons.chevron_right_rounded),
    );
  }
}
