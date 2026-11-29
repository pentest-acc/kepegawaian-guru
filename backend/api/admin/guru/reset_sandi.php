<?php
/**
 * POST /api/admin/guru/reset_sandi.php   (khusus admin, body JSON)
 * Header: Authorization: Bearer <token>
 * { "id_pengguna": 5 }
 *
 * Untuk guru yang lupa kata sandi: membuat kata sandi sementara (8 karakter),
 * mengeluarkan guru dari semua perangkat, dan membuka kunci login jika akun
 * terkunci karena salah sandi. Jawaban berisi "sandi_baru" (ditampilkan
 * SEKALI) untuk diberikan ke guru, lalu guru sebaiknya menggantinya di
 * menu Pengaturan.
 */
require_once __DIR__ . '/../../../core/bootstrap.php';
require_once __DIR__ . '/../../../core/guru.php';

wajib_method('POST');
wajib_login('admin');
$input = ambil_input();

$guru = guru_by_id((int) ($input['id_pengguna'] ?? 0));
if (!$guru) {
    kirim_json(404, false, 'Guru tidak ditemukan.');
}

$sandi = sandi_acak();
$id    = (int) $guru['id_pengguna'];
db()->prepare('UPDATE pengguna SET password = ? WHERE id_pengguna = ?')
    ->execute([password_hash($sandi, PASSWORD_DEFAULT), $id]);
db()->prepare('DELETE FROM token_login WHERE id_pengguna = ?')->execute([$id]);
db()->prepare('DELETE FROM percobaan_login WHERE identitas IN (?, ?)')->execute(['akun:' . $id, 'ubah_sandi:' . $id]);

kirim_json(200, true, 'Kata sandi ' . nama_dengan_gelar($guru['nama_lengkap'], $guru['gelar']) . ' direset.', [
    'sandi_baru' => $sandi,
]);
