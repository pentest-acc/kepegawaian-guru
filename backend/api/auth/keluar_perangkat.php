<?php
/**
 * POST /api/auth/keluar_perangkat.php   (guru & admin, body JSON)
 * Header: Authorization: Bearer <token>
 *
 * { "id_token": 12 }       -> keluarkan akun dari satu perangkat lain
 * { "semua_lain": true }   -> keluarkan dari semua perangkat kecuali yang ini
 *
 * Untuk keluar dari perangkat yang sedang dipakai, gunakan auth/logout.php.
 */
require_once __DIR__ . '/../../core/bootstrap.php';
require_once __DIR__ . '/../../core/profil.php';

wajib_method('POST');
$pengguna = wajib_login();
$id       = (int) $pengguna['id_pengguna'];
$input    = ambil_input();
$sekarang = hash_token_sekarang();

if (filter_var($input['semua_lain'] ?? false, FILTER_VALIDATE_BOOLEAN)) {
    $stmt = db()->prepare('DELETE FROM token_login WHERE id_pengguna = ? AND token_hash <> ?');
    $stmt->execute([$id, $sekarang]);
    kirim_json(200, true, $stmt->rowCount() > 0
        ? 'Akun dikeluarkan dari ' . $stmt->rowCount() . ' perangkat lain.'
        : 'Tidak ada perangkat lain yang sedang login.', ['jumlah' => $stmt->rowCount()]);
}

$stmt = db()->prepare('SELECT token_hash FROM token_login WHERE id_token = ? AND id_pengguna = ?');
$stmt->execute([(int) ($input['id_token'] ?? 0), $id]);
$hash = $stmt->fetchColumn();
if ($hash === false) {
    kirim_json(404, false, 'Perangkat tidak ditemukan (mungkin sudah keluar).');
}
if (hash_equals($hash, $sekarang)) {
    kirim_json(422, false, 'Ini perangkat yang sedang dipakai. Gunakan tombol Keluar.');
}

db()->prepare('DELETE FROM token_login WHERE id_token = ? AND id_pengguna = ?')
    ->execute([(int) $input['id_token'], $id]);
kirim_json(200, true, 'Akun dikeluarkan dari perangkat tersebut.', ['jumlah' => 1]);
