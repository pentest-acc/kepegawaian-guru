import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../config/app_colors.dart';
import '../../config/daftar_gelar.dart';
import '../../models/pengguna.dart';
import '../../services/api_service.dart';
import '../../services/profil_service.dart';
import '../../utils/pesan.dart';
import '../../utils/validator.dart';
import '../../widgets/input_field.dart';
import '../../widgets/loading_overlay.dart';
import '../../widgets/tombol_utama.dart';

/// Form ubah profil. Halaman ditutup dengan data [Pengguna] terbaru jika
/// berhasil disimpan.
class EditProfilScreen extends StatefulWidget {
  const EditProfilScreen({
    super.key,
    required this.pengguna,
    this.profilService,
    this.sekarang,
  });

  final Pengguna pengguna;
  final ProfilService? profilService;

  /// Sumber tanggal hari ini (untuk batas tanggal lahir saat pengujian).
  final DateTime Function()? sekarang;

  @override
  State<EditProfilScreen> createState() => _EditProfilScreenState();
}

class _EditProfilScreenState extends State<EditProfilScreen> {
  late final ProfilService _service = widget.profilService ?? ProfilService();
  final _formKey = GlobalKey<FormState>();

  late final _namaController = TextEditingController(
    text: widget.pengguna.namaLengkap,
  );
  late final _emailController = TextEditingController(
    text: widget.pengguna.email,
  );
  late final _noHpController = TextEditingController(
    text: widget.pengguna.noHp ?? '',
  );
  late final _tempatController = TextEditingController(
    text: widget.pengguna.tempatLahir ?? '',
  );
  late final _alamatController = TextEditingController(
    text: widget.pengguna.alamat ?? '',
  );

  late String _gelar = widget.pengguna.gelar ?? DaftarGelar.tanpaGelar;
  late String? _jenisKelamin = widget.pengguna.jenisKelamin;
  late DateTime? _tanggalLahir = widget.pengguna.tanggalLahirDate;

  bool _menyimpan = false;

  /// Pesan kesalahan dari server per kolom (mis. email sudah dipakai).
  Map<String, String> _kesalahanServer = const {};

  static const _pilihanKelamin = {'L': 'Laki-laki', 'P': 'Perempuan'};

  DateTime get _hariIni {
    final t = (widget.sekarang ?? DateTime.now)();
    return DateTime(t.year, t.month, t.day);
  }

  /// Pilihan gelar + gelar yang sedang dipakai (jika tidak ada di daftar).
  Map<String, String> get _pilihanGelar => {
    ...DaftarGelar.pilihan,
    if (!DaftarGelar.pilihan.containsKey(_gelar)) _gelar: _gelar,
  };

  @override
  void dispose() {
    _namaController.dispose();
    _emailController.dispose();
    _noHpController.dispose();
    _tempatController.dispose();
    _alamatController.dispose();
    super.dispose();
  }

  /// Validator lokal + pesan dari server untuk kolom [kunci].
  FormFieldValidator<String> _cek(
    String kunci,
    FormFieldValidator<String>? lokal,
  ) =>
      (nilai) => lokal?.call(nilai) ?? _kesalahanServer[kunci];

  static String? _cekTempat(String? nilai) {
    final teks = nilai?.trim() ?? '';
    if (teks.isEmpty) return null;
    if (!RegExp(r"^[\p{L} .'\-]{2,50}$", unicode: true).hasMatch(teks)) {
      return 'Tempat lahir 2-50 huruf.';
    }
    return null;
  }

  Future<void> _pilihTanggalLahir() async {
    final paling = DateTime(_hariIni.year - 17, _hariIni.month, _hariIni.day);
    final palingAwal = DateTime(_hariIni.year - 80, 1, 1);
    final awal = _tanggalLahir ?? DateTime(1990, 1, 1);
    final dipilih = await showDatePicker(
      context: context,
      initialDate: awal.isAfter(paling)
          ? paling
          : (awal.isBefore(palingAwal) ? palingAwal : awal),
      firstDate: palingAwal,
      lastDate: paling,
      initialDatePickerMode: DatePickerMode.year,
      helpText: 'Tanggal lahir',
    );
    if (dipilih != null) setState(() => _tanggalLahir = dipilih);
  }

