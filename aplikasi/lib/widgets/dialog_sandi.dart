import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/app_colors.dart';

/// Dialog berisi kata sandi baru (sandi awal guru baru / hasil reset).
/// Sandi hanya ditampilkan SEKALI, jadi admin diminta mencatat atau
/// menyalinnya lalu memberikannya ke guru.
Future<void> tampilkanSandiBaru(
  BuildContext context, {
  required String judul,
  required String nama,
  required String login,
  required String sandi,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      icon: const Icon(
        Icons.key_rounded,
        color: AppColors.navyTerang,
        size: 32,
      ),
      title: Text(judul, textAlign: TextAlign.center),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Berikan data login berikut kepada $nama — kata sandi hanya '
            'ditampilkan sekali.',
            style: const TextStyle(fontSize: 13, color: AppColors.teksAbu),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.isian,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Login dengan',
                  style: TextStyle(fontSize: 11, color: AppColors.teksAbu),
                ),
                Text(
                  login,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Kata sandi',
                  style: TextStyle(fontSize: 11, color: AppColors.teksAbu),
                ),
                SelectableText(
                  sandi,
                  key: const Key('teks-sandi-baru'),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 2,
                    color: AppColors.navy,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Sarankan guru mengganti kata sandi di menu Pengaturan setelah '
            'login.',
            style: TextStyle(fontSize: 12, color: AppColors.teksAbu),
          ),
        ],
      ),
      actions: [
        TextButton.icon(
          onPressed: () async {
            await Clipboard.setData(
              ClipboardData(text: 'Login: $login\nKata sandi: $sandi'),
            );
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Data login disalin.')),
            );
          },
          icon: const Icon(Icons.copy_rounded, size: 18),
          label: const Text('Salin'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Sudah dicatat'),
        ),
      ],
    ),
  );
}
