<?php
/**
 * GET /api/auth/perangkat.php   (guru & admin)
 * Header: Authorization: Bearer <token>
 *
 * Daftar perangkat yang sedang login dengan akun ini (token yang masih
 * berlaku). "ini": true menandai perangkat yang sedang dipakai.
 */
require_once __DIR__ . '/../../core/bootstrap.php';
require_once __DIR__ . '/../../core/profil.php';

wajib_method('GET');
$pengguna = wajib_login();

$stmt = db()->prepare(
    'SELECT id_token, token_hash, perangkat, dibuat_pada, kedaluwarsa_pada
       FROM token_login
      WHERE id_pengguna = ? AND kedaluwarsa_pada > NOW()
      ORDER BY dibuat_pada DESC'
);
$stmt->execute([$pengguna['id_pengguna']]);
$sekarang = hash_token_sekarang();

$daftar = [];
foreach ($stmt->fetchAll() as $t) {
    $daftar[] = [
        'id_token'         => (int) $t['id_token'],
        'perangkat'        => $t['perangkat'] ?: 'Tidak diketahui',
        'dibuat_pada'      => $t['dibuat_pada'],
        'kedaluwarsa_pada' => $t['kedaluwarsa_pada'],
        'ini'              => hash_equals($t['token_hash'], $sekarang),
    ];
}
// Perangkat yang sedang dipakai ditampilkan paling atas
usort($daftar, function ($a, $b) {
    return (int) $b['ini'] - (int) $a['ini'];
});

kirim_json(200, true, count($daftar) . ' perangkat.', ['perangkat' => $daftar]);
