import 'package:flutter/material.dart';

import '../../config/app_colors.dart';
import '../../config/daftar_gelar.dart';
import '../../models/data_guru.dart';
import '../../services/api_service.dart';
import '../../services/guru_service.dart';
import '../../utils/pesan.dart';
import '../../utils/validator.dart';
import '../../widgets/dialog_sandi.dart';
import '../../widgets/input_field.dart';
import '../../widgets/loading_overlay.dart';
import '../../widgets/tombol_utama.dart';

/// Admin: tambah guru baru ([guru] null) atau ubah data kepegawaian guru.
///
/// - Tambah: halaman ditutup dengan pesan (String) setelah admin melihat
///   kata sandi awal.
/// - Ubah: halaman ditutup dengan [HasilGuru] berisi data terbaru.
class FormGuruScreen extends StatefulWidget {
  const FormGuruScreen({super.key, this.guru, this.guruService});

  final GuruAdmin? guru;
  final GuruService? guruService;

  @override
  State<FormGuruScreen> createState() => _FormGuruScreenState();
}

class _FormGuruScreenState extends State<FormGuruScreen> {
  late final GuruService _service = widget.guruService ?? GuruService();
  final _formKey = GlobalKey<FormState>();

  bool get _modeUbah => widget.guru != null;

  late final _p = widget.guru?.pengguna;
  late final _niyController = TextEditingController(text: _p?.nomorInduk);
  late final _namaController = TextEditingController(text: _p?.namaLengkap);
  late final _emailController = TextEditingController(text: _p?.email);
  late final _noHpController = TextEditingController(text: _p?.noHp);
  late final _jabatanController = TextEditingController(
    text: _p?.jabatan ?? 'Guru Kelas',
  );
  final _sandiController = TextEditingController();

  late String _gelar = _p?.gelar ?? DaftarGelar.tanpaGelar;
  late String? _jenisKelamin = _p?.jenisKelamin;
  late String? _unit = _p?.unit;

  bool _menyimpan = false;
  bool _sudahCobaSimpan = false;
  Map<String, String> _kesalahanServer = const {};

  static const _contohJabatan = [
    'Guru Kelas',
    'Wali Kelas',
    'Guru Mapel',
    'Guru Pendamping',
    'Kepala Sekolah',
  ];

  Map<String, String> get _pilihanGelar => {
    ...DaftarGelar.pilihan,
    if (!DaftarGelar.pilihan.containsKey(_gelar)) _gelar: _gelar,
  };

  @override
  void dispose() {
    _niyController.dispose();
    _namaController.dispose();
    _emailController.dispose();
    _noHpController.dispose();
    _jabatanController.dispose();
    _sandiController.dispose();
    super.dispose();
  }

  FormFieldValidator<String> _cek(
    String kunci,
    FormFieldValidator<String>? lokal,
  ) =>
      (nilai) => lokal?.call(nilai) ?? _kesalahanServer[kunci];

  static String? _cekJabatan(String? nilai) {
    final n = nilai?.trim().length ?? 0;
    if (n < 2 || n > 50) return 'Jabatan 2 sampai 50 karakter.';
    return null;
  }

  static String? _cekSandi(String? nilai) {
    if (nilai == null || nilai.isEmpty) return null; // dibuat otomatis
    if (nilai.length < 6) return 'Kata sandi minimal 6 karakter.';
    return null;
  }

