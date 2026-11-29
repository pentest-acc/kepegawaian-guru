import 'package:flutter/material.dart';

import '../../config/api_config.dart';
import '../../config/app_colors.dart';
import '../../config/app_info.dart';
import '../../widgets/logo_yayasan.dart';

/// Informasi singkat tentang aplikasi.
class TentangScreen extends StatelessWidget {
  const TentangScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Widget baris(String label, String isi) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: const TextStyle(fontSize: 12.5, color: AppColors.teksAbu),
            ),
          ),
          Expanded(
            child: Text(
              isi,
              style: const TextStyle(fontSize: 13, color: AppColors.teks),
            ),
          ),
        ],
      ),
    );

    return Scaffold(
      backgroundColor: AppColors.putih,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Kembali',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text('Tentang Aplikasi'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 28, 20, 32),
        children: [
          const Center(child: LogoYayasan(ukuran: 88)),
          const SizedBox(height: 16),
          const Text(
            AppInfo.nama,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.teks,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            '${AppInfo.yayasan} (${AppInfo.unit})',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppColors.teksAbu),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.garis),
            ),
            child: Column(
              children: [
                baris('Versi', AppInfo.versi),
                baris(
                  'Fitur',
                  'Info Kegiatan, Jadwal Mengajar, Absen per mapel, '
                      'Riwayat Absen, Cuti/Izin, Profil & Pengaturan; admin: '
                      'Dashboard, Data Guru, Kelola Info, Monitoring, '
                      'Laporan PDF/Excel',
                ),
                baris('Server', ApiConfig.baseUrl),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            AppInfo.proyek,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              height: 1.5,
              color: AppColors.teksAbu,
            ),
          ),
        ],
      ),
    );
  }
}
