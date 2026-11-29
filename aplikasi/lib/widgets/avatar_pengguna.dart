import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../config/app_colors.dart';
import '../models/pengguna.dart';
import '../services/api_service.dart';
import '../services/profil_service.dart';

/// Foto profil pengguna. Jika belum punya foto, yang tampil adalah inisial
/// nama di atas latar gradasi.
class AvatarPengguna extends StatelessWidget {
  const AvatarPengguna({
    super.key,
    required this.pengguna,
    this.lebar = 76,
    this.tinggi = 88,
    this.foto,
    this.bulat = false,
    this.bingkai = true,
  });

  final Pengguna pengguna;
  final double lebar;
  final double tinggi;

  /// Isi foto profil (null = tampilkan inisial).
  final Uint8List? foto;

  /// true = lingkaran, false = kotak bersudut tumpul.
  final bool bulat;

  /// Bingkai putih + bayangan.
  final bool bingkai;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14);
    return Container(
      width: lebar,
      height: tinggi,
      decoration: BoxDecoration(
        shape: bulat ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: bulat ? null : radius,
        border: bingkai ? Border.all(color: Colors.white, width: 3) : null,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.biru, AppColors.navyTerang],
        ),
        boxShadow: bingkai
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: foto != null
          ? Image.memory(
              foto!,
              width: lebar,
              height: tinggi,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              semanticLabel: 'Foto profil ${pengguna.namaLengkap}',
            )
          : Text(
              pengguna.inisial,
              style: TextStyle(
                color: Colors.white,
                fontSize: lebar * 0.36,
                fontWeight: FontWeight.w700,
              ),
            ),
    );
  }
}

/// [AvatarPengguna] yang mengunduh sendiri foto profil dari server (jika
/// pengguna punya foto). Foto disimpan sementara di memori.
class AvatarPenggunaFoto extends StatefulWidget {
  const AvatarPenggunaFoto({
    super.key,
    required this.pengguna,
    this.profilService,
    this.lebar = 76,
    this.tinggi = 88,
    this.bulat = false,
    this.bingkai = true,
  });

  final Pengguna pengguna;
  final ProfilService? profilService;
  final double lebar;
  final double tinggi;
  final bool bulat;
  final bool bingkai;

  @override
  State<AvatarPenggunaFoto> createState() => _AvatarPenggunaFotoState();
}

class _AvatarPenggunaFotoState extends State<AvatarPenggunaFoto> {
  late Uint8List? _foto = ProfilService.fotoTersimpan(widget.pengguna);

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void didUpdateWidget(AvatarPenggunaFoto lama) {
    super.didUpdateWidget(lama);
    if (lama.pengguna.foto != widget.pengguna.foto ||
        lama.pengguna.idPengguna != widget.pengguna.idPengguna) {
      _foto = ProfilService.fotoTersimpan(widget.pengguna);
      _muat();
    }
  }

  Future<void> _muat() async {
    final pengguna = widget.pengguna;
    if (pengguna.foto == null || _foto != null) return;
    try {
      final bytes = await (widget.profilService ?? ProfilService()).ambilFoto(
        pengguna,
      );
      if (!mounted || widget.pengguna.foto != pengguna.foto) return;
      setState(() => _foto = bytes);
    } on ApiException {
      // Foto gagal dimuat: tetap tampilkan inisial nama
    }
  }

  @override
  Widget build(BuildContext context) {
    return AvatarPengguna(
      pengguna: widget.pengguna,
      foto: widget.pengguna.foto == null ? null : _foto,
      lebar: widget.lebar,
      tinggi: widget.tinggi,
      bulat: widget.bulat,
      bingkai: widget.bingkai,
    );
  }
}
