import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../config/app_colors.dart';
import '../../models/cuti.dart';
import '../../models/laporan.dart';
import '../../services/api_service.dart';
import '../../services/laporan_service.dart';
import '../../services/penyimpan_berkas.dart';
import '../../utils/laporan_excel.dart';
import '../../utils/laporan_pdf.dart';
import '../../utils/pesan.dart';
import '../../widgets/loading_dots.dart';
import '../../widgets/loading_overlay.dart';

/// Jenis laporan yang bisa diunduh admin.
enum JenisLaporan {
  kehadiran('Kehadiran Guru', Icons.fact_check_rounded, 'kehadiran-guru'),
  cuti('Cuti, Izin & Sakit', Icons.event_busy_rounded, 'cuti-izin-sakit');

  const JenisLaporan(this.label, this.ikon, this.kodeFile);

  final String label;
  final IconData ikon;
  final String kodeFile;
}

/// Admin: Laporan rekap kehadiran guru dan cuti/izin/sakit, per bulan atau
/// per semester, bisa disaring per unit. Pratinjau tampil di layar, lalu
/// diunduh sebagai PDF (siap cetak) atau Excel (.xlsx).
class LaporanScreen extends StatefulWidget {
  const LaporanScreen({
    super.key,
    this.laporanService,
    this.penyimpanBerkas,
    this.muatAset,
    this.sekarang,
  });

  final LaporanService? laporanService;
  final PenyimpanBerkas? penyimpanBerkas;

  /// Pemuat font & logo PDF (bisa diganti saat pengujian).
  final Future<AsetLaporan> Function()? muatAset;
  final DateTime Function()? sekarang;

  @override
  State<LaporanScreen> createState() => _LaporanScreenState();
}

class _LaporanScreenState extends State<LaporanScreen> {
  late final LaporanService _service =
      widget.laporanService ?? LaporanService();
  late final PenyimpanBerkas _penyimpan =
      widget.penyimpanBerkas ?? const PenyimpanBerkasPerangkat();

  DateTime get _hariIni => (widget.sekarang ?? DateTime.now)();

  JenisLaporan _jenis = JenisLaporan.kehadiran;
  late PeriodeLaporan _periode = PeriodeLaporan.bulan(_hariIni);
  String? _unit;

  LaporanKehadiran? _kehadiran;
  LaporanCuti? _cuti;
  bool _memuat = true;
  String? _pesanGagal;
  int _nomorPermintaan = 0;

