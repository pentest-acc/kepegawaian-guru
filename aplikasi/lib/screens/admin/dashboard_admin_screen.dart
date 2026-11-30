import 'package:flutter/material.dart';

import '../../config/app_colors.dart';
import '../../config/app_routes.dart';
import '../../models/dashboard_admin.dart';
import '../../models/pengguna.dart';
import '../../services/absen_service.dart';
import '../../services/api_service.dart';
import '../../services/auth_service.dart';
import '../../services/cuti_service.dart';
import '../../services/dashboard_service.dart';
import '../../services/guru_service.dart';
import '../../services/info_service.dart';
import '../../services/jadwal_service.dart';
import '../../services/laporan_service.dart';
import '../../services/pemilih_berkas.dart';
import '../../services/penyimpan_berkas.dart';
import '../../services/profil_service.dart';
import '../../utils/format_tanggal.dart';
import '../../widgets/avatar_pengguna.dart';
import '../../widgets/loading_overlay.dart';
import '../akun/profil_screen.dart';
import 'admin_lokasi_absen_screen.dart';
import 'admin_pilih_guru_screen.dart';
import 'data_guru_screen.dart';
import 'kelola_info_screen.dart';
import 'laporan_screen.dart';
import 'monitoring_absensi_screen.dart';
import 'pengaturan_sistem_screen.dart';
import 'persetujuan_cuti_screen.dart';

/// Menu-menu admin di Dashboard.
enum MenuAdmin {
  dataGuru('Data Guru', Icons.groups_rounded, Color(0xFF2B7BC4)),
  kelolaInfo('Kelola Info', Icons.campaign_rounded, Color(0xFF6C5CE7)),
  jadwal('Jadwal Mengajar', Icons.calendar_month_rounded, Color(0xFF2E9E80)),
  monitoring('Monitoring Absensi', Icons.fact_check_rounded, Color(0xFF0E7490)),
  riwayat(
    'Riwayat Absen Guru',
    Icons.manage_history_rounded,
    Color(0xFF7C3AED),
  ),
  cuti('Persetujuan Cuti', Icons.approval_rounded, Color(0xFFE5484D)),
  lokasi('Lokasi Absen', Icons.add_location_alt_rounded, Color(0xFFB7791F)),
  pengaturan('Pengaturan Sistem', Icons.tune_rounded, Color(0xFF475569)),
  laporan('Laporan', Icons.print_rounded, Color(0xFFDB2777));

  const MenuAdmin(this.nama, this.ikon, this.warna);

  final String nama;
  final IconData ikon;
  final Color warna;
}

/// Halaman awal Admin: ringkasan kehadiran hari ini, mapel yang belum
/// diabsen, guru yang cuti, dan menu-menu admin.
class DashboardAdminScreen extends StatefulWidget {
  const DashboardAdminScreen({
    super.key,
    required this.pengguna,
    this.authService,
    this.cutiService,
    this.profilService,
    this.dashboardService,
    this.guruService,
    this.infoService,
    this.absenService,
    this.jadwalService,
    this.pemilihBerkas,
    this.laporanService,
    this.penyimpanBerkas,
  });

  final Pengguna pengguna;
  final AuthService? authService;
  final CutiService? cutiService;
  final ProfilService? profilService;
  final DashboardService? dashboardService;
  final GuruService? guruService;
  final InfoService? infoService;
  final AbsenService? absenService;
  final JadwalService? jadwalService;
  final PemilihBerkas? pemilihBerkas;
  final LaporanService? laporanService;
  final PenyimpanBerkas? penyimpanBerkas;

  @override
  State<DashboardAdminScreen> createState() => _DashboardAdminScreenState();
}

