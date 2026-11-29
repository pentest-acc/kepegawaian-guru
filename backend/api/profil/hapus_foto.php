<?php
/**
 * POST /api/profil/hapus_foto.php   (guru & admin)
 * Header: Authorization: Bearer <token>
 *
 * Menghapus foto profil (kembali menampilkan inisial nama).
 */
require_once __DIR__ . '/../../core/bootstrap.php';
require_once __DIR__ . '/../../core/profil.php';

wajib_method('POST');
$pengguna = wajib_login();
$id       = (int) $pengguna['id_pengguna'];

db()->prepare('UPDATE pengguna SET foto = NULL WHERE id_pengguna = ?')->execute([$id]);
hapus_file_foto_profil($pengguna['foto']);

kirim_json(200, true, 'Foto profil dihapus.', [
    'pengguna' => data_pengguna_publik(pengguna_by_id($id)),
]);
