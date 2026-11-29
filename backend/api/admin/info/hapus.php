<?php
/**
 * POST /api/admin/info/hapus.php   (khusus admin, body JSON)
 * Header: Authorization: Bearer <token>
 * { "id_info": 5 }
 *
 * Menghapus info beserta file lampirannya. Tanda "penting" dari guru ikut
 * terhapus (ON DELETE CASCADE).
 */
require_once __DIR__ . '/../../../core/bootstrap.php';
require_once __DIR__ . '/../../../core/info.php';

wajib_method('POST');
wajib_login('admin');
$input = ambil_input();

$stmt = db()->prepare('SELECT id_info, judul, lampiran FROM info_kegiatan WHERE id_info = ?');
$stmt->execute([(int) ($input['id_info'] ?? 0)]);
$info = $stmt->fetch();
if (!$info) {
    kirim_json(404, false, 'Info tidak ditemukan (mungkin sudah terhapus).');
}

db()->prepare('DELETE FROM info_kegiatan WHERE id_info = ?')->execute([$info['id_info']]);
hapus_file_lampiran_info($info['lampiran']);

kirim_json(200, true, 'Info "' . $info['judul'] . '" dihapus.');
