<?php
/**
 * POST /api/profil/ubah.php   (guru & admin, body JSON)
 * Header: Authorization: Bearer <token>
 * {
 *   "nama_lengkap": "Guru Contoh",    (tanpa gelar)
 *   "gelar": "S.Pd.",                 ("" = tanpa gelar)
 *   "email": "guru@contoh.test",
 *   "no_hp": "081200000002",
 *   "jenis_kelamin": "L",             (L / P)
 *   "tempat_lahir": "Bekasi",         (opsional)
 *   "tanggal_lahir": "1990-05-12",    (opsional, YYYY-MM-DD)
 *   "alamat": "Jl. ..."               (opsional, maks 255)
 * }
 *
 * NIY, jabatan, unit, dan status akun tidak bisa diubah di sini (diatur admin).
 */
require_once __DIR__ . '/../../core/bootstrap.php';
require_once __DIR__ . '/../../core/profil.php';

wajib_method('POST');
$pengguna = wajib_login();
$id       = (int) $pengguna['id_pengguna'];

[$data, $kesalahan] = periksa_isian_profil(ambil_input(), $id);
if (!empty($kesalahan)) {
    // 409 jika satu-satunya masalah adalah email yang sudah dipakai akun lain
    $kode = count($kesalahan) === 1 && ($kesalahan['email'] ?? '') === PESAN_EMAIL_DIPAKAI ? 409 : 422;
    kirim_json($kode, false, reset($kesalahan), ['kesalahan' => $kesalahan]);
}

db()->prepare(
    'UPDATE pengguna
        SET nama_lengkap = ?, gelar = ?, email = ?, no_hp = ?, jenis_kelamin = ?,
            tempat_lahir = ?, tanggal_lahir = ?, alamat = ?
      WHERE id_pengguna = ?'
)->execute([
    $data['nama_lengkap'], $data['gelar'], $data['email'], $data['no_hp'], $data['jenis_kelamin'],
    $data['tempat_lahir'], $data['tanggal_lahir'], $data['alamat'], $id,
]);

kirim_json(200, true, 'Profil berhasil disimpan.', [
    'pengguna' => data_pengguna_publik(pengguna_by_id($id)),
]);
