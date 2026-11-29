import 'dart:async';

import 'package:flutter/material.dart';

import '../../config/app_colors.dart';
import '../../models/data_guru.dart';
import '../../services/absen_service.dart';
import '../../services/api_service.dart';
import '../../services/guru_service.dart';
import '../../services/jadwal_service.dart';
import '../../services/profil_service.dart';
import '../../utils/pesan.dart';
import '../../widgets/avatar_pengguna.dart';
import '../../widgets/loading_dots.dart';
import 'detail_guru_screen.dart';
import 'form_guru_screen.dart';

/// Admin: daftar semua guru (aktif & nonaktif), cari, filter unit,
/// tambah guru baru, dan buka detail guru.
class DataGuruScreen extends StatefulWidget {
  const DataGuruScreen({
    super.key,
    this.guruService,
    this.profilService,
    this.absenService,
    this.jadwalService,
  });

  final GuruService? guruService;
  final ProfilService? profilService;
  final AbsenService? absenService;
  final JadwalService? jadwalService;

  @override
  State<DataGuruScreen> createState() => _DataGuruScreenState();
}

class _DataGuruScreenState extends State<DataGuruScreen> {
  late final GuruService _service = widget.guruService ?? GuruService();
  final _cariController = TextEditingController();
  Timer? _jedaCari;

  /// null = semua status.
  bool? _aktif;

  /// null = semua unit.
  String? _unit;
  DaftarGuruAdmin? _data;
  bool _sedangMemuat = true;
  String? _pesanGagal;
  int _nomorPermintaan = 0;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    _jedaCari?.cancel();
    _cariController.dispose();
    super.dispose();
  }

  Future<void> _muat() async {
    final nomor = ++_nomorPermintaan;
    setState(() {
      _sedangMemuat = true;
      _pesanGagal = null;
    });
    try {
      final data = await _service.daftar(
        aktif: _aktif,
        unit: _unit,
        cari: _cariController.text,
      );
      if (!mounted || nomor != _nomorPermintaan) return;
      setState(() {
        _data = data;
        _sedangMemuat = false;
      });
    } on ApiException catch (e) {
      if (!mounted || nomor != _nomorPermintaan) return;
      setState(() {
        _sedangMemuat = false;
        _pesanGagal = e.pesan;
      });
    }
  }

  Future<void> _tambah() async {
    final pesan = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => FormGuruScreen(guruService: _service)),
    );
    if (pesan == null || !mounted) return;
    tampilkanPesan(context, pesan);
    _muat();
  }

  Future<void> _buka(GuruAdmin guru) async {
    final berubah = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => DetailGuruScreen(
          guru: guru,
          guruService: _service,
          profilService: widget.profilService,
          absenService: widget.absenService,
          jadwalService: widget.jadwalService,
        ),
      ),
    );
    if (berubah == true) _muat();
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    return Scaffold(
      backgroundColor: AppColors.putih,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Kembali',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text('Data Guru'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _tambah,
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Tambah Guru'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: TextField(
              controller: _cariController,
              onChanged: (_) {
                _jedaCari?.cancel();
                _jedaCari = Timer(const Duration(milliseconds: 400), _muat);
              },
              decoration: const InputDecoration(
                hintText: 'Cari nama, NIY, atau email...',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                for (final (nilai, label, jumlah) in <(bool?, String, int?)>[
                  (null, 'Semua', data?.jumlahSemua),
                  (true, 'Aktif', data?.jumlahAktif),
                  (false, 'Nonaktif', data?.jumlahNonaktif),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(jumlah == null ? label : '$label ($jumlah)'),
                      selected: _aktif == nilai,
                      onSelected: (_) {
                        if (_aktif == nilai) return;
                        setState(() => _aktif = nilai);
                        _muat();
                      },
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  const Padding(
                    padding: EdgeInsets.only(right: 10),
                    child: Text(
                      'Unit:',
                      style: TextStyle(fontSize: 13, color: AppColors.teksAbu),
                    ),
                  ),
                  for (final u in GuruService.unit)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(u),
                        selected: _unit == u,
                        onSelected: (_) {
                          setState(() => _unit = _unit == u ? null : u);
                          _muat();
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          if (_sedangMemuat && data != null)
            const LinearProgressIndicator(minHeight: 2)
          else
            const SizedBox(height: 2),
          Expanded(child: _isi()),
        ],
      ),
    );
  }

  Widget _isi() {
    final data = _data;
    if (data == null) {
      if (_pesanGagal != null) return _gagal();
      return const Center(
        child: LoadingDots(
          warna: [AppColors.biru, AppColors.mint, AppColors.navy],
        ),
      );
    }
    if (_pesanGagal != null && data.guru.isEmpty) return _gagal();
    if (data.guru.isEmpty) {
      return const Center(
        child: Text(
          'Guru tidak ditemukan.',
          style: TextStyle(color: AppColors.teksAbu),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _muat,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        itemCount: data.guru.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, i) => _KartuGuru(
          guru: data.guru[i],
          profilService: widget.profilService,
          onTap: () => _buka(data.guru[i]),
        ),
      ),
    );
  }

  Widget _gagal() => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(_pesanGagal!, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton(onPressed: _muat, child: const Text('Coba lagi')),
        ],
      ),
    ),
  );
}

class _KartuGuru extends StatelessWidget {
  const _KartuGuru({
    required this.guru,
    required this.onTap,
    this.profilService,
  });

  final GuruAdmin guru;
  final VoidCallback onTap;
  final ProfilService? profilService;

  @override
  Widget build(BuildContext context) {
    final p = guru.pengguna;
    return Card(
      elevation: 0,
      color: guru.aktif ? Colors.white : const Color(0xFFF6F6F7),
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.garis),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
          child: Row(
            children: [
              Opacity(
                opacity: guru.aktif ? 1 : 0.5,
                child: AvatarPenggunaFoto(
                  pengguna: p,
                  profilService: profilService,
                  lebar: 48,
                  tinggi: 48,
                  bulat: true,
                  bingkai: false,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            guru.namaTampil,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: guru.aktif
                                  ? AppColors.teks
                                  : AppColors.teksAbu,
                            ),
                          ),
                        ),
                        if (!guru.aktif) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.merah.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'Nonaktif',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.merah,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${p.unit ?? '-'}  •  ${p.jabatan}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.navyTerang,
                      ),
                    ),
                    Text(
                      'NIY ${p.nomorInduk}  •  ${guru.jumlahJadwal} jam/minggu',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.teksAbu,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.teksAbu),
            ],
          ),
        ),
      ),
    );
  }
}