  Future<void> _simpan() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _kesalahanServer = const {};
      _sudahCobaSimpan = true;
    });
    final formOk = _formKey.currentState!.validate();
    if (!formOk || _jenisKelamin == null || _unit == null) return;

    setState(() => _menyimpan = true);
    try {
      final hasil = await _service.simpan(
        idPengguna: widget.guru?.idPengguna,
        nomorInduk: _niyController.text,
        namaLengkap: _namaController.text,
        gelar: _gelar,
        email: _emailController.text,
        noHp: _noHpController.text,
        jenisKelamin: _jenisKelamin!,
        unit: _unit!,
        jabatan: _jabatanController.text,
        kataSandi: _sandiController.text,
      );
      if (!mounted) return;
      if (_modeUbah) {
        Navigator.of(context).pop(hasil);
        return;
      }
      setState(() => _menyimpan = false);
      final sandi = hasil.sandiAwal;
      if (sandi != null) {
        await tampilkanSandiBaru(
          context,
          judul: 'Akun guru dibuat',
          nama: hasil.guru.namaTampil,
          login:
              '${hasil.guru.pengguna.email} atau NIY '
              '${hasil.guru.pengguna.nomorInduk}',
          sandi: sandi,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(hasil.pesan);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _menyimpan = false;
        _kesalahanServer = e.kesalahan;
      });
      _formKey.currentState!.validate();
      tampilkanPesan(context, e.pesan, gagal: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LoadingOverlay(
      sedangMemuat: _menyimpan,
      teks: 'Menyimpan data guru...',
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Kembali',
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          title: Text(_modeUbah ? 'Ubah Data Guru' : 'Tambah Guru'),
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
            children: [
              if (!_modeUbah)
                const _Catatan(
                  'Guru juga bisa mendaftar sendiri lewat halaman Daftar. '
                  'Tempat/tanggal lahir, alamat, dan foto diisi guru di '
                  'menu Profil.',
                ),
              const _Judul('Data Kepegawaian'),
              InputField(
                label: 'Nomor Induk Yayasan (NIY)',
                controller: _niyController,
                ikon: Icons.badge_outlined,
                keyboardType: TextInputType.number,
                validator: _cek('nomor_induk', Validator.nomorInduk),
              ),
              const SizedBox(height: 16),
              InputField(
                label: 'Nama Lengkap (tanpa gelar)',
                controller: _namaController,
                ikon: Icons.person_outline_rounded,
                textCapitalization: TextCapitalization.words,
                validator: _cek('nama_lengkap', Validator.namaLengkap),
              ),
              const SizedBox(height: 16),
              const LabelIsian('Gelar'),
              DropdownButtonFormField<String>(
                key: const Key('pilihan-gelar'),
                initialValue: _gelar,
                isExpanded: true,
                borderRadius: BorderRadius.circular(14),
                dropdownColor: Colors.white,
                icon: const Icon(Icons.keyboard_arrow_down_rounded),
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 14,
                  color: AppColors.teks,
                ),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.workspace_premium_outlined),
                ),
                items: _pilihanGelar.entries
                    .map(
                      (e) =>
                          DropdownMenuItem(value: e.key, child: Text(e.value)),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _gelar = v ?? ''),
                validator: (_) => _kesalahanServer['gelar'],
              ),
              const SizedBox(height: 16),
              const LabelIsian('Jenis Kelamin'),
              _PilihanChip(
                pilihan: const {'L': 'Laki-laki', 'P': 'Perempuan'},
                nilai: _jenisKelamin,
                onPilih: (v) => setState(() => _jenisKelamin = v),
                pesanSalah: _sudahCobaSimpan && _jenisKelamin == null
                    ? 'Pilih jenis kelamin.'
                    : _kesalahanServer['jenis_kelamin'],
              ),
              const SizedBox(height: 16),
              const LabelIsian('Unit Mengajar'),
              _PilihanChip(
                pilihan: const {'KB': 'KB', 'TK': 'TK', 'SD': 'SD'},
                nilai: _unit,
                onPilih: (v) => setState(() => _unit = v),
                pesanSalah: _sudahCobaSimpan && _unit == null
                    ? 'Pilih unit tempat mengajar.'
                    : _kesalahanServer['unit'],
              ),
              const SizedBox(height: 16),
              InputField(
                label: 'Jabatan',
                controller: _jabatanController,
                ikon: Icons.work_outline_rounded,
                textCapitalization: TextCapitalization.words,
                validator: _cek('jabatan', _cekJabatan),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final j in _contohJabatan)
                    ActionChip(
                      label: Text(j, style: const TextStyle(fontSize: 12)),
                      visualDensity: VisualDensity.compact,
                      onPressed: () =>
                          setState(() => _jabatanController.text = j),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              const _Judul('Kontak'),
              InputField(
                label: 'Email',
                controller: _emailController,
                ikon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
                validator: _cek('email', Validator.email),
              ),
              const SizedBox(height: 16),
              InputField(
                label: 'Nomor HP / WhatsApp',
                hint: 'contoh: 081234567890',
                controller: _noHpController,
                ikon: Icons.phone_android_rounded,
                keyboardType: TextInputType.phone,
                validator: _cek('no_hp', Validator.noHp),
              ),
              if (!_modeUbah) ...[
                const SizedBox(height: 20),
                const _Judul('Kata Sandi Awal'),
                InputField(
                  label: 'Kata sandi (opsional)',
                  hint: 'Kosongkan agar dibuat otomatis',
                  controller: _sandiController,
                  ikon: Icons.lock_outline_rounded,
                  kataSandi: true,
                  textInputAction: TextInputAction.done,
                  validator: _cek('kata_sandi', _cekSandi),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Jika dikosongkan, sistem membuat kata sandi acak yang '
                  'ditampilkan setelah disimpan.',
                  style: TextStyle(fontSize: 12, color: AppColors.teksAbu),
                ),
              ],
              const SizedBox(height: 28),
              TombolUtama(
                teks: _modeUbah ? 'Simpan Perubahan' : 'Tambah Guru',
                ikon: _modeUbah
                    ? Icons.save_rounded
                    : Icons.person_add_alt_1_rounded,
                onPressed: _menyimpan ? null : _simpan,
              ),
            ],
          ),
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
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        teks,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: AppColors.teks,
        ),
      ),
    );
  }
}

class _Catatan extends StatelessWidget {
  const _Catatan(this.teks);

  final String teks;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.biru.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: AppColors.navyTerang,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              teks,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.navyTerang,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PilihanChip extends StatelessWidget {
  const _PilihanChip({
    required this.pilihan,
    required this.nilai,
    required this.onPilih,
    this.pesanSalah,
  });

  final Map<String, String> pilihan;
  final String? nilai;
  final ValueChanged<String> onPilih;
  final String? pesanSalah;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          children: [
            for (final e in pilihan.entries)
              ChoiceChip(
                label: Text(e.value),
                selected: nilai == e.key,
                onSelected: (_) => onPilih(e.key),
              ),
          ],
        ),
        if (pesanSalah != null)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4),
            child: Text(
              pesanSalah!,
              style: const TextStyle(fontSize: 12, color: AppColors.merah),
            ),
          ),
      ],
    );
  }
}