class _DashboardAdminScreenState extends State<DashboardAdminScreen> {
  late final AuthService _auth = widget.authService ?? AuthService();
  late final CutiService _cuti = widget.cutiService ?? CutiService();
  late final ProfilService _profil = widget.profilService ?? ProfilService();
  late final DashboardService _dashboard =
      widget.dashboardService ?? DashboardService();
  late Pengguna _pengguna = widget.pengguna;
  bool _sedangKeluar = false;

  RingkasanDashboard? _data;
  bool _sedangMemuat = true;
  String? _pesanGagal;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() {
      _sedangMemuat = true;
      _pesanGagal = null;
    });
    try {
      final data = await _dashboard.ringkasan();
      if (!mounted) return;
      setState(() {
        _data = data;
        _sedangMemuat = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _sedangMemuat = false;
        _pesanGagal = e.pesan;
      });
    }
  }

  void _bukaProfil() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProfilScreen(
          pengguna: _pengguna,
          profilService: _profil,
          authService: _auth,
          onBerubah: (baru) => setState(() => _pengguna = baru),
        ),
      ),
    );
  }

  Widget _halaman(MenuAdmin menu) => switch (menu) {
    MenuAdmin.dataGuru => DataGuruScreen(
      guruService: widget.guruService,
      profilService: _profil,
      absenService: widget.absenService,
      jadwalService: widget.jadwalService,
    ),
    MenuAdmin.kelolaInfo => KelolaInfoScreen(
      infoService: widget.infoService,
      pemilihBerkas: widget.pemilihBerkas,
    ),
    MenuAdmin.jadwal => AdminPilihGuruScreen(
      jadwalService: widget.jadwalService,
      absenService: widget.absenService,
    ),
    MenuAdmin.monitoring => MonitoringAbsensiScreen(
      absenService: widget.absenService,
    ),
    MenuAdmin.riwayat => AdminPilihGuruScreen(
      tujuan: TujuanPilihGuru.riwayatAbsen,
      jadwalService: widget.jadwalService,
      absenService: widget.absenService,
    ),
    MenuAdmin.cuti => PersetujuanCutiScreen(
      cutiService: _cuti,
      absenService: widget.absenService,
    ),
    MenuAdmin.lokasi => AdminLokasiAbsenScreen(
      absenService: widget.absenService,
    ),
    MenuAdmin.pengaturan => PengaturanSistemScreen(
      absenService: widget.absenService,
    ),
    MenuAdmin.laporan => LaporanScreen(
      laporanService: widget.laporanService,
      penyimpanBerkas: widget.penyimpanBerkas,
    ),
  };

  Future<void> _buka(MenuAdmin menu) async {
    final halaman = _halaman(menu);
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => halaman));
    if (mounted) _muat(); // data mungkin berubah
  }

  Future<void> _keluar() async {
    setState(() => _sedangKeluar = true);
    await _auth.logout();
    if (!mounted) return;
    Navigator.of(
      context,
    ).pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
  }

  /// Keterangan kecil di bawah nama menu (mis. jumlah guru aktif).
  String? _keteranganMenu(MenuAdmin menu) {
    final data = _data;
    return switch (menu) {
      MenuAdmin.dataGuru when data != null => '${data.guruAktif} guru aktif',
      MenuAdmin.kelolaInfo when data != null => '${data.infoTerbit} info',
      MenuAdmin.laporan => 'PDF & Excel',
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    return LoadingOverlay(
      sedangMemuat: _sedangKeluar,
      teks: 'Sedang keluar...',
      child: Scaffold(
        backgroundColor: AppColors.putih,
        appBar: AppBar(
          title: const Text('Dashboard Admin'),
          actions: [
            IconButton(
              tooltip: 'Profil & pengaturan akun',
              onPressed: _bukaProfil,
              icon: const Icon(Icons.account_circle_rounded),
            ),
            IconButton(
              tooltip: 'Keluar',
              onPressed: _keluar,
              icon: const Icon(Icons.logout_rounded),
            ),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: _muat,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              _sapaan(),
              const SizedBox(height: 16),
              _kartuKehadiran(),
              if (_data?.perluPerhatian.isNotEmpty ?? false) ...[
                const SizedBox(height: 12),
                _kartuPerhatian(_data!.perluPerhatian),
              ],
              if (_data?.guruCuti.isNotEmpty ?? false) ...[
                const SizedBox(height: 12),
                _kartuGuruCuti(_data!.guruCuti),
              ],
              const SizedBox(height: 20),
              const Text(
                'Menu Admin',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.teks,
                ),
              ),
              const SizedBox(height: 10),
              GridView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  mainAxisExtent: 124,
                ),
                children: [
                  for (final menu in MenuAdmin.values)
                    _TombolMenu(
                      menu: menu,
                      keterangan: _keteranganMenu(menu),
                      menunggu: menu == MenuAdmin.cuti
                          ? (_data?.cutiMenunggu ?? 0)
                          : 0,
                      onTap: () => _buka(menu),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sapaan() {
    final tanggal = _data?.tanggal ?? DateTime.now();
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [AppColors.navy, AppColors.navyTerang],
        ),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: _bukaProfil,
            child: AvatarPenggunaFoto(
              pengguna: _pengguna,
              profilService: _profil,
              lebar: 54,
              tinggi: 54,
              bulat: true,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Halo, ${_pengguna.namaTampil}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _pengguna.jabatan,
                  style: const TextStyle(color: AppColors.mint, fontSize: 12.5),
                ),
                const SizedBox(height: 4),
                Text(
                  FormatTanggal.panjang(tanggal),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.75),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _kartuKehadiran() {
    final data = _data;
    Widget isi;
    if (data == null) {
      isi = _pesanGagal == null
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: LinearProgressIndicator(minHeight: 2),
            )
          : Column(
              children: [
                Text(
                  _pesanGagal!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 8),
                FilledButton(onPressed: _muat, child: const Text('Coba lagi')),
              ],
            );
    } else if (data.libur != null) {
      isi = _Kosong(
        ikon: Icons.beach_access_rounded,
        teks: 'Hari ini libur (${data.libur}). Tidak ada jadwal mengajar.',
      );
    } else if (data.kehadiran.mapel == 0) {
      isi = const _Kosong(
        ikon: Icons.event_busy_rounded,
        teks: 'Tidak ada jadwal mengajar hari ini.',
      );
    } else {
      isi = _isiKehadiran(data.kehadiran);
    }

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _buka(MenuAdmin.monitoring),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.garis),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Kehadiran Hari Ini',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.teks,
                      ),
                    ),
                  ),
                  if (_sedangMemuat && data != null)
                    const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  else if (data != null)
                    Text(
                      'per ${FormatTanggal.jam(data.waktuServer)}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.teksAbu,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              isi,
              const SizedBox(height: 8),
              const Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Flexible(
                    child: Text(
                      'Lihat Monitoring Absensi',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF2B7BC4),
                      ),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: Color(0xFF2B7BC4),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _isiKehadiran(KehadiranHariIni k) {
    final wajib = k.wajibAbsen;
    final persen = wajib == 0 ? 1.0 : k.diabsen / wajib;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '${k.diabsen}',
              style: const TextStyle(
                fontSize: 30,
                height: 1,
                fontWeight: FontWeight.w700,
                color: AppColors.navy,
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(left: 6, bottom: 2),
                child: Text(
                  'dari $wajib mapel sudah diabsen  •  '
                  '${k.guruMengajar} guru mengajar',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.teksAbu,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: persen.clamp(0, 1).toDouble(),
            minHeight: 8,
            backgroundColor: AppColors.isian,
            color: AppColors.hijau,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _Statistik('Tepat waktu', k.diabsen - k.terlambat, AppColors.hijau),
            _Statistik('Terlambat', k.terlambat, const Color(0xFFB7791F)),
            _Statistik('Izin/Sakit', k.izin, const Color(0xFF2B7BC4)),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _Statistik('Belum absen', k.belumAbsen + k.alpa, AppColors.merah),
            _Statistik('Berlangsung', k.berlangsung, const Color(0xFF7C3AED)),
            _Statistik('Belum mulai', k.belumMulai, AppColors.teksAbu),
          ],
        ),
      ],
    );
  }

  Widget _kartuPerhatian(List<MapelPerhatian> daftar) {
    const maks = 4;
    return _KartuBagian(
      ikon: Icons.warning_amber_rounded,
      warna: AppColors.merah,
      judul: 'Selesai tapi belum diabsen (${daftar.length})',
      onTap: () => _buka(MenuAdmin.monitoring),
      children: [
        for (final m in daftar.take(maks))
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 92,
                  child: Text(
                    m.jamTampil,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.merah,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    '${m.namaTampil}\n${m.mataPelajaran} '
                    '(${m.unit} ${m.kelas})',
                    style: const TextStyle(fontSize: 12, height: 1.35),
                  ),
                ),
              ],
            ),
          ),
        if (daftar.length > maks)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              '+${daftar.length - maks} lainnya',
              style: const TextStyle(fontSize: 12, color: AppColors.teksAbu),
            ),
          ),
      ],
    );
  }

  Widget _kartuGuruCuti(List<GuruCutiHariIni> daftar) {
    return _KartuBagian(
      ikon: Icons.event_available_rounded,
      warna: const Color(0xFF2B7BC4),
      judul: 'Cuti / izin / sakit hari ini (${daftar.length})',
      onTap: () => _buka(MenuAdmin.cuti),
      children: [
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final g in daftar)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF2B7BC4).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${g.namaTampil} • ${g.jenisTampil}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.navyTerang,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _Statistik extends StatelessWidget {
  const _Statistik(this.label, this.angka, this.warna);

  final String label;
  final int angka;
  final Color warna;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          color: warna.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              '$angka',
              style: TextStyle(
                fontSize: 17,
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
}

class _Kosong extends StatelessWidget {
  const _Kosong({required this.ikon, required this.teks});

  final IconData ikon;
  final String teks;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Icon(ikon, color: AppColors.teksAbu),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              teks,
              style: const TextStyle(fontSize: 13, color: AppColors.teksAbu),
            ),
          ),
        ],
      ),
    );
  }
}

