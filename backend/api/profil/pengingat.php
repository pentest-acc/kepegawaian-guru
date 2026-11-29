<?php
/**
 * POST /api/profil/pengingat.php   (guru & admin, body JSON)
 * Header: Authorization: Bearer <token>
 * { "notifikasi_aktif": true }
 *
 * Menyalakan / mematikan pengingat absen (kartu pengingat di Beranda guru).
 */
require_once __DIR__ . '/../../core/bootstrap.php';
require_once __DIR__ . '/../../core/profil.php';

wajib_method('POST');
$pengguna = wajib_login();
$input    = ambil_input();

$nilai = filter_var($input['notifikasi_aktif'] ?? null, FILTER_VALIDATE_BOOLEAN, FILTER_NULL_ON_FAILURE);
if ($nilai === null) {
    kirim_json(422, false, 'Nilai notifikasi_aktif harus true atau false.');
}

db()->prepare('UPDATE pengguna SET notifikasi_aktif = ? WHERE id_pengguna = ?')
    ->execute([$nilai ? 1 : 0, $pengguna['id_pengguna']]);

kirim_json(200, true, $nilai ? 'Pengingat absen dinyalakan.' : 'Pengingat absen dimatikan.', [
    'pengguna' => data_pengguna_publik(pengguna_by_id($pengguna['id_pengguna'])),
]);