  bool _membuat = false;
  String _teksProses = 'Membuat laporan...';

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    final nomor = ++_nomorPermintaan;
    setState(() {
      _memuat = true;
      _pesanGagal = null;
    });
    try {
      if (_jenis == JenisLaporan.kehadiran) {
        final data = await _service.kehadiran(_periode, unit: _unit);
        if (!mounted || nomor != _nomorPermintaan) return;
        setState(() => _kehadiran = data);
      } else {
        final data = await _service.cuti(_periode, unit: _unit);
        if (!mounted || nomor != _nomorPermintaan) return;
        setState(() => _cuti = data);
      }
      setState(() => _memuat = false);
    } on ApiException catch (e) {
      if (!mounted || nomor != _nomorPermintaan) return;
      setState(() {
        _memuat = false;
        _pesanGagal = e.pesan;
      });
    }
  }

  void _ubah(VoidCallback perubahan) {
    setState(perubahan);
    _muat();
  }

  /// Data laporan yang sedang tampil (sesuai jenis, periode & unit).
  LaporanDasar? get _data {
    final LaporanDasar? data = _jenis == JenisLaporan.kehadiran
        ? _kehadiran
        : _cuti;
    if (data == null ||
        data.periode.dari != _periode.dari ||
        data.periode.sampai != _periode.sampai ||
        data.unit != _unit) {
      return null;
    }
    return data;
  }

  bool get _bisaMaju => !_periode.geser(1).dari.isAfter(_hariIni);

  Future<void> _unduh({required bool pdf}) async {
    final data = _data;
    if (data == null) return;
    setState(() {
      _membuat = true;
      _teksProses = pdf ? 'Membuat PDF...' : 'Membuat Excel...';
    });
    try {
      final nama = namaFileLaporan(
        _jenis.kodeFile,
        data.periode,
        data.unit,
        pdf ? 'pdf' : 'xlsx',
      );
      final bytes = pdf
          ? await _buatPdf(data)
          : (data is LaporanKehadiran
                ? buatExcelKehadiran(data)
                : buatExcelCuti(data as LaporanCuti));
      final pesan = await _penyimpan.simpan(
        bytes,
        nama,
        pdf ? mimePdf : mimeExcel,
      );
      if (!mounted) return;
      setState(() => _membuat = false);
      tampilkanPesan(context, pesan);
    } catch (e) {
      if (!mounted) return;
      setState(() => _membuat = false);
      tampilkanPesan(
        context,
        'Laporan gagal dibuat. Silakan coba lagi.',
        gagal: true,
      );
    }
  }

  Future<Uint8List> _buatPdf(LaporanDasar data) async {
    final aset = await (widget.muatAset ?? AsetLaporan.muat)();
    return data is LaporanKehadiran
        ? buatPdfKehadiran(data, aset)
        : buatPdfCuti(data as LaporanCuti, aset);
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final siap = data != null && !_memuat;
    return LoadingOverlay(
      sedangMemuat: _membuat,
      teks: _teksProses,
      child: Scaffold(
        backgroundColor: AppColors.putih,
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Kembali',
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          title: const Text('Laporan'),
        ),
        bottomNavigationBar: SafeArea(
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: AppColors.garis)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    key: const Key('tombol-pdf'),
                    onPressed: siap ? () => _unduh(pdf: true) : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.merah,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 48),
                    ),
                    icon: const Icon(Icons.picture_as_pdf_rounded),
                    label: const Text('Unduh PDF'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    key: const Key('tombol-excel'),
                    onPressed: siap ? () => _unduh(pdf: false) : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.hijau,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 48),
                    ),
                    icon: const Icon(Icons.table_view_rounded),
                    label: const Text('Unduh Excel'),
                  ),
                ),
              ],
            ),
          ),
        ),
        body: RefreshIndicator(
          onRefresh: _muat,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              _pilihJenis(),
              const SizedBox(height: 14),
              _pilihPeriode(),
              const SizedBox(height: 10),
              _pilihUnit(),
              const SizedBox(height: 16),
              _pratinjau(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pilihJenis() => Row(
    children: [
      for (final j in JenisLaporan.values)
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              right: j == JenisLaporan.values.first ? 10 : 0,
            ),
            child: Material(
              color: _jenis == j ? AppColors.navy : Colors.white,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: _jenis == j ? null : () => _ubah(() => _jenis = j),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 14,
                    horizontal: 12,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: _jenis == j ? AppColors.navy : AppColors.garis,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        j.ikon,
                        color: _jenis == j
                            ? AppColors.mint
                            : AppColors.navyTerang,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          j.label,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: _jenis == j ? Colors.white : AppColors.teks,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
    ],
  );

  Widget _pilihPeriode() => Container(
    padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.garis),
    ),
    child: Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<JenisPeriode>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(
                value: JenisPeriode.bulan,
                label: Text('Per Bulan'),
                icon: Icon(Icons.calendar_view_month_rounded),
              ),
              ButtonSegment(
                value: JenisPeriode.semester,
                label: Text('Per Semester'),
                icon: Icon(Icons.school_rounded),
              ),
            ],
            selected: {_periode.jenis},
            onSelectionChanged: (pilihan) => _ubah(
              () => _periode = PeriodeLaporan.berjalan(pilihan.first, _hariIni),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            IconButton(
              tooltip: 'Periode sebelumnya',
              onPressed: () => _ubah(() => _periode = _periode.geser(-1)),
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            Expanded(
              child: Column(
                children: [
                  Text(
                    _periode.label,
                    key: const Key('label-periode'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.teks,
                    ),
                  ),
                  Text(
                    _periode.rentang,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.teksAbu,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Periode berikutnya',
              onPressed: _bisaMaju
                  ? () => _ubah(() => _periode = _periode.geser(1))
                  : null,
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _pilihUnit() => Row(
    children: [
      const Padding(
        padding: EdgeInsets.only(left: 4, right: 10),
        child: Text(
          'Unit:',
          style: TextStyle(fontSize: 13, color: AppColors.teksAbu),
        ),
      ),
      Expanded(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final u in <String?>[null, 'KB', 'TK', 'SD'])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(u ?? 'Semua'),
                    selected: _unit == u,
                    onSelected: (_) {
                      if (_unit != u) _ubah(() => _unit = u);
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    ],
  );

  Widget _pratinjau() {
    final data = _data;
    if (_pesanGagal != null && !_memuat) {
      return _Kotak(
        child: Column(
          children: [
            Text(_pesanGagal!, textAlign: TextAlign.center),
            const SizedBox(height: 10),
            FilledButton(onPressed: _muat, child: const Text('Coba lagi')),
          ],
        ),
      );
    }
    if (data == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(
          child: LoadingDots(
            warna: [AppColors.biru, AppColors.mint, AppColors.navy],
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_memuat) const LinearProgressIndicator(minHeight: 2),
        Padding(
          padding: const EdgeInsets.only(bottom: 8, left: 4),
          child: Text(
            'Pratinjau laporan',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.teks,
            ),
          ),
        ),
        if (data is LaporanKehadiran)
          ..._pratinjauKehadiran(data)
        else if (data is LaporanCuti)
          ..._pratinjauCuti(data),
        const SizedBox(height: 8),
        Text(
          _jenis == JenisLaporan.kehadiran
              ? 'PDF berisi rekap per guru siap cetak (kop Yayasan & tanda '
                    'tangan). Excel berisi rekap + rincian setiap mapel.'
              : 'PDF & Excel berisi ringkasan per guru (hari cuti/izin/sakit, '
                    'kuota), daftar semua pengajuan, dan izin/sakit/cuti yang '
                    'ditandai admin tanpa pengajuan.',
          style: const TextStyle(fontSize: 12, color: AppColors.teksAbu),
        ),
      ],
    );
  }

  List<Widget> _pratinjauKehadiran(LaporanKehadiran data) {
    final t = data.total;
    return [
      Row(
        children: [
          _Angka('Guru', '${data.guru.length}', AppColors.navyTerang),
          _Angka('Mapel wajib', '${t.mapelWajib}', AppColors.navyTerang),
          _Angka('Kehadiran', persenTampil(t.persenHadir), AppColors.hijau),
          _Angka('Tidak hadir', '${t.tidakHadir}', AppColors.merah),
        ],
      ),
      const SizedBox(height: 10),
      if (data.guru.isEmpty)
        const _Kotak(child: Text('Tidak ada data guru pada periode ini.'))
      else
        for (final g in data.guru) _BarisGuru(rekap: g),
    ];
  }

  List<Widget> _pratinjauCuti(LaporanCuti data) {
    final tgl = DateFormat('d MMM', 'id_ID');
    return [
      Row(
        children: [
          _Angka('Pengajuan', '${data.jumlahSemua}', AppColors.navyTerang),
          _Angka('Disetujui', '${data.jumlahDisetujui}', AppColors.hijau),
          _Angka('Menunggu', '${data.jumlahMenunggu}', const Color(0xFFB7791F)),
          _Angka('Ditolak', '${data.jumlahDitolak}', AppColors.merah),
        ],
      ),
      if (data.totalHariDitandai > 0) ...[
        const SizedBox(height: 10),
        Container(
          key: const Key('info-ditandai-admin'),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF4E0),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.info_outline_rounded,
                size: 20,
                color: Color(0xFFB7791F),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${data.totalHariDitandai} hari izin/sakit/cuti ditandai '
                  'admin di Monitoring Absensi tanpa pengajuan. Hanya '
                  'informasi (tidak memotong kuota); rinciannya ada di PDF & '
                  'Excel.',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF8A5A0B),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
      const SizedBox(height: 10),
      _Kotak(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(14, 12, 14, 4),
              child: Text(
                'Hari disetujui per guru',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
            ),
            for (final g in data.guru)
              ListTile(
                dense: true,
                title: Text(
                  g.namaTampil,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  'Cuti ${g.hariCuti} • Izin ${g.hariIzin} • Sakit '
                  '${g.hariSakit}  |  Sisa kuota ${data.tahunKuota}: '
                  '${g.kuota?.sisa ?? '-'} hari'
                  '${g.hariDitandai > 0 ? '\nDitandai admin tanpa pengajuan: ${g.hariDitandai} hari' : ''}',
                  style: const TextStyle(fontSize: 11.5),
                ),
                trailing: Text(
                  '${g.totalHari} hari',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.navyTerang,
                  ),
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 10),
      _Kotak(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(14, 12, 14, 4),
              child: Text(
                'Daftar pengajuan',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
            ),
            if (data.pengajuan.isEmpty)
              const Padding(
                padding: EdgeInsets.fromLTRB(14, 4, 14, 14),
                child: Text(
                  'Tidak ada pengajuan pada periode ini.',
                  style: TextStyle(fontSize: 12.5, color: AppColors.teksAbu),
                ),
              ),
            for (final p in data.pengajuan)
              ListTile(
                dense: true,
                title: Text(
                  '${p.cuti.guru?.namaTampil ?? '-'} • ${p.cuti.jenis.label}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  '${p.cuti.satuHari ? tgl.format(p.cuti.tanggalMulai) : '${tgl.format(p.cuti.tanggalMulai)} – ${tgl.format(p.cuti.tanggalSelesai)}'}'
                  ' • ${p.cuti.jumlahHari} hari',
                  style: const TextStyle(fontSize: 11.5),
                ),
                trailing: _StatusCuti(p.cuti.status),
              ),
          ],
        ),
      ),
    ];
  }
}

class _Kotak extends StatelessWidget {
  const _Kotak({required this.child, this.padding = const EdgeInsets.all(14)});

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.garis),
    ),
    child: child,
  );
}

class _Angka extends StatelessWidget {
  const _Angka(this.label, this.nilai, this.warna);

  final String label;
  final String nilai;
  final Color warna;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      margin: const EdgeInsets.symmetric(horizontal: 3),
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      decoration: BoxDecoration(
        color: warna.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            nilai,
            maxLines: 1,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: warna,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: AppColors.teksAbu),
          ),
        ],
      ),
    ),
  );
}

