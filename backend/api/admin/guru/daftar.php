<?php
/**
 * GET /api/admin/guru/daftar.php?status=semua&unit=SD&cari=siti   (khusus admin)
 * Header: Authorization: Bearer <token>
 *
 * Daftar guru untuk menu Data Guru, lengkap dengan data profil (termasuk foto),
 * jumlah jadwal mengajar per minggu, dan jumlah per status.
 *   status : semua (bawaan), aktif, nonaktif
 *   unit   : KB / TK / SD (opsional)
 *   cari   : nama / NIY / email (opsional)
 */
require_once __DIR__ . '/../../../core/bootstrap.php';
require_once __DIR__ . '/../../../core/guru.php';

wajib_method('GET');
wajib_login('admin');

$status = strtolower(trim((string) ($_GET['status'] ?? 'semua')));
if (!in_array($status, ['semua', 'aktif', 'nonaktif'], true)) {
    kirim_json(422, false, 'Status tidak valid (semua, aktif, atau nonaktif).');
}
$unit = strtoupper(trim((string) ($_GET['unit'] ?? '')));
if ($unit !== '' && !in_array($unit, UNIT_GURU, true)) {
    kirim_json(422, false, 'Unit tidak valid (KB, TK, atau SD).');
}
$cari = mb_substr(trim((string) ($_GET['cari'] ?? '')), 0, 100);

$where = ["p.role = 'guru'"];
$nilai = [];
if ($status !== 'semua') {
    $where[] = 'p.status = ?';
    $nilai[] = $status;
}
if ($unit !== '') {
    $where[] = 'p.unit = ?';
    $nilai[] = $unit;
}
if ($cari !== '') {
    $pola    = '%' . addcslashes($cari, '%_\\') . '%';
    $where[] = '(p.nama_lengkap LIKE ? OR p.nomor_induk LIKE ? OR p.email LIKE ?)';
    array_push($nilai, $pola, $pola, $pola);
}

$stmt = db()->prepare(
    'SELECT p.*, (SELECT COUNT(*) FROM jadwal_mengajar j WHERE j.id_pengguna = p.id_pengguna) AS jumlah_jadwal
       FROM pengguna p
      WHERE ' . implode(' AND ', $where) . '
      ORDER BY p.status, p.nama_lengkap'
);
$stmt->execute($nilai);

$jumlah = db()->query(
    "SELECT COUNT(*) AS semua, COALESCE(SUM(status = 'aktif'), 0) AS aktif,
            COALESCE(SUM(status = 'nonaktif'), 0) AS nonaktif
       FROM pengguna WHERE role = 'guru'"
)->fetch();

kirim_json(200, true, 'Daftar guru.', [
    'guru'   => array_map('data_guru_admin', $stmt->fetchAll()),
    'jumlah' => array_map('intval', $jumlah),
]);
