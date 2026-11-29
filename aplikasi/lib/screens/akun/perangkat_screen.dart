import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../config/app_colors.dart';
import '../../models/perangkat_login.dart';
import '../../services/api_service.dart';
import '../../services/profil_service.dart';
import '../../utils/pesan.dart';
import '../../widgets/loading_dots.dart';

/// Daftar HP / browser yang sedang login dengan akun ini. Perangkat lain
/// bisa dikeluarkan (mis. HP hilang atau pernah login di komputer sekolah).
class PerangkatScreen extends StatefulWidget {
  const PerangkatScreen({super.key, this.profilService});

  final ProfilService? profilService;

  @override
  State<PerangkatScreen> createState() => _PerangkatScreenState();
}

class _PerangkatScreenState extends State<PerangkatScreen> {
  late final ProfilService _service = widget.profilService ?? ProfilService();
  List<PerangkatLogin>? _daftar;
  String? _pesanGagal;
  bool _memproses = false;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    try {
      final daftar = await _service.perangkat();
      if (!mounted) return;
      setState(() {
        _daftar = daftar;
        _pesanGagal = null;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _pesanGagal = e.pesan);
    }
  }

  Future<bool> _yakin(String judul, String isi) async =>
      await showDialog<bool>(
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
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.merah,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Keluarkan'),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _jalankan(Future<String> Function() aksi) async {
    setState(() => _memproses = true);
    try {
      final pesan = await aksi();
      if (!mounted) return;
      tampilkanPesan(context, pesan);
      await _muat();
    } on ApiException catch (e) {
      if (!mounted) return;
      tampilkanPesan(context, e.pesan, gagal: true);
    } finally {
      if (mounted) setState(() => _memproses = false);
    }
  }

  Future<void> _keluarkan(PerangkatLogin p) async {
    if (!await _yakin(
      'Keluarkan perangkat?',
      'Akun akan keluar dari perangkat ${p.perangkat} yang login '
          '${_waktu(p.dibuatPada)}.',
    )) {
      return;
    }
    await _jalankan(() => _service.keluarPerangkat(p.idToken));
  }

  Future<void> _keluarkanSemua() async {
    if (!await _yakin(
      'Keluarkan semua perangkat lain?',
      'Semua perangkat selain yang sedang kamu pakai harus login ulang.',
    )) {
      return;
    }
    await _jalankan(_service.keluarSemuaPerangkatLain);
  }

  static String _waktu(DateTime t) =>
      DateFormat('d MMM yyyy, HH.mm', 'id_ID').format(t);

  static IconData _ikon(String perangkat) {
    final p = perangkat.toLowerCase();
    if (p.contains('android')) return Icons.phone_android_rounded;
    if (p.contains('ios')) return Icons.phone_iphone_rounded;
    if (p.contains('web')) return Icons.language_rounded;
    return Icons.devices_other_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final daftar = _daftar;
    return Scaffold(
      backgroundColor: AppColors.putih,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Kembali',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text('Perangkat yang Login'),
      ),
      body: daftar == null
          ? Center(
              child: _pesanGagal == null
                  ? const LoadingDots(
                      warna: [AppColors.biru, AppColors.mint, AppColors.navy],
                    )
                  : Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_pesanGagal!, textAlign: TextAlign.center),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: _muat,
                            child: const Text('Coba lagi'),
                          ),
                        ],
                      ),
                    ),
            )
          : RefreshIndicator(
              onRefresh: _muat,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: [
                  const Text(
                    'Jika ada perangkat yang tidak kamu kenali, keluarkan '
                    'lalu ubah kata sandi.',
                    style: TextStyle(fontSize: 12.5, color: AppColors.teksAbu),
                  ),
                  const SizedBox(height: 12),
                  for (final p in daftar)
                    Card(
                      elevation: 0,
                      color: Colors.white,
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: p.ini ? AppColors.mint : AppColors.garis,
                          width: p.ini ? 1.5 : 1,
                        ),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
                        leading: Icon(
                          _ikon(p.perangkat),
                          color: AppColors.navyTerang,
                          size: 28,
                        ),
                        title: Row(
                          children: [
                            Flexible(
                              child: Text(
                                p.perangkat,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (p.ini) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.mint.withValues(alpha: 0.4),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Text(
                                  'Perangkat ini',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.hijau,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        subtitle: Text(
                          'Login ${_waktu(p.dibuatPada)}\n'
                          'Berlaku sampai '
                          '${DateFormat('d MMM yyyy', 'id_ID').format(p.kedaluwarsaPada)}',
                          style: const TextStyle(fontSize: 12, height: 1.4),
                        ),
                        isThreeLine: true,
                        trailing: p.ini
                            ? null
                            : TextButton(
                                onPressed: _memproses
                                    ? null
                                    : () => _keluarkan(p),
                                style: TextButton.styleFrom(
                                  foregroundColor: AppColors.merah,
                                ),
                                child: const Text('Keluarkan'),
                              ),
                      ),
                    ),
                  if (daftar.where((p) => !p.ini).isNotEmpty) ...[
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _memproses ? null : _keluarkanSemua,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.merah,
                        side: const BorderSide(color: AppColors.merah),
                        minimumSize: const Size(0, 48),
                      ),
                      icon: const Icon(Icons.logout_rounded),
                      label: const Text('Keluarkan semua perangkat lain'),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}
