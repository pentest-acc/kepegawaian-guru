<?php
/**
 * POST /api/admin/guru/status.php   (khusus admin, body JSON)
 * Header: Authorization: Bearer <token>
 * { "id_pengguna": 5, "status": "nonaktif" }   (aktif / nonaktif)
 *
 * Guru yang dinonaktifkan langsung keluar dari semua perangkat, tidak bisa
 * login, dan tidak muncul di Monitoring Absensi. Datanya (jadwal, riwayat
 * absen, cuti) tetap tersimpan dan kembali dipakai jika diaktifkan lagi.
 */
require_once __DIR__ . '/../../../core/bootstrap.php';
require_once __DIR__ . '/../../../core/guru.php';

wajib_method('POST');
wajib_login('admin');
$input = ambil_input();

$status = strtolower(input_teks($input, 'status'));
if (!in_array($status, ['aktif', 'nonaktif'], true)) {
    kirim_json(422, false, 'Status harus aktif atau nonaktif.');
}
$guru = guru_by_id((int) ($input['id_pengguna'] ?? 0));
if (!$guru) {
    kirim_json(404, false, 'Guru tidak ditemukan.');
}

db()->prepare('UPDATE pengguna SET status = ? WHERE id_pengguna = ?')->execute([$status, $guru['id_pengguna']]);
if ($status === 'nonaktif') {
    db()->prepare('DELETE FROM token_login WHERE id_pengguna = ?')->execute([$guru['id_pengguna']]);
}

$nama = nama_dengan_gelar($guru['nama_lengkap'], $guru['gelar']);
kirim_json(200, true, $status === 'aktif'
    ? 'Akun ' . $nama . ' diaktifkan kembali.'
    : 'Akun ' . $nama . ' dinonaktifkan dan dikeluarkan dari semua perangkat.', [
    'guru' => data_guru_admin(guru_by_id($guru['id_pengguna'])),
]);
