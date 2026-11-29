import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../config/app_colors.dart';
import '../../models/info_kegiatan.dart';
import '../../services/api_service.dart';
import '../../services/info_service.dart';
import '../../services/pemilih_berkas.dart';
import '../../utils/buka_lampiran.dart';
import '../../utils/pesan.dart';
import '../../widgets/chip_kategori.dart';
import '../../widgets/loading_dots.dart';
import 'form_info_screen.dart';

/// Admin: daftar semua info kegiatan (terbit & draf), tambah, ubah, hapus.
///
/// Info dihapus otomatis 2 hari setelah kegiatannya agar tidak menumpuk
/// (kecuali admin mematikan "Hapus otomatis" pada info tersebut).
class KelolaInfoScreen extends StatefulWidget {
  const KelolaInfoScreen({
    super.key,
    this.infoService,
    this.pemilihBerkas,
    this.sekarang,
  });

  final InfoService? infoService;
  final PemilihBerkas? pemilihBerkas;

  /// Sumber waktu sekarang (bisa diganti saat pengujian).
  final DateTime Function()? sekarang;

  @override
  State<KelolaInfoScreen> createState() => _KelolaInfoScreenState();
}

class _KelolaInfoScreenState extends State<KelolaInfoScreen> {
  late final InfoService _service = widget.infoService ?? InfoService();
  final _cariController = TextEditingController();
  Timer? _jedaCari;

  /// null = semua, true = terbit, false = draf.
  bool? _terbit;
  DaftarInfoAdmin? _data;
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
      final data = await _service.daftarAdmin(
        terbit: _terbit,
        cari: _cariController.text,
      );
      if (!mounted || nomor != _nomorPermintaan) return;
      setState(() {
        _data = data;
        _sedangMemuat = false;
      });
      if (data.baruDihapus > 0) {
        tampilkanPesan(
          context,
          '${data.baruDihapus} info lama dihapus otomatis '
          '(sudah lewat ${data.hapusSetelahHari} hari).',
        );
      }
    } on ApiException catch (e) {
      if (!mounted || nomor != _nomorPermintaan) return;
      setState(() {
        _sedangMemuat = false;
        _pesanGagal = e.pesan;
      });
    }
  }

  void _pilihFilter(bool? terbit) {
    if (terbit == _terbit) return;
    setState(() => _terbit = terbit);
    _muat();
  }

  Future<void> _bukaForm([InfoKegiatanAdmin? info]) async {
    final pesan = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => FormInfoScreen(
          info: info,
          infoService: _service,
          pemilihBerkas: widget.pemilihBerkas,
          sekarang: widget.sekarang,
        ),
      ),
    );
    if (pesan == null || !mounted) return;
    tampilkanPesan(context, pesan);
    _muat();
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
        title: const Text('Kelola Info Kegiatan'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _bukaForm(),
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah Info'),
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
                hintText: 'Cari judul atau isi info...',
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
                  (true, 'Terbit', data?.jumlahTerbit),
                  (false, 'Draf', data?.jumlahDraf),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(jumlah == null ? label : '$label ($jumlah)'),
                      selected: _terbit == nilai,
                      onSelected: (_) => _pilihFilter(nilai),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.auto_delete_outlined,
                  size: 18,
                  color: AppColors.teksAbu,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Info dihapus otomatis ${data?.hapusSetelahHari ?? 2} '
                    'hari setelah kegiatan, agar tidak menumpuk.',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.teksAbu,
                    ),
                  ),
                ),
              ],
            ),
          ),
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
    if (_pesanGagal != null && data.info.isEmpty) return _gagal();
    if (data.info.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            _cariController.text.trim().isNotEmpty
                ? 'Info tidak ditemukan.'
                : _terbit == false
                ? 'Tidak ada info yang masih draf.'
                : 'Belum ada info kegiatan.\nTekan "Tambah Info" untuk '
                      'membuat pengumuman.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.teksAbu),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _muat,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        itemCount: data.info.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          final info = data.info[i];
          return _KartuInfoAdmin(
            info: info,
            sekarang: (widget.sekarang ?? DateTime.now)(),
            onTap: () => _bukaForm(info),
          );
        },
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

class _KartuInfoAdmin extends StatelessWidget {
  const _KartuInfoAdmin({
    required this.info,
    required this.sekarang,
    required this.onTap,
  });

  final InfoKegiatanAdmin info;
  final DateTime sekarang;
  final VoidCallback onTap;

  static String _waktu(DateTime t) =>
      DateFormat('EEE, d MMM yyyy', 'id_ID').format(t);

  @override
  Widget build(BuildContext context) {
    final i = info.info;
    // Kegiatan tanpa jam dianggap selesai pukul 23.59
    final sudahLewat = !sekarang.isBefore(
      InfoKegiatan.waktuHapusOtomatis(
        i.tanggalKegiatan,
        i.jamKegiatan,
        hari: 0,
      ),
    );
    final hapus = info.waktuHapus;

    return Card(
      elevation: 0,
      color: Colors.white,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: info.terbit ? AppColors.garis : const Color(0xFFF2C94C),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ChipKategori(i.kategori),
                  const SizedBox(width: 6),
                  if (!info.terbit)
                    const _Lencana(teks: 'Draf', warna: Color(0xFFB7791F))
                  else if (sudahLewat)
                    const _Lencana(
                      teks: 'Sudah lewat',
                      warna: AppColors.teksAbu,
                    ),
                  const Spacer(),
                  if (info.jumlahPenting > 0) ...[
                    const Icon(
                      Icons.star_rounded,
                      size: 16,
                      color: Color(0xFFFFC83D),
                    ),
                    const SizedBox(width: 2),
                    Text(
                      '${info.jumlahPenting}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.teksAbu,
                      ),
                    ),
                  ],
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.teksAbu,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                i.judul,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.teks,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 6),
              _Baris(
                ikon: Icons.event_rounded,
                teks: i.jamTampil == null
                    ? '${_waktu(i.tanggalKegiatan)}  •  Sepanjang hari'
                    : '${_waktu(i.tanggalKegiatan)}  •  ${i.jamTampil} WIB',
              ),
              if (i.lampiran != null)
                InkWell(
                  onTap: () => bukaLampiran(context, i.lampiran!),
                  child: _Baris(
                    ikon: Icons.attach_file_rounded,
                    teks: i.lampiran!.nama,
                    warna: const Color(0xFF2B7BC4),
                  ),
                ),
              _Baris(
                ikon: hapus == null
                    ? Icons.push_pin_outlined
                    : Icons.auto_delete_outlined,
                teks: hapus == null
                    ? 'Tidak dihapus otomatis'
                    : 'Terhapus otomatis ${_waktu(hapus)}, '
                          '${DateFormat('HH.mm').format(hapus)}',
                warna: hapus == null ? AppColors.navyTerang : AppColors.teksAbu,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Baris extends StatelessWidget {
  const _Baris({
    required this.ikon,
    required this.teks,
    this.warna = AppColors.teksAbu,
  });

  final IconData ikon;
  final String teks;
  final Color warna;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(ikon, size: 15, color: warna),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              teks,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: warna),
            ),
          ),
        ],
      ),
    );
  }
}

class _Lencana extends StatelessWidget {
  const _Lencana({required this.teks, required this.warna});

  final String teks;
  final Color warna;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: warna.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        teks,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: warna,
        ),
      ),
    );
  }
}
