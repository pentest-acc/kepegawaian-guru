<?php
/**
 * Fungsi bantu Laporan (khusus admin) + data riwayat absen per tanggal.
 *
 * Aturan kehadiran SAMA dengan kalender Riwayat Absen guru:
 * - Mapel dihitung dari jadwal mingguan yang sudah ada pada tanggal itu
 *   (jadwal_mengajar.dibuat_pada), kecuali hari Minggu & hari libur.
 * - Mapel tanpa absensi pada hari cuti/izin/sakit yang DISETUJUI dihitung
 *   cuti/izin/sakit.
 * - Mapel tanpa absensi yang jam pelajarannya sudah lewat = tidak absen.
 * - Mapel yang belum selesai (hari ini / tanggal mendatang) tidak dihitung.
 * - Persentase kehadiran = (hadir + terlambat) / (hadir + terlambat + tidak
 *   absen + alpa). Izin/sakit/cuti tidak mengurangi persentase.
 */

require_once __DIR__ . '/jadwal.php';
require_once __DIR__ . '/absen.php';

const LAPORAN_MAKS_HARI = 366;
const LABEL_STATUS_LAPORAN = [
    'hadir'       => 'Hadir',
    'terlambat'   => 'Terlambat',
    'izin'        => 'Izin',
    'sakit'       => 'Sakit',
    'cuti'        => 'Cuti',
    'alpa'        => 'Alpa',
    'tidak_absen' => 'Tidak absen',
];

/**
 * Riwayat seorang guru per tanggal dari $awal sampai $akhir (Y-m-d).
 * Setiap tanggal: tanggal, hari, libur, cuti (jenis yang disetujui), mapel.
 */
function hari_riwayat_guru(array $guru, $awal, $akhir)
{
    $idGuru = (int) $guru['id_pengguna'];

    $stmt = db()->prepare(SQL_JADWAL . ' WHERE j.id_pengguna = ? ORDER BY j.jam_mulai');
    $stmt->execute([$idGuru]);
    $jadwalPerHari = [];
    foreach ($stmt->fetchAll() as $j) {
        $jadwalPerHari[$j['hari']][] = $j;
    }

    $stmt = db()->prepare(SQL_ABSENSI . ' WHERE a.id_pengguna = ? AND a.tanggal BETWEEN ? AND ?');
    $stmt->execute([$idGuru, $awal, $akhir]);
    $absensiPerTanggal = [];
    foreach ($stmt->fetchAll() as $a) {
        $absensiPerTanggal[$a['tanggal']][] = $a;
    }

    $stmt = db()->prepare('SELECT tanggal, keterangan FROM hari_libur WHERE tanggal BETWEEN ? AND ?');
    $stmt->execute([$awal, $akhir]);
    $hariLibur = $stmt->fetchAll(PDO::FETCH_KEY_PAIR);

    $stmt = db()->prepare(
        "SELECT jenis, tanggal_mulai, tanggal_selesai
           FROM cuti
          WHERE id_pengguna = ? AND status = 'disetujui'
            AND tanggal_mulai <= ? AND tanggal_selesai >= ?
          ORDER BY tanggal_mulai"
    );
    $stmt->execute([$idGuru, $akhir, $awal]);
    $daftarCuti = $stmt->fetchAll();

    $daftarHari = [];
    $tgl = new DateTime($awal);
    while ($tgl->format('Y-m-d') <= $akhir) {
        $tanggal  = $tgl->format('Y-m-d');
        $namaHari = NAMA_HARI[(int) $tgl->format('N')];
        $libur    = $namaHari === 'Minggu' ? 'Hari Minggu' : ($hariLibur[$tanggal] ?? null);

        $cuti = null;
        foreach ($daftarCuti as $c) {
            if ($c['tanggal_mulai'] <= $tanggal && $c['tanggal_selesai'] >= $tanggal) {
                $cuti = $c['jenis'];
                break;
            }
        }

        $jadwalHari = [];
        if ($libur === null) {
            foreach ($jadwalPerHari[$namaHari] ?? [] as $j) {
                if (substr((string) $j['dibuat_pada'], 0, 10) <= $tanggal) {
                    $jadwalHari[] = $j;
                }
            }
        }

        $daftarHari[] = [
            'tanggal' => $tanggal,
            'hari'    => $namaHari,
            'libur'   => $libur,
            'cuti'    => $cuti,
            'mapel'   => gabung_jadwal_absensi($jadwalHari, $absensiPerTanggal[$tanggal] ?? []),
        ];
        $tgl->modify('+1 day');
    }
    return $daftarHari;
}

/**
 * Status satu mapel untuk laporan: hadir, terlambat, izin, sakit, cuti, alpa,
 * tidak_absen, atau null (belum selesai, tidak dihitung).
 *
 * @param array       $mapel  hasil data_mapel_publik()
 * @param string|null $cuti   jenis cuti yang disetujui pada hari itu
 */
function status_mapel_laporan(array $mapel, $cuti, $tanggal, $hariIni, $jamSekarang)
{
    $a = $mapel['absensi'];
    if ($a !== null) {
        return $a['status'];   // hadir, terlambat, izin, sakit, cuti, alpa
    }
    if ($cuti !== null) {
        return $cuti;
    }
    if ($tanggal < $hariIni) {
        return 'tidak_absen';
    }
    if ($tanggal === $hariIni && $mapel['jam_selesai'] <= $jamSekarang) {
        return 'tidak_absen';
    }
    return null;
}

