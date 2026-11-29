<?php
/**
 * POST /api/auth/ubah_sandi.php   (guru & admin, body JSON)
 * Header: Authorization: Bearer <token>
 * {
 *   "sandi_lama": "guru123",
 *   "sandi_baru": "rahasia456",          (minimal 6 karakter, beda dengan yang lama)
 *   "konfirmasi_sandi": "rahasia456",
 *   "keluar_perangkat_lain": true        (opsional, bawaan true)
 * }
 *
 * Sandi lama yang salah 5 kali dalam 15 menit membuat fitur ini dikunci
 * sementara (memakai tabel percobaan_login, sama seperti login).
 */
require_once __DIR__ . '/../../core/bootstrap.php';
require_once __DIR__ . '/../../core/profil.php';

wajib_method('POST');
$pengguna = wajib_login();
$id       = (int) $pengguna['id_pengguna'];
$input    = ambil_input();

$lama       = input_sandi($input, 'sandi_lama');
$baru       = input_sandi($input, 'sandi_baru');
$konfirmasi = input_sandi($input, 'konfirmasi_sandi');
$keluarLain = filter_var($input['keluar_perangkat_lain'] ?? true, FILTER_VALIDATE_BOOLEAN);

$kesalahan = [];
if ($lama === '') {
    $kesalahan['sandi_lama'] = 'Kata sandi lama wajib diisi.';
}
if (strlen($baru) < 6) {
    $kesalahan['sandi_baru'] = 'Kata sandi baru minimal 6 karakter.';
} elseif ($baru === $lama) {
    $kesalahan['sandi_baru'] = 'Kata sandi baru harus berbeda dengan yang lama.';
}
if ($konfirmasi !== $baru) {
    $kesalahan['konfirmasi_sandi'] = 'Konfirmasi kata sandi tidak sama.';
}
if (!empty($kesalahan)) {
    kirim_json(422, false, reset($kesalahan), ['kesalahan' => $kesalahan]);
}

// ---------- Batas percobaan sandi lama yang salah ----------
$kunci = 'ubah_sandi:' . $id;
$cek   = db()->prepare(
    'SELECT COUNT(*) FROM percobaan_login WHERE identitas = ? AND waktu > DATE_SUB(NOW(), INTERVAL ? MINUTE)'
);
$cek->execute([$kunci, LAMA_KUNCI_SANDI]);
if ((int) $cek->fetchColumn() >= MAKS_GAGAL_SANDI) {
    kirim_json(429, false, 'Terlalu sering salah memasukkan kata sandi lama. Coba lagi dalam '
        . LAMA_KUNCI_SANDI . ' menit.');
}

if (!password_verify($lama, $pengguna['password'])) {
    db()->prepare('INSERT INTO percobaan_login (identitas, alamat_ip) VALUES (?, ?)')
        ->execute([$kunci, $_SERVER['REMOTE_ADDR'] ?? null]);
    kirim_json(422, false, 'Kata sandi lama salah.', ['kesalahan' => ['sandi_lama' => 'Kata sandi lama salah.']]);
}

db()->prepare('UPDATE pengguna SET password = ? WHERE id_pengguna = ?')
    ->execute([password_hash($baru, PASSWORD_DEFAULT), $id]);
db()->prepare('DELETE FROM percobaan_login WHERE identitas = ?')->execute([$kunci]);

$keluar = 0;
if ($keluarLain) {
    $stmt = db()->prepare('DELETE FROM token_login WHERE id_pengguna = ? AND token_hash <> ?');
    $stmt->execute([$id, hash_token_sekarang()]);
    $keluar = $stmt->rowCount();
}

kirim_json(200, true, 'Kata sandi berhasil diubah.'
    . ($keluar > 0 ? ' Akun dikeluarkan dari ' . $keluar . ' perangkat lain.' : ''), [
    'perangkat_dikeluarkan' => $keluar,
]);
