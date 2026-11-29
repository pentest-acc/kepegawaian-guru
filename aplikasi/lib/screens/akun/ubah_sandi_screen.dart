import 'package:flutter/material.dart';

import '../../config/app_colors.dart';
import '../../services/api_service.dart';
import '../../services/profil_service.dart';
import '../../utils/pesan.dart';
import '../../utils/validator.dart';
import '../../widgets/input_field.dart';
import '../../widgets/tombol_utama.dart';

/// Ubah kata sandi. Wajib memasukkan kata sandi lama. Bawaannya, akun juga
/// dikeluarkan dari perangkat lain (berguna jika HP hilang / sandi bocor).
class UbahSandiScreen extends StatefulWidget {
  const UbahSandiScreen({super.key, this.profilService});

  final ProfilService? profilService;

  @override
  State<UbahSandiScreen> createState() => _UbahSandiScreenState();
}

class _UbahSandiScreenState extends State<UbahSandiScreen> {
  late final ProfilService _service = widget.profilService ?? ProfilService();
  final _formKey = GlobalKey<FormState>();
  final _lamaController = TextEditingController();
  final _baruController = TextEditingController();
  final _ulangController = TextEditingController();

  bool _keluarPerangkatLain = true;
  bool _menyimpan = false;
  Map<String, String> _kesalahanServer = const {};

  @override
  void dispose() {
    _lamaController.dispose();
    _baruController.dispose();
    _ulangController.dispose();
    super.dispose();
  }

  String? _cekBaru(String? nilai) {
    final lokal = Validator.kataSandi(nilai);
    if (lokal != null) return lokal;
    if (nilai == _lamaController.text) {
      return 'Kata sandi baru harus berbeda dengan yang lama.';
    }
    return _kesalahanServer['sandi_baru'];
  }

  Future<void> _simpan() async {
    FocusScope.of(context).unfocus();
    setState(() => _kesalahanServer = const {});
    if (!_formKey.currentState!.validate()) return;

    setState(() => _menyimpan = true);
    try {
      final pesan = await _service.ubahSandi(
        sandiLama: _lamaController.text,
        sandiBaru: _baruController.text,
        konfirmasi: _ulangController.text,
        keluarPerangkatLain: _keluarPerangkatLain,
      );
      if (!mounted) return;
      tampilkanPesan(context, pesan);
      Navigator.of(context).pop();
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
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Kembali',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text('Ubah Kata Sandi'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          children: [
            InputField(
              label: 'Kata sandi lama',
              controller: _lamaController,
              ikon: Icons.lock_outline_rounded,
              kataSandi: true,
              validator: (v) =>
                  Validator.wajib(v, 'Kata sandi lama') ??
                  _kesalahanServer['sandi_lama'],
            ),
            const SizedBox(height: 16),
            InputField(
              label: 'Kata sandi baru',
              hint: 'Minimal 6 karakter',
              controller: _baruController,
              ikon: Icons.lock_reset_rounded,
              kataSandi: true,
              validator: _cekBaru,
            ),
            const SizedBox(height: 16),
            InputField(
              label: 'Ulangi kata sandi baru',
              controller: _ulangController,
              ikon: Icons.lock_rounded,
              kataSandi: true,
              textInputAction: TextInputAction.done,
              validator: (v) =>
                  Validator.konfirmasiKataSandi(v, _baruController.text),
              onSubmitted: (_) => _simpan(),
            ),
            const SizedBox(height: 12),
            CheckboxListTile(
              value: _keluarPerangkatLain,
              onChanged: (v) => setState(() => _keluarPerangkatLain = v!),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text(
                'Keluarkan akun dari perangkat lain',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'Perangkat lain harus login ulang dengan kata sandi baru. '
                'Perangkat ini tetap masuk.',
                style: TextStyle(fontSize: 12, color: AppColors.teksAbu),
              ),
            ),
            const SizedBox(height: 20),
            TombolUtama(
              teks: 'Simpan Kata Sandi',
              ikon: Icons.save_rounded,
              sedangMemuat: _menyimpan,
              onPressed: _simpan,
            ),
          ],
        ),
      ),
    );
  }
}
