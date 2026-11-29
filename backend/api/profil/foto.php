<?php
/**
 * GET /api/profil/foto.php?id_pengguna=2
 * Header: Authorization: Bearer <token>
 *
 * Mengirim file foto profil seorang pengguna. Folder uploads/profil tertutup,
 * jadi foto hanya bisa dilihat oleh pengguna yang sudah login (guru & admin).
 * Bawaan id_pengguna = pengguna yang sedang login.
 */
require_once __DIR__ . '/../../core/bootstrap.php';
require_once __DIR__ . '/../../core/profil.php';

wajib_method('GET');
$pengguna = wajib_login();

$id      = (int) ($_GET['id_pengguna'] ?? $pengguna['id_pengguna']);
$pemilik = pengguna_by_id($id);
if (!$pemilik || $pemilik['foto'] === null) {
    kirim_json(404, false, 'Foto profil tidak ditemukan.');
}

$folder = realpath(__DIR__ . '/../../uploads/profil');
$lokasi = realpath(__DIR__ . '/../../uploads/' . $pemilik['foto']);
if ($folder === false || $lokasi === false || strpos($lokasi, $folder . DIRECTORY_SEPARATOR) !== 0) {
    kirim_json(404, false, 'File foto profil tidak ditemukan di server.');
}

$info = @getimagesize($lokasi);
header('Content-Type: ' . ($info['mime'] ?? 'application/octet-stream'));
header('Content-Length: ' . filesize($lokasi));
header('Cache-Control: private, max-age=86400');
header('X-Content-Type-Options: nosniff');
readfile($lokasi);
