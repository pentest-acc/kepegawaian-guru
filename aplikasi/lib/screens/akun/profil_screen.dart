import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../config/app_colors.dart';
import '../../models/pengguna.dart';
import '../../services/api_service.dart';
import '../../services/auth_service.dart';
import '../../services/pemilih_foto.dart';
import '../../services/profil_service.dart';
import '../../utils/pesan.dart';
import '../../widgets/avatar_pengguna.dart';
import '../../widgets/loading_overlay.dart';
import '../../widgets/tombol_utama.dart';
import 'edit_profil_screen.dart';
import 'pengaturan_screen.dart';

/// Halaman Profil (guru & admin): foto, data kepegawaian (diatur admin),
/// data pribadi & kontak (bisa diubah sendiri).
class ProfilScreen extends StatefulWidget {
  const ProfilScreen({
    super.key,
    required this.pengguna,
    this.onBerubah,
    this.profilService,
    this.authService,
    this.pemilihFoto,
  });

  final Pengguna pengguna;

  /// Dipanggil setiap kali data pengguna berubah (untuk Beranda/Dashboard).
  final ValueChanged<Pengguna>? onBerubah;
  final ProfilService? profilService;
  final AuthService? authService;
  final PemilihFoto? pemilihFoto;

  @override
  State<ProfilScreen> createState() => _ProfilScreenState();
}

class _ProfilScreenState extends State<ProfilScreen> {
  late Pengguna _pengguna = widget.pengguna;
  late final ProfilService _service = widget.profilService ?? ProfilService();
  late final PemilihFoto _pemilih =
      widget.pemilihFoto ?? PemilihFotoPerangkat();
  bool _menyimpanFoto = false;

  void _berubah(Pengguna baru) {
    setState(() => _pengguna = baru);
    widget.onBerubah?.call(baru);
  }

  Future<void> _ubahProfil() async {
    final baru = await Navigator.of(context).push<Pengguna>(
      MaterialPageRoute(
        builder: (_) =>
            EditProfilScreen(pengguna: _pengguna, profilService: _service),
      ),
    );
    if (baru == null || !mounted) return;
    _berubah(baru);
    tampilkanPesan(context, 'Profil berhasil disimpan.');
  }

