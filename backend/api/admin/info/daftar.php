<?php
/**
 * GET /api/admin/info/daftar.php?status=semua   (khusus admin)
 * Header: Authorization: Bearer <token>
 *
 * Semua info kegiatan untuk menu Kelola Info (termasuk draf).
 *   status : semua (bawaan), terbit, atau draf
 *   cari   : kata di judul/isi (opsional)
 * Diurutkan dari kegiatan yang paling dekat waktunya. Setiap info menyertakan
 * waktu_hapus (kapan dihapus otomatis) dan jumlah guru yang menandainya penting.
 */
require_once __DIR__ . '/../../../core/bootstrap.php';
require_once __DIR__ . '/../../../core/jadwal.php';
require_once __DIR__ . '/../../../core/info.php';

wajib_method('GET');
wajib_login('admin');
$dihapus = bersihkan_info_kedaluwarsa();

$status = strtolower(trim((string) ($_GET['status'] ?? 'semua')));
if (!in_array($status, ['semua', 'terbit', 'draf'], true)) {
    kirim_json(422, false, 'Status tidak valid (semua, terbit, atau draf).');
}
$cari = mb_substr(trim((string) ($_GET['cari'] ?? '')), 0, 100);

$where = [];
$nilai = [];
if ($status !== 'semua') {
    $where[] = 'i.status = ?';
    $nilai[] = $status;
}
if ($cari !== '') {
    $pola    = '%' . addcslashes($cari, '%_\\') . '%';
    $where[] = '(i.judul LIKE ? OR i.isi LIKE ?)';
    $nilai[] = $pola;
    $nilai[] = $pola;
}
$stmt = db()->prepare(
    SQL_INFO_ADMIN . ($where ? ' WHERE ' . implode(' AND ', $where) : '')
    . " ORDER BY TIMESTAMP(i.tanggal_kegiatan, COALESCE(i.jam_kegiatan, '00:00:00')) ASC, i.id_info ASC"
);
$stmt->execute($nilai);

$jumlah = db()->query(
    "SELECT COUNT(*) AS semua, COALESCE(SUM(status = 'terbit'), 0) AS terbit, COALESCE(SUM(status = 'draf'), 0) AS draf
       FROM info_kegiatan"
)->fetch();

kirim_json(200, true, 'Daftar info kegiatan.', [
    'info'            => array_map('data_info_admin', $stmt->fetchAll()),
    'jumlah'          => array_map('intval', $jumlah),
    'baru_dihapus'    => $dihapus,
    'hapus_setelah_hari' => INFO_HAPUS_SETELAH,
]);
