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
import '../../widgets/loading_overlay.dart';
import '../../widgets/tombol_utama.dart';

/// Admin: tambah ([info] null) atau ubah info kegiatan.
///
/// Halaman ditutup dengan pesan dari server (String) jika info disimpan
/// atau dihapus.
class FormInfoScreen extends StatefulWidget {
  const FormInfoScreen({
    super.key,
    this.info,
    this.infoService,
    this.pemilihBerkas,
    this.sekarang,
  });

  final InfoKegiatanAdmin? info;
  final InfoService? infoService;
  final PemilihBerkas? pemilihBerkas;

  /// Sumber waktu sekarang (bisa diganti saat pengujian).
  final DateTime Function()? sekarang;

  @override
  State<FormInfoScreen> createState() => _FormInfoScreenState();
}

class _FormInfoScreenState extends State<FormInfoScreen> {
  late final InfoService _service = widget.infoService ?? InfoService();
  late final PemilihBerkas _pemilih =
      widget.pemilihBerkas ?? const PemilihBerkasPerangkat();

  InfoKegiatan? get _lama => widget.info?.info;
  bool get _modeUbah => widget.info != null;

  late final _judulController = TextEditingController(text: _lama?.judul);
  late final _isiController = TextEditingController(text: _lama?.isi);
  late String _kategori = _lama?.kategori ?? 'Pengumuman';
  late DateTime? _tanggal = _lama?.tanggalKegiatan;
  late String? _jam = _lama?.jamKegiatan;
  late bool _terbit = widget.info?.terbit ?? true;
  late bool _hapusOtomatis = widget.info?.hapusOtomatis ?? true;

  /// Lampiran lama yang masih dipakai (null jika dibuang / tidak ada).
  late LampiranInfo? _lampiranLama = _lama?.lampiran;
  BerkasTerpilih? _lampiranBaru;

  bool _menyimpan = false;
  bool _sudahCobaSimpan = false;
  String _teksProses = 'Menyimpan info...';

  DateTime get _sekarang => (widget.sekarang ?? DateTime.now)();

  @override
  void dispose() {
    _judulController.dispose();
    _isiController.dispose();
    super.dispose();
  }

  String? get _kesalahanJudul {
    final n = _judulController.text.trim().length;
    if (n < 5) return 'Judul minimal 5 karakter.';
    if (n > 150) return 'Judul maksimal 150 karakter.';
    return null;
  }

  String? get _kesalahanIsi {
    final n = _isiController.text.trim().length;
    if (n < 10) return 'Isi info minimal 10 karakter.';
    if (n > 5000) return 'Isi info maksimal 5000 karakter.';
    return null;
  }

  /// Waktu info akan dihapus otomatis (null jika tidak dihapus otomatis).
  DateTime? get _waktuHapus => _tanggal == null || !_hapusOtomatis
      ? null
      : InfoKegiatan.waktuHapusOtomatis(_tanggal!, _jam);

  /// Kegiatan sudah lewat lebih dari 2 hari: info akan langsung terhapus.
  bool get _langsungTerhapus =>
      _waktuHapus != null && !_waktuHapus!.isAfter(_sekarang);

  Future<void> _pilihTanggal() async {
    final hariIni = DateTime(_sekarang.year, _sekarang.month, _sekarang.day);
    final awal = DateTime(hariIni.year - 1, 1, 1);
    final akhir = DateTime(hariIni.year + 2, 12, 31);
    final sekarang = _tanggal ?? hariIni;
    final dipilih = await showDatePicker(
      context: context,
      initialDate: sekarang.isBefore(awal) ? awal : sekarang,
      firstDate: awal,
      lastDate: akhir,
      helpText: 'Tanggal kegiatan',
    );
    if (dipilih != null) setState(() => _tanggal = dipilih);
  }