  void _bukaPengaturan() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PengaturanScreen(
          pengguna: _pengguna,
          profilService: _service,
          authService: widget.authService,
          onBerubah: _berubah,
        ),
      ),
    );
  }

  Future<void> _gantiFoto() async {
    final pilihan = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                'Foto profil',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_rounded),
              title: const Text('Ambil foto dengan kamera'),
              onTap: () => Navigator.of(context).pop('kamera'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded),
              title: const Text('Pilih dari galeri'),
              onTap: () => Navigator.of(context).pop('galeri'),
            ),
            if (_pengguna.foto != null)
              ListTile(
                leading: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.merah,
                ),
                title: const Text(
                  'Hapus foto',
                  style: TextStyle(color: AppColors.merah),
                ),
                onTap: () => Navigator.of(context).pop('hapus'),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (pilihan == null || !mounted) return;

    if (pilihan == 'hapus') {
      await _simpanFoto(() => _service.hapusFoto(), 'Foto profil dihapus.');
      return;
    }

    FotoTerpilih? foto;
    try {
      foto = await _pemilih.ambil(
        dariKamera: pilihan == 'kamera',
        maksSisi: 800,
        kameraDepan: true,
      );
    } catch (_) {
      if (!mounted) return;
      tampilkanPesan(
        context,
        pilihan == 'kamera'
            ? 'Kamera tidak bisa dibuka. Izinkan akses kamera atau pilih dari galeri.'
            : 'Galeri tidak bisa dibuka.',
        gagal: true,
      );
      return;
    }
    if (foto == null || !mounted) return;
    if (foto.bytes.length > 3 * 1024 * 1024) {
      tampilkanPesan(context, 'Ukuran foto maksimal 3 MB.', gagal: true);
      return;
    }
    final terpilih = foto;
    await _simpanFoto(
      () => _service.unggahFoto(terpilih),
      'Foto profil diperbarui.',
    );
  }

  Future<void> _simpanFoto(
    Future<Pengguna> Function() aksi,
    String pesan,
  ) async {
    setState(() => _menyimpanFoto = true);
    try {
      final baru = await aksi();
      if (!mounted) return;
      setState(() => _menyimpanFoto = false);
      _berubah(baru);
      tampilkanPesan(context, pesan);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _menyimpanFoto = false);
      tampilkanPesan(context, e.pesan, gagal: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _pengguna;
    final lahir = p.tanggalLahirDate;
    final tempatTanggal = [
      if (p.tempatLahir != null) p.tempatLahir!,
      if (lahir != null) DateFormat('d MMMM yyyy', 'id_ID').format(lahir),
    ].join(', ');

    return LoadingOverlay(
      sedangMemuat: _menyimpanFoto,
      teks: 'Menyimpan foto...',
      child: Scaffold(
        backgroundColor: AppColors.putih,
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Kembali',
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          title: const Text('Profil'),
          actions: [
            IconButton(
              tooltip: 'Pengaturan',
              icon: const Icon(Icons.settings_rounded),
              onPressed: _bukaPengaturan,
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            _HeaderProfil(
              pengguna: p,
              profilService: _service,
              onGantiFoto: _gantiFoto,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (p.dataBelumLengkap.isNotEmpty) ...[
                    _KartuKelengkapan(pengguna: p, onLengkapi: _ubahProfil),
                    const SizedBox(height: 14),
                  ],
                  _Bagian(
                    judul: 'Kepegawaian',
                    keterangan: 'Diatur oleh admin',
                    baris: [
                      _Baris(
                        Icons.badge_rounded,
                        'Nomor Induk Yayasan',
                        p.nomorInduk,
                      ),
                      _Baris(Icons.work_rounded, 'Jabatan', p.jabatan),
                      if (!p.isAdmin)
                        _Baris(Icons.apartment_rounded, 'Unit', p.unit),
                      _Baris(
                        Icons.verified_user_rounded,
                        'Status akun',
                        p.status == 'aktif' ? 'Aktif' : 'Nonaktif',
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _Bagian(
                    judul: 'Data Pribadi',
                    baris: [
                      _Baris(
                        Icons.wc_rounded,
                        'Jenis kelamin',
                        p.jenisKelaminTampil,
                      ),
                      _Baris(
                        Icons.cake_rounded,
                        'Tempat, tanggal lahir',
                        tempatTanggal.isEmpty ? null : tempatTanggal,
                      ),
                      _Baris(Icons.home_rounded, 'Alamat', p.alamat),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _Bagian(
                    judul: 'Kontak',
                    baris: [
                      _Baris(Icons.email_rounded, 'Email', p.email),
                      _Baris(
                        Icons.phone_android_rounded,
                        'Nomor HP / WhatsApp',
                        p.noHp,
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  TombolUtama(
                    teks: 'Ubah Profil',
                    ikon: Icons.edit_rounded,
                    onPressed: _ubahProfil,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderProfil extends StatelessWidget {
  const _HeaderProfil({
    required this.pengguna,
    required this.profilService,
    required this.onGantiFoto,
  });

  final Pengguna pengguna;
  final ProfilService profilService;
  final VoidCallback onGantiFoto;

  @override
  Widget build(BuildContext context) {
    final p = pengguna;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF040029), Color(0xFF0B0068)],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(26)),
      ),
      child: Column(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              GestureDetector(
                onTap: onGantiFoto,
                child: AvatarPenggunaFoto(
                  pengguna: p,
                  profilService: profilService,
                  lebar: 108,
                  tinggi: 108,
                  bulat: true,
                ),
              ),
              Positioned(
                right: -2,
                bottom: 2,
                child: Material(
                  color: AppColors.mint,
                  shape: const CircleBorder(
                    side: BorderSide(color: Colors.white, width: 2),
                  ),
                  child: IconButton(
                    tooltip: 'Ganti foto profil',
                    onPressed: onGantiFoto,
                    iconSize: 18,
                    constraints: const BoxConstraints.tightFor(
                      width: 36,
                      height: 36,
                    ),
                    padding: EdgeInsets.zero,
                    icon: const Icon(
                      Icons.photo_camera_rounded,
                      color: AppColors.navy,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            p.namaTampil,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            [
              p.jabatan,
              if (!p.isAdmin && p.unit != null) 'Unit ${p.unit}',
            ].join(' • '),
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.75),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'NIY ${p.nomorInduk}',
              style: const TextStyle(
                color: AppColors.mint,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Ajakan melengkapi profil beserta persentasenya.
class _KartuKelengkapan extends StatelessWidget {
  const _KartuKelengkapan({required this.pengguna, required this.onLengkapi});

  final Pengguna pengguna;
  final VoidCallback onLengkapi;

  @override
  Widget build(BuildContext context) {
    final persen = pengguna.persenLengkap;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7E6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF5D08A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.task_alt_rounded, color: Color(0xFFB7791F)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Profil $persen% lengkap',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF8A4B08),
                  ),
                ),
              ),
              TextButton(onPressed: onLengkapi, child: const Text('Lengkapi')),
            ],
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: persen / 100,
              minHeight: 7,
              color: const Color(0xFFE39A0E),
              backgroundColor: const Color(0xFFF5E3BF),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Belum diisi: ${pengguna.dataBelumLengkap.join(', ')}.',
            style: const TextStyle(fontSize: 12, color: Color(0xFF8A4B08)),
          ),
        ],
      ),
    );
  }
}

class _Baris {
  const _Baris(this.ikon, this.label, this.nilai);

  final IconData ikon;
  final String label;

  /// null = belum diisi.
  final String? nilai;
}

class _Bagian extends StatelessWidget {
  const _Bagian({required this.judul, required this.baris, this.keterangan});

  final String judul;
  final String? keterangan;
  final List<_Baris> baris;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.garis),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  judul,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.teks,
                  ),
                ),
              ),
              if (keterangan != null)
                Text(
                  keterangan!,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.teksAbu,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          for (final b in baris)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(b.ikon, size: 20, color: AppColors.navyTerang),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          b.label,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.teksAbu,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          b.nilai ?? 'Belum diisi',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: b.nilai == null
                                ? FontWeight.w400
                                : FontWeight.w500,
                            fontStyle: b.nilai == null
                                ? FontStyle.italic
                                : FontStyle.normal,
                            color: b.nilai == null
                                ? AppColors.teksAbu
                                : AppColors.teks,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
