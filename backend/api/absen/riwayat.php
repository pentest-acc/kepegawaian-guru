<?php
/**
 * GET /api/absen/riwayat.php?bulan=2026-11
 * Header: Authorization: Bearer <token>
 *
 * Guru  : riwayat absennya sendiri.
 * Admin : riwayat absen seorang guru, wajib menyertakan ?id_pengguna=2
 *
 * Riwayat absen guru selama satu bulan, untuk kalender Riwayat Absen.
 * Setiap tanggal berisi:
 *   libur : keterangan libur ("Hari Minggu" / dari tabel hari_libur) atau null
 *   cuti  : jenis cuti/izin/sakit yang sudah DISETUJUI admin, atau null
 *   mapel : mapel hari itu beserta absensinya (absensi null = tidak absen)
 *
 * - Mapel diambil dari jadwal mengajar mingguan yang SUDAH ADA pada tanggal
 *   tersebut (jadwal yang baru dibuat tidak dihitung ke tanggal sebelumnya),
 *   ditambah absensi yang jadwalnya sudah dihapus/diubah.
 * - Hari libur tidak berisi jadwal (kecuali ada absensi yang ditandai admin).
 * - 'mulai' = tanggal awal riwayat guru (akun dibuat atau absen pertama),
 *   dipakai aplikasi untuk membatasi pilihan tahun ajaran.
 * Bawaan bulan = bulan ini.
 */
require_once __DIR__ . '/../../core/bootstrap.php';
require_once __DIR__ . '/../../core/jadwal.php';
require_once __DIR__ . '/../../core/absen.php';
require_once __DIR__ . '/../../core/laporan.php';

wajib_method('GET');
$pengguna = wajib_login();
if ($pengguna['role'] === 'admin') {
    $stmt = db()->prepare("SELECT * FROM pengguna WHERE id_pengguna = ? AND role = 'guru'");
    $stmt->execute([(int) ($_GET['id_pengguna'] ?? 0)]);
    $guru = $stmt->fetch();
    if (!$guru) {
        kirim_json(404, false, 'Guru tidak ditemukan.');
    }
} else {
    $guru = $pengguna;
}
$idGuru = (int) $guru['id_pengguna'];

$sekarang = time();
$bulan    = (string) ($_GET['bulan'] ?? date('Y-m', $sekarang));
if (!preg_match('/^(\d{4})-(\d{2})$/', $bulan, $m)
    || (int) $m[1] < 2000 || (int) $m[1] > 2100
    || (int) $m[2] < 1 || (int) $m[2] > 12) {
    kirim_json(422, false, 'Bulan tidak valid (format YYYY-MM).');
}
$awal  = $bulan . '-01';
$akhir = date('Y-m-t', strtotime($awal));

// ---------- Tanggal awal riwayat ----------
$mulai = substr((string) $guru['dibuat_pada'], 0, 10);
$stmt  = db()->prepare('SELECT MIN(tanggal) FROM absensi WHERE id_pengguna = ?');
$stmt->execute([$idGuru]);
$absenPertama = $stmt->fetchColumn();
if ($absenPertama && $absenPertama < $mulai) {
    $mulai = $absenPertama;
}

// ---------- Setiap tanggal dalam bulan (core/laporan.php) ----------
$daftarHari = hari_riwayat_guru($guru, $awal, $akhir);

kirim_json(200, true, 'Riwayat absen ' . $bulan . '.', [
    'bulan'           => $bulan,
    'guru'            => [
        'id_pengguna' => $idGuru,
        'nomor_induk' => $guru['nomor_induk'],
        'nama_tampil' => nama_dengan_gelar($guru['nama_lengkap'], $guru['gelar']),
    ],
    'hari_ini'        => date('Y-m-d', $sekarang),
    'waktu_server'    => date('Y-m-d H:i:s', $sekarang),
    'mulai'           => $mulai,
    'toleransi_menit' => (int) pengaturan_absen()['toleransi_terlambat'],
    'hari'            => $daftarHari,
]);
