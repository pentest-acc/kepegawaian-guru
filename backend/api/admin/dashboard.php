<?php
/**
 * GET /api/admin/dashboard.php   (khusus admin)
 * Header: Authorization: Bearer <token>
 *
 * Ringkasan untuk Dashboard admin:
 * - kehadiran hari ini per mapel (sudah diabsen, terlambat, izin/sakit/cuti,
 *   alpa, sedang berlangsung, belum dimulai, dan yang sudah selesai tetapi
 *   belum diabsen),
 * - daftar mapel yang perlu perhatian (sudah selesai tapi belum diabsen),
 * - guru yang cuti/izin/sakit hari ini,
 * - jumlah guru aktif, pengajuan cuti menunggu, dan info kegiatan terbit.
 */
require_once __DIR__ . '/../../core/bootstrap.php';
require_once __DIR__ . '/../../core/absen.php';
require_once __DIR__ . '/../../core/cuti.php';
require_once __DIR__ . '/../../core/info.php';

wajib_method('GET');
wajib_login('admin');
bersihkan_info_kedaluwarsa();

$sekarang = time();
$tanggal  = date('Y-m-d', $sekarang);
$hari     = NAMA_HARI[(int) date('N', $sekarang)];
$jamIni   = date('H:i', $sekarang);
$libur    = info_libur($tanggal);

$hitung = [
    'mapel'        => 0,
    'diabsen'      => 0,   // hadir + terlambat
    'terlambat'    => 0,
    'izin'         => 0,   // izin / sakit / cuti
    'alpa'         => 0,
    'belum_absen'  => 0,   // sudah selesai tapi belum diabsen
    'berlangsung'  => 0,   // sedang berlangsung, belum diabsen
    'belum_mulai'  => 0,
];
$perhatian = [];
$guruCuti  = [];
$guruMengajar = 0;

if ($libur === null) {
    $jadwal = db()->prepare(
        SQL_JADWAL . " JOIN pengguna p ON p.id_pengguna = j.id_pengguna
         WHERE j.hari = ? AND p.role = 'guru' AND p.status = 'aktif' ORDER BY j.jam_mulai"
    );
    $jadwal->execute([$hari]);
    $absensi = db()->prepare(SQL_ABSENSI . ' WHERE a.tanggal = ?');
    $absensi->execute([$tanggal]);

    $perGuru = [];
    foreach ($jadwal->fetchAll() as $j) {
        $perGuru[(int) $j['id_pengguna']]['jadwal'][] = $j;
    }
    foreach ($absensi->fetchAll() as $a) {
        $perGuru[(int) $a['id_pengguna']]['absensi'][] = $a;
    }
    $cuti = cuti_disetujui_tanggal($tanggal);

    if (!empty($perGuru) || !empty($cuti)) {
        $id    = array_unique(array_merge(array_keys($perGuru), array_keys($cuti)));
        $tanda = implode(',', array_fill(0, count($id), '?'));
        $stmt  = db()->prepare(
            "SELECT id_pengguna, nama_lengkap, gelar, status FROM pengguna WHERE id_pengguna IN ($tanda)"
        );
        $stmt->execute(array_values($id));
        $nama = [];
        foreach ($stmt->fetchAll() as $p) {
            if ($p['status'] === 'aktif') {
                $nama[(int) $p['id_pengguna']] = nama_dengan_gelar($p['nama_lengkap'], $p['gelar']);
            }
        }

        foreach ($cuti as $idGuru => $jenis) {
            if (isset($nama[$idGuru])) {
                $guruCuti[] = ['id_pengguna' => (int) $idGuru, 'nama_tampil' => $nama[$idGuru], 'jenis' => $jenis];
            }
        }

        foreach ($perGuru as $idGuru => $isi) {
            if (!isset($nama[$idGuru])) {
                continue;
            }
            $mapel = gabung_jadwal_absensi($isi['jadwal'] ?? [], $isi['absensi'] ?? []);
            if (!empty($mapel)) {
                $guruMengajar++;
            }
            foreach ($mapel as $m) {
                $hitung['mapel']++;
                $status = $m['absensi']['status'] ?? null;
                if ($status === 'hadir' || $status === 'terlambat') {
                    $hitung['diabsen']++;
                    if ($status === 'terlambat') {
                        $hitung['terlambat']++;
                    }
                } elseif (in_array($status, ['izin', 'sakit', 'cuti'], true) || ($status === null && isset($cuti[$idGuru]))) {
                    $hitung['izin']++;
                } elseif ($status === 'alpa') {
                    $hitung['alpa']++;
                } elseif ($m['jam_selesai'] <= $jamIni) {
                    $hitung['belum_absen']++;
                    $perhatian[] = [
                        'id_pengguna'    => $idGuru,
                        'nama_tampil'    => $nama[$idGuru],
                        'mata_pelajaran' => $m['mata_pelajaran'],
                        'unit'           => $m['unit'],
                        'kelas'          => $m['kelas'],
                        'jam_mulai'      => $m['jam_mulai'],
                        'jam_selesai'    => $m['jam_selesai'],
                    ];
                } elseif ($m['jam_mulai'] <= $jamIni) {
                    $hitung['berlangsung']++;
                } else {
                    $hitung['belum_mulai']++;
                }
            }
        }
    }
}

usort($perhatian, function ($a, $b) {
    return strcmp($a['jam_selesai'], $b['jam_selesai']);
});

$guruAktif     = (int) db()->query("SELECT COUNT(*) FROM pengguna WHERE role = 'guru' AND status = 'aktif'")->fetchColumn();
$cutiMenunggu  = (int) db()->query("SELECT COUNT(*) FROM cuti WHERE status = 'menunggu'")->fetchColumn();
$infoTerbit    = (int) db()->query("SELECT COUNT(*) FROM info_kegiatan WHERE status = 'terbit'")->fetchColumn();

kirim_json(200, true, 'Ringkasan dashboard.', [
    'tanggal'       => $tanggal,
    'hari'          => $hari,
    'waktu_server'  => date('Y-m-d H:i:s', $sekarang),
    'libur'         => $libur,
    'kehadiran'     => $hitung + ['guru_mengajar' => $guruMengajar],
    'perlu_perhatian' => $perhatian,
    'guru_cuti'     => $guruCuti,
    'jumlah'        => [
        'guru_aktif'    => $guruAktif,
        'cuti_menunggu' => $cutiMenunggu,
        'info_terbit'   => $infoTerbit,
    ],
]);