/** Menit antara dua jam "HH:MM". */
function menit_durasi($mulai, $selesai)
{
    return max(0, intdiv(detik_dari_jam($selesai) - detik_dari_jam($mulai), 60));
}

/**
 * Rekap kehadiran seorang guru dalam periode.
 * @return array [ringkasan, daftar detail per mapel]
 */
function rekap_kehadiran_guru(array $guru, $awal, $akhir, $sekarang)
{
    $hariIni = date('Y-m-d', $sekarang);
    $jamIni  = date('H:i', $sekarang);

    $r = [
        'id_pengguna'     => (int) $guru['id_pengguna'],
        'nomor_induk'     => $guru['nomor_induk'],
        'nama_tampil'     => nama_dengan_gelar($guru['nama_lengkap'], $guru['gelar']),
        'unit'            => $guru['unit'],
        'jabatan'         => $guru['jabatan'],
        'status_akun'     => $guru['status'],
        'hari_mengajar'   => 0,
        'mapel_wajib'     => 0,
        'hadir'           => 0,
        'terlambat'       => 0,
        'izin'            => 0,
        'sakit'           => 0,
        'cuti'            => 0,
        'tidak_absen'     => 0,
        'alpa'            => 0,
        'menit_terlambat' => 0,
        'menit_mengajar'  => 0,
        'persen_hadir'    => null,
    ];
    $detail = [];

    foreach (hari_riwayat_guru($guru, $awal, $akhir) as $h) {
        $adaMapel = false;
        foreach ($h['mapel'] as $m) {
            $status = status_mapel_laporan($m, $h['cuti'], $h['tanggal'], $hariIni, $jamIni);
            if ($status === null || !isset(LABEL_STATUS_LAPORAN[$status])) {
                continue;
            }
            $adaMapel = true;
            $r[$status]++;
            $a = $m['absensi'];
            if ($status === 'hadir' || $status === 'terlambat') {
                $r['menit_mengajar'] += menit_durasi($m['jam_mulai'], $m['jam_selesai']);
                $r['menit_terlambat'] += $a ? (int) $a['menit_terlambat'] : 0;
            }
            $detail[] = [
                'tanggal'         => $h['tanggal'],
                'hari'            => $h['hari'],
                'id_pengguna'     => $r['id_pengguna'],
                'nomor_induk'     => $r['nomor_induk'],
                'nama_tampil'     => $r['nama_tampil'],
                'unit'            => $m['unit'],
                'kelas'           => $m['kelas'],
                'mata_pelajaran'  => $m['mata_pelajaran'],
                'jam_mulai'       => $m['jam_mulai'],
                'jam_selesai'     => $m['jam_selesai'],
                'status'          => $status,
                'jam_absen'       => $a['jam_absen'] ?? null,
                'menit_terlambat' => $a ? (int) $a['menit_terlambat'] : 0,
                'lokasi'          => $a['lokasi'] ?? null,
                'jarak'           => $a['jarak'] ?? null,
                'keterangan'      => $a['keterangan'] ?? ($a === null && $h['cuti'] !== null ? 'Pengajuan ' . $h['cuti'] . ' disetujui' : null),
            ];
        }
        if ($adaMapel) {
            $r['hari_mengajar']++;
        }
    }

    $r['mapel_wajib'] = $r['hadir'] + $r['terlambat'] + $r['tidak_absen'] + $r['alpa'];
    if ($r['mapel_wajib'] > 0) {
        $r['persen_hadir'] = round(($r['hadir'] + $r['terlambat']) * 100 / $r['mapel_wajib'], 1);
    }
    return [$r, $detail];
}

/**
 * Membaca & memeriksa parameter periode laporan: dari, sampai (Y-m-d), unit.
 * @return array [dari, sampai, unit|null]
 */
function periode_laporan()
{
    $dari   = trim((string) ($_GET['dari'] ?? ''));
    $sampai = trim((string) ($_GET['sampai'] ?? ''));
    if (!tanggal_valid($dari) || !tanggal_valid($sampai)) {
        kirim_json(422, false, 'Tanggal periode tidak valid (format YYYY-MM-DD).');
    }
    if ($dari > $sampai) {
        kirim_json(422, false, 'Tanggal awal tidak boleh setelah tanggal akhir.');
    }
    $hari = (int) ((strtotime($sampai) - strtotime($dari)) / 86400) + 1;
    if ($hari > LAPORAN_MAKS_HARI) {
        kirim_json(422, false, 'Periode laporan maksimal 1 tahun.');
    }
    $unit = strtoupper(trim((string) ($_GET['unit'] ?? '')));
    if ($unit !== '' && !in_array($unit, ['KB', 'TK', 'SD'], true)) {
        kirim_json(422, false, 'Unit tidak valid (KB, TK, atau SD).');
    }
    return [$dari, $sampai, $unit === '' ? null : $unit];
}

/** Nama & alamat Yayasan untuk kop laporan. */
function identitas_yayasan()
{
    $b = db()->query('SELECT nama_yayasan, alamat_yayasan FROM pengaturan WHERE id_pengaturan = 1')->fetch();
    return [
        'nama'   => $b['nama_yayasan'] ?? 'Yayasan Tiara Harapan Jaya',
        'alamat' => $b['alamat_yayasan'] ?? null,
    ];
}