  Future<void> _simpan() async {
    FocusScope.of(context).unfocus();
    setState(() => _kesalahanServer = const {});
    if (!_formKey.currentState!.validate()) return;

    setState(() => _menyimpan = true);
    try {
      final baru = await _service.ubahProfil(
        namaLengkap: _namaController.text,
        gelar: _gelar,
        email: _emailController.text,
        noHp: _noHpController.text.replaceAll(RegExp(r'[\s-]'), ''),
        jenisKelamin: _jenisKelamin!,
        tempatLahir: _tempatController.text,
        tanggalLahir: _tanggalLahir == null
            ? ''
            : DateFormat('yyyy-MM-dd').format(_tanggalLahir!),
        alamat: _alamatController.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(baru);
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
      teks: 'Menyimpan profil...',
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Kembali',
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          title: const Text('Ubah Profil'),
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.biru.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      color: AppColors.navyTerang,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        widget.pengguna.isAdmin
                            ? 'NIY ${widget.pengguna.nomorInduk} dan jabatan '
                                  'tidak bisa diubah di sini.'
                            : 'NIY ${widget.pengguna.nomorInduk}, jabatan, dan '
                                  'unit hanya bisa diubah oleh admin.',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.navyTerang,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const _Judul('Data Pribadi'),
              InputField(
                label: 'Nama Lengkap (tanpa gelar)',
                controller: _namaController,
                ikon: Icons.badge_outlined,
                textCapitalization: TextCapitalization.words,
                validator: _cek('nama_lengkap', Validator.namaLengkap),
              ),
              const SizedBox(height: 16),
              _Pilihan(
                label: 'Gelar',
                ikon: Icons.workspace_premium_outlined,
                pilihan: _pilihanGelar,
                nilai: _gelar,
                onChanged: (v) => setState(() => _gelar = v ?? ''),
              ),
              const SizedBox(height: 16),
              _Pilihan(
                label: 'Jenis Kelamin',
                ikon: Icons.wc_rounded,
                pilihan: _pilihanKelamin,
                nilai: _jenisKelamin,
                hint: 'Pilih jenis kelamin',
                onChanged: (v) => setState(() => _jenisKelamin = v),
                validator: (v) => v == null
                    ? 'Pilih jenis kelamin.'
                    : _kesalahanServer['jenis_kelamin'],
              ),
              const SizedBox(height: 16),
              InputField(
                label: 'Tempat Lahir',
                hint: 'contoh: Bekasi',
                controller: _tempatController,
                ikon: Icons.location_city_rounded,
                textCapitalization: TextCapitalization.words,
                validator: _cek('tempat_lahir', _cekTempat),
              ),
              const SizedBox(height: 16),
              const LabelIsian('Tanggal Lahir'),
              FormField<DateTime>(
                key: const Key('isian-tanggal-lahir'),
                validator: (_) => _kesalahanServer['tanggal_lahir'],
                builder: (field) => InkWell(
                  onTap: _pilihTanggalLahir,
                  borderRadius: BorderRadius.circular(14),
                  child: InputDecorator(
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.cake_outlined),
                      errorText: field.errorText,
                      suffixIcon: _tanggalLahir == null
                          ? const Icon(Icons.calendar_month_rounded)
                          : IconButton(
                              tooltip: 'Kosongkan tanggal lahir',
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () =>
                                  setState(() => _tanggalLahir = null),
                            ),
                    ),
                    child: Text(
                      _tanggalLahir == null
                          ? 'Pilih tanggal lahir'
                          : DateFormat(
                              'd MMMM yyyy',
                              'id_ID',
                            ).format(_tanggalLahir!),
                      style: TextStyle(
                        fontSize: 14,
                        color: _tanggalLahir == null
                            ? AppColors.teksAbu
                            : AppColors.teks,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              InputField(
                label: 'Alamat',
                hint: 'contoh: Jl. Melati No. 5, Babelan, Bekasi',
                controller: _alamatController,
                ikon: Icons.home_outlined,
                textCapitalization: TextCapitalization.sentences,
                minLines: 2,
                maxLines: 4,
                maxLength: 255,
                validator: _cek('alamat', null),
              ),
              const SizedBox(height: 12),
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
                textInputAction: TextInputAction.done,
                validator: _cek('no_hp', Validator.noHp),
              ),
              const SizedBox(height: 28),
              TombolUtama(
                teks: 'Simpan Profil',
                ikon: Icons.save_rounded,
                sedangMemuat: _menyimpan,
                onPressed: _simpan,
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

class _Pilihan extends StatelessWidget {
  const _Pilihan({
    required this.label,
    required this.ikon,
    required this.pilihan,
    required this.nilai,
    required this.onChanged,
    this.hint,
    this.validator,
  });

  final String label;
  final IconData ikon;
  final Map<String, String> pilihan;
  final String? nilai;
  final ValueChanged<String?> onChanged;
  final String? hint;
  final FormFieldValidator<String>? validator;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LabelIsian(label),
        DropdownButtonFormField<String>(
          key: Key('pilihan-$label'),
          initialValue: nilai,
          isExpanded: true,
          borderRadius: BorderRadius.circular(14),
          dropdownColor: Colors.white,
          icon: const Icon(Icons.keyboard_arrow_down_rounded),
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 14,
            color: AppColors.teks,
          ),
          hint: hint == null
              ? null
              : Text(
                  hint!,
                  style: const TextStyle(
                    color: AppColors.teksAbu,
                    fontSize: 14,
                  ),
                ),
          decoration: InputDecoration(prefixIcon: Icon(ikon)),
          items: pilihan.entries
              .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
              .toList(),
          onChanged: onChanged,
          validator: validator,
        ),
      ],
    );
  }
}