class _BarisGuru extends StatelessWidget {
  const _BarisGuru({required this.rekap});

  final RekapKehadiranGuru rekap;

  @override
  Widget build(BuildContext context) {
    final persen = rekap.persenHadir;
    final warna = persen == null
        ? AppColors.teksAbu
        : persen >= 90
        ? AppColors.hijau
        : persen >= 75
        ? const Color(0xFFB7791F)
        : AppColors.merah;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.garis),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${rekap.namaTampil}${rekap.aktif ? '' : ' (nonaktif)'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                persenTampil(persen),
                style: TextStyle(fontWeight: FontWeight.w700, color: warna),
              ),
            ],
          ),
          Text(
            '${rekap.unit ?? '-'} • ${rekap.mapelWajib} mapel wajib • '
            '${durasiSingkat(rekap.menitMengajar)} mengajar',
            style: const TextStyle(fontSize: 11.5, color: AppColors.teksAbu),
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (persen ?? 0) / 100,
              minHeight: 6,
              color: warna,
              backgroundColor: AppColors.isian,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Hadir ${rekap.hadir} • Terlambat ${rekap.terlambat} • '
            'Izin/Sakit/Cuti ${rekap.izinSakitCuti} • Tidak hadir '
            '${rekap.tidakHadir}',
            style: const TextStyle(fontSize: 11.5, color: AppColors.teks),
          ),
        ],
      ),
    );
  }
}

class _StatusCuti extends StatelessWidget {
  const _StatusCuti(this.status);

  final StatusCuti status;

  @override
  Widget build(BuildContext context) {
    final warna = switch (status) {
      StatusCuti.disetujui => AppColors.hijau,
      StatusCuti.ditolak => AppColors.merah,
      StatusCuti.menunggu => const Color(0xFFB7791F),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: warna.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: warna,
        ),
      ),
    );
  }
}