  Future<void> _pilihJam() async {
    final bagian = (_jam ?? '08:00').split(':');
    final dipilih = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: int.parse(bagian[0]),
        minute: int.parse(bagian[1]),
      ),
      helpText: 'Jam mulai kegiatan',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (dipilih == null) return;
    String dua(int n) => n.toString().padLeft(2, '0');
    setState(() => _jam = '${dua(dipilih.hour)}:${dua(dipilih.minute)}');
  }

  Future<void> _pilihLampiran() async {
    try {
      final berkas = await _pemilih.ambil(
        ekstensi: InfoService.ekstensiLampiran,
      );
      if (berkas == null || !mounted) return;
      if (!InfoService.ekstensiLampiran.contains(berkas.ekstensi)) {
        tampilkanPesan(
          context,
          'Lampiran harus berupa PDF, gambar, Word, Excel, atau PowerPoint.',
          gagal: true,
        );
        return;
      }
      if (berkas.ukuran > InfoService.maksLampiranMb * 1024 * 1024) {
        tampilkanPesan(
          context,
          'Ukuran lampiran maksimal ${InfoService.maksLampiranMb} MB.',
          gagal: true,
        );
        return;
      }
      setState(() => _lampiranBaru = berkas);
    } catch (_) {
      if (!mounted) return;
      tampilkanPesan(context, 'File tidak bisa dibuka.', gagal: true);
    }
  }

  Future<void> _simpan() async {
    FocusScope.of(context).unfocus();
    setState(() => _sudahCobaSimpan = true);
    if (_kesalahanJudul != null || _kesalahanIsi != null) return;
    if (_tanggal == null) {
      tampilkanPesan(context, 'Pilih tanggal kegiatan.', gagal: true);
      return;
    }
    if (_langsungTerhapus) {
      tampilkanPesan(
        context,
        'Kegiatan ini sudah lewat lebih dari 2 hari. Periksa tanggalnya, '
        'atau matikan hapus otomatis.',
        gagal: true,
      );
      return;
    }

    setState(() {
      _menyimpan = true;
      _teksProses = _lampiranBaru == null
          ? 'Menyimpan info...'
          : 'Mengunggah lampiran...';
    });
    try {
      final hasil = await _service.simpan(
        idInfo: widget.info?.idInfo,
        judul: _judulController.text,
        isi: _isiController.text,
        kategori: _kategori,
        tanggal: _tanggal!,
        jam: _jam,
        terbit: _terbit,
        hapusOtomatis: _hapusOtomatis,
        lampiranBaru: _lampiranBaru,
        hapusLampiran: _lama?.lampiran != null && _lampiranLama == null,
      );
      if (!mounted) return;
      Navigator.of(context).pop(hasil.pesan);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _menyimpan = false);
      tampilkanPesan(context, e.pesan, gagal: true);
    }
  }

  Future<void> _hapus() async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus info ini?'),
        content: Text(
          '"${_lama!.judul}" beserta lampirannya akan dihapus dan tidak '
          'tampil lagi di aplikasi guru.',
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
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (yakin != true || !mounted) return;

    setState(() {
      _menyimpan = true;
      _teksProses = 'Menghapus info...';
    });
    try {
      final pesan = await _service.hapus(_lama!.idInfo);
      if (!mounted) return;
      Navigator.of(context).pop(pesan);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _menyimpan = false);
      tampilkanPesan(context, e.pesan, gagal: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LoadingOverlay(
      sedangMemuat: _menyimpan,
      teks: _teksProses,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Kembali',
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          title: Text(_modeUbah ? 'Ubah Info' : 'Tambah Info'),
          actions: [
            if (_modeUbah)
              IconButton(
                tooltip: 'Hapus info',
                onPressed: _menyimpan ? null : _hapus,
                icon: const Icon(Icons.delete_outline_rounded),
              ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
          children: [
            const _Judul('Judul'),
            TextField(
              key: const Key('isian-judul'),
              controller: _judulController,
              maxLength: 150,
              minLines: 1,
              maxLines: 2,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) {
                if (_sudahCobaSimpan) setState(() {});
              },
              decoration: InputDecoration(
                hintText: 'Contoh: Rapat Evaluasi Pembelajaran',
                errorText: _sudahCobaSimpan ? _kesalahanJudul : null,
              ),
            ),
            const SizedBox(height: 8),
            const _Judul('Kategori'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final k in InfoService.kategori)
                  GestureDetector(
                    onTap: () => setState(() => _kategori = k),
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 150),
                      opacity: _kategori == k ? 1 : 0.45,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: _kategori == k
                                ? AppColors.navyTerang
                                : Colors.transparent,
                            width: 1.5,
                          ),
                        ),
                        child: ChipKategori(k),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            const _Judul('Waktu kegiatan'),
            Row(
              children: [
                Expanded(
                  child: _KotakPilih(
                    key: const Key('pilih-tanggal'),
                    ikon: Icons.event_rounded,
                    label: 'Tanggal',
                    nilai: _tanggal == null
                        ? null
                        : DateFormat(
                            'EEE, d MMM yyyy',
                            'id_ID',
                          ).format(_tanggal!),
                    kosong: 'Pilih tanggal',
                    salah: _sudahCobaSimpan && _tanggal == null,
                    onTap: _pilihTanggal,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _KotakPilih(
                    key: const Key('pilih-jam'),
                    ikon: Icons.schedule_rounded,
                    label: 'Jam mulai',
                    nilai: _jam?.replaceAll(':', '.'),
                    kosong: 'Sepanjang hari',
                    onTap: _pilihJam,
                    onHapus: _jam == null
                        ? null
                        : () => setState(() => _jam = null),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Kosongkan jam untuk kegiatan sepanjang hari (mis. libur).',
              style: TextStyle(fontSize: 12, color: AppColors.teksAbu),
            ),
            const SizedBox(height: 20),
            const _Judul('Isi info'),
            TextField(
              key: const Key('isian-isi'),
              controller: _isiController,
              minLines: 5,
              maxLines: 12,
              maxLength: 5000,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) {
                if (_sudahCobaSimpan) setState(() {});
              },
              decoration: InputDecoration(
                hintText:
                    'Tuliskan detail kegiatan: tempat, peserta, '
                    'perlengkapan yang perlu dibawa, dll.',
                errorText: _sudahCobaSimpan ? _kesalahanIsi : null,
              ),
            ),
            const SizedBox(height: 8),
            const _Judul('Lampiran'),
            _bagianLampiran(),
            const SizedBox(height: 16),
            _KotakSakelar(
              key: const Key('sakelar-hapus-otomatis'),
              ikon: Icons.auto_delete_outlined,
              judul: 'Hapus otomatis',
              keterangan: _keteranganHapus(),
              warnaKeterangan: _langsungTerhapus
                  ? AppColors.merah
                  : AppColors.teksAbu,
              nilai: _hapusOtomatis,
              onChanged: (v) => setState(() => _hapusOtomatis = v),
            ),
            const SizedBox(height: 10),
            _KotakSakelar(
              key: const Key('sakelar-terbit'),
              ikon: Icons.campaign_outlined,
              judul: 'Terbitkan',
              keterangan: _terbit
                  ? 'Langsung tampil di aplikasi guru.'
                  : 'Disimpan sebagai draf, belum tampil di aplikasi guru.',
              nilai: _terbit,
              onChanged: (v) => setState(() => _terbit = v),
            ),
            const SizedBox(height: 28),
            TombolUtama(
              teks: _modeUbah ? 'Simpan Perubahan' : 'Simpan Info',
              ikon: Icons.save_rounded,
              onPressed: _menyimpan ? null : _simpan,
            ),
          ],
        ),
      ),
    );
  }

  String _keteranganHapus() {
    if (!_hapusOtomatis) {
      return 'Info tetap tersimpan sampai dihapus manual.';
    }
    final waktu = _waktuHapus;
    if (waktu == null) {
      return 'Info dihapus 2 hari setelah kegiatan agar tidak menumpuk.';
    }
    final teks = DateFormat(
      "EEEE, d MMMM yyyy 'pukul' HH.mm",
      'id_ID',
    ).format(waktu);
    if (_langsungTerhapus) {
      return 'Kegiatan sudah lewat lebih dari 2 hari ($teks), info akan '
          'langsung terhapus. Periksa tanggalnya atau matikan sakelar ini.';
    }
    return 'Akan terhapus otomatis $teks.';
  }

  Widget _bagianLampiran() {
    final baru = _lampiranBaru;
    final lama = _lampiranLama;
    const keterangan = Text(
      'Opsional. PDF, Word, Excel, PowerPoint, atau gambar (maks. 10 MB).',
      style: TextStyle(fontSize: 12, color: AppColors.teksAbu),
    );

    if (baru == null && lama == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OutlinedButton.icon(
            onPressed: _pilihLampiran,
            icon: const Icon(Icons.attach_file_rounded),
            label: const Text('Pilih file lampiran'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 46),
            ),
          ),
          const SizedBox(height: 6),
          keterangan,
        ],
      );
    }

    final nama = baru?.namaFile ?? lama!.nama;
    final ukuran = baru == null
        ? 'Lampiran saat ini'
        : '${(baru.ukuran / 1024).ceil()} KB  •  file baru';
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.garis),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.biru.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(_ikonBerkas(nama), color: const Color(0xFF2B7BC4)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: InkWell(
              onTap: baru == null && lama != null
                  ? () => bukaLampiran(context, lama)
                  : null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nama,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    ukuran,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.teksAbu,
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: 'Ganti lampiran',
            onPressed: _pilihLampiran,
            icon: const Icon(Icons.swap_horiz_rounded),
          ),
          IconButton(
            tooltip: 'Hapus lampiran',
            onPressed: () => setState(() {
              if (baru != null) {
                _lampiranBaru = null;
              } else {
                _lampiranLama = null;
              }
            }),
            icon: const Icon(Icons.close_rounded),
          ),
        ],
      ),
    );
  }

  static IconData _ikonBerkas(String nama) {
    final ext = nama.split('.').last.toLowerCase();
    return switch (ext) {
      'pdf' => Icons.picture_as_pdf_rounded,
      'jpg' || 'jpeg' || 'png' || 'webp' => Icons.image_rounded,
      'xls' || 'xlsx' => Icons.table_chart_rounded,
      'ppt' || 'pptx' => Icons.slideshow_rounded,
      _ => Icons.description_rounded,
    };
  }
}

