import 'package:flutter/material.dart';

import '../../config/app_colors.dart';
import '../../config/app_info.dart';
import '../../config/app_routes.dart';
import '../../models/pengguna.dart';
import '../../services/api_service.dart';
import '../../services/auth_service.dart';
import '../../services/profil_service.dart';
import '../../utils/pesan.dart';
import '../../widgets/loading_overlay.dart';
import 'perangkat_screen.dart';
import 'tentang_screen.dart';
import 'ubah_sandi_screen.dart';

/// Halaman Pengaturan (guru & admin): keamanan akun, pengingat absen
/// (khusus guru), tentang aplikasi, dan keluar.
class PengaturanScreen extends StatefulWidget {
  const PengaturanScreen({
    super.key,
    required this.pengguna,
    this.onBerubah,
    this.profilService,
    this.authService,
  });

  final Pengguna pengguna;
  final ValueChanged<Pengguna>? onBerubah;
  final ProfilService? profilService;
  final AuthService? authService;

  @override
  State<PengaturanScreen> createState() => _PengaturanScreenState();
}

class _PengaturanScreenState extends State<PengaturanScreen> {
  late Pengguna _pengguna = widget.pengguna;
  late final ProfilService _service = widget.profilService ?? ProfilService();
  late final AuthService _auth = widget.authService ?? AuthService();
  bool _menyimpanPengingat = false;
  bool _sedangKeluar = false;

  Future<void> _ubahPengingat(bool aktif) async {
    setState(() => _menyimpanPengingat = true);
    try {
      final baru = await _service.simpanPengingat(aktif);
      if (!mounted) return;
      setState(() {
        _pengguna = baru;
        _menyimpanPengingat = false;
      });
      widget.onBerubah?.call(baru);
      tampilkanPesan(
        context,
        aktif ? 'Pengingat absen dinyalakan.' : 'Pengingat absen dimatikan.',
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _menyimpanPengingat = false);
      tampilkanPesan(context, e.pesan, gagal: true);
    }
  }

  void _buka(Widget halaman) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => halaman));

  Future<void> _keluar() async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.logout_rounded, color: AppColors.merah),
        title: const Text('Keluar dari aplikasi?'),
        content: const Text(
          'Kamu perlu login lagi untuk membuka aplikasi di perangkat ini.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.merah,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (yakin != true || !mounted) return;
    setState(() => _sedangKeluar = true);
    await _auth.logout();
    if (!mounted) return;
    Navigator.of(
      context,
    ).pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    return LoadingOverlay(
      sedangMemuat: _sedangKeluar,
      teks: 'Sedang keluar...',
      child: Scaffold(
        backgroundColor: AppColors.putih,
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Kembali',
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          title: const Text('Pengaturan'),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            const _Judul('Keamanan Akun'),
            _Kartu(
              children: [
                _Menu(
                  ikon: Icons.lock_reset_rounded,
                  judul: 'Ubah kata sandi',
                  keterangan: 'Ganti kata sandi untuk masuk ke aplikasi',
                  onTap: () => _buka(UbahSandiScreen(profilService: _service)),
                ),
                const Divider(height: 1, indent: 56),
                _Menu(
                  ikon: Icons.devices_rounded,
                  judul: 'Perangkat yang login',
                  keterangan: 'Lihat & keluarkan akun dari HP/browser lain',
                  onTap: () => _buka(PerangkatScreen(profilService: _service)),
                ),
              ],
            ),
            if (!_pengguna.isAdmin) ...[
              const SizedBox(height: 20),
              const _Judul('Absen'),
              _Kartu(
                children: [
                  SwitchListTile(
                    key: const Key('saklar-pengingat'),
                    contentPadding: const EdgeInsets.fromLTRB(16, 4, 12, 4),
                    secondary: const Icon(
                      Icons.notifications_active_rounded,
                      color: AppColors.navyTerang,
                    ),
                    title: const Text(
                      'Pengingat absen di Beranda',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: const Text(
                      'Tampilkan kartu pengingat mapel yang perlu diabsen '
                      'hari ini.',
                      style: TextStyle(fontSize: 12),
                    ),
                    value: _pengguna.notifikasiAktif,
                    onChanged: _menyimpanPengingat ? null : _ubahPengingat,
                  ),
                ],
              ),
            ],
            const SizedBox(height: 20),
            const _Judul('Lainnya'),
            _Kartu(
              children: [
                _Menu(
                  ikon: Icons.info_outline_rounded,
                  judul: 'Tentang aplikasi',
                  keterangan: 'Versi ${AppInfo.versi}',
                  onTap: () => _buka(const TentangScreen()),
                ),
              ],
            ),
            const SizedBox(height: 28),
            OutlinedButton.icon(
              onPressed: _keluar,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.merah,
                side: const BorderSide(color: AppColors.merah),
                minimumSize: const Size(0, 50),
              ),
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Keluar'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Judul extends StatelessWidget {
  const _Judul(this.teks);

  final String teks;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        teks,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppColors.teksAbu,
        ),
      ),
    );
  }
}

class _Kartu extends StatelessWidget {
  const _Kartu({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.garis),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _Menu extends StatelessWidget {
  const _Menu({
    required this.ikon,
    required this.judul,
    required this.keterangan,
    required this.onTap,
  });

  final IconData ikon;
  final String judul;
  final String keterangan;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.fromLTRB(16, 4, 12, 4),
      leading: Icon(ikon, color: AppColors.navyTerang),
      title: Text(
        judul,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
      subtitle: Text(keterangan, style: const TextStyle(fontSize: 12)),
      trailing: const Icon(Icons.chevron_right_rounded),
    );
  }
}
