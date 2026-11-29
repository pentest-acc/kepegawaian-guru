<?php
/**
 * POST /api/profil/unggah_foto.php   (multipart/form-data, guru & admin)
 * Header: Authorization: Bearer <token>
 * Isian: foto (JPG/PNG/WEBP, maks 3 MB, minimal 64 x 64 piksel)
 *
 * Mengganti foto profil. Foto lama dihapus dari server.
 */
require_once __DIR__ . '/../../core/bootstrap.php';
require_once __DIR__ . '/../../core/profil.php';

wajib_method('POST');
$pengguna = wajib_login();
$id       = (int) $pengguna['id_pengguna'];

$baru = simpan_foto_profil($id);
db()->prepare('UPDATE pengguna SET foto = ? WHERE id_pengguna = ?')->execute([$baru, $id]);
hapus_file_foto_profil($pengguna['foto']);

kirim_json(200, true, 'Foto profil diperbarui.', [
    'pengguna' => data_pengguna_publik(pengguna_by_id($id)),
]);