class _KartuBagian extends StatelessWidget {
  const _KartuBagian({
    required this.ikon,
    required this.warna,
    required this.judul,
    required this.children,
    required this.onTap,
  });

  final IconData ikon;
  final Color warna;
  final String judul;
  final List<Widget> children;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: warna.withValues(alpha: 0.35)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(ikon, size: 20, color: warna),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      judul,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: warna,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.teksAbu,
                  ),
                ],
              ),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

class _TombolMenu extends StatelessWidget {
  const _TombolMenu({
    required this.menu,
    required this.onTap,
    this.keterangan,
    this.menunggu = 0,
  });

  final MenuAdmin menu;
  final VoidCallback onTap;
  final String? keterangan;

  /// Jumlah yang menunggu tindakan admin (lencana merah), mis. cuti.
  final int menunggu;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(6, 10, 6, 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.garis),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Badge(
                isLabelVisible: menunggu > 0,
                backgroundColor: AppColors.merah,
                label: Text('$menunggu'),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: menu.warna.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(menu.ikon, color: menu.warna, size: 24),
                ),
              ),
              const SizedBox(height: 8),
              Flexible(
                child: Text(
                  menu.nama,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.2,
                    fontWeight: FontWeight.w600,
                    color: AppColors.teks,
                  ),
                ),
              ),
              if (menunggu > 0)
                Text(
                  '$menunggu menunggu',
                  key: const Key('lencana-cuti'),
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.merah,
                  ),
                )
              else if (keterangan != null)
                Text(
                  keterangan!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.teksAbu,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