class _Judul extends StatelessWidget {
  const _Judul(this.teks);

  final String teks;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        teks,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: AppColors.teks,
        ),
      ),
    );
  }
}

/// Kotak yang bisa ditekan untuk memilih tanggal / jam.
class _KotakPilih extends StatelessWidget {
  const _KotakPilih({
    super.key,
    required this.ikon,
    required this.label,
    required this.nilai,
    required this.kosong,
    required this.onTap,
    this.onHapus,
    this.salah = false,
  });

  final IconData ikon;
  final String label;
  final String? nilai;
  final String kosong;
  final VoidCallback onTap;
  final VoidCallback? onHapus;
  final bool salah;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
        decoration: BoxDecoration(
          color: AppColors.isian,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: salah ? AppColors.merah : Colors.transparent,
          ),
        ),
        child: Row(
          children: [
            Icon(ikon, size: 20, color: AppColors.navyTerang),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.teksAbu,
                    ),
                  ),
                  Text(
                    nilai ?? kosong,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: nilai == null ? AppColors.teksAbu : AppColors.teks,
                    ),
                  ),
                ],
              ),
            ),
            if (onHapus != null)
              IconButton(
                tooltip: 'Kosongkan jam',
                visualDensity: VisualDensity.compact,
                onPressed: onHapus,
                icon: const Icon(Icons.close_rounded, size: 18),
              )
            else
              const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }
}

class _KotakSakelar extends StatelessWidget {
  const _KotakSakelar({
    super.key,
    required this.ikon,
    required this.judul,
    required this.keterangan,
    required this.nilai,
    required this.onChanged,
    this.warnaKeterangan = AppColors.teksAbu,
  });

  final IconData ikon;
  final String judul;
  final String keterangan;
  final Color warnaKeterangan;
  final bool nilai;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.garis),
      ),
      child: SwitchListTile(
        value: nilai,
        onChanged: onChanged,
        secondary: Icon(ikon, color: AppColors.navyTerang),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text(
          judul,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          keterangan,
          style: TextStyle(fontSize: 12, color: warnaKeterangan),
        ),
      ),
    );
  }
}
