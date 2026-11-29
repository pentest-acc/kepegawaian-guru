<?php
/**
 * POST /api/admin/info/simpan.php   (khusus admin, multipart/form-data)
 * Header: Authorization: Bearer <token>
 *
 * Isian:
 *   id_info          : kosong = tambah info baru, diisi = ubah info
 *   judul            : 5-150 karakter
 *   isi              : 10-5000 karakter
 *   kategori         : Pengumuman / Rapat / Acara / Libur / Lainnya
 *   tanggal_kegiatan : YYYY-MM-DD
 *   jam_kegiatan     : HH:MM (opsional; kosong = sepanjang hari)
 *   status           : terbit (tampil di aplikasi guru) / draf
 *   hapus_otomatis   : 1 (bawaan) / 0 - hapus otomatis 2 hari setelah kegiatan
 *   lampiran         : file (opsional) PDF/JPG/PNG/WEBP/Word/Excel/PowerPoint, maks 10 MB
 *   hapus_lampiran   : 1 = buang lampiran lama (saat mengubah)
 */
require_once __DIR__ . '/../../../core/bootstrap.php';
require_once __DIR__ . '/../../../core/jadwal.php';
require_once __DIR__ . '/../../../core/info.php';

wajib_method('POST');
$admin = wajib_login('admin');
$in    = $_POST;

$idInfo   = (int) ($in['id_info'] ?? 0);
$judul    = trim(preg_replace('/\s+/', ' ', (string) ($in['judul'] ?? '')));
$isi      = trim(str_replace("\r\n", "\n", (string) ($in['isi'] ?? '')));
$kategori = trim((string) ($in['kategori'] ?? ''));
$tanggal  = trim((string) ($in['tanggal_kegiatan'] ?? ''));
$jam      = trim((string) ($in['jam_kegiatan'] ?? ''));
$status   = trim((string) ($in['status'] ?? 'terbit'));
$otomatis = filter_var($in['hapus_otomatis'] ?? '1', FILTER_VALIDATE_BOOLEAN);
$buangLampiran = filter_var($in['hapus_lampiran'] ?? '0', FILTER_VALIDATE_BOOLEAN);

$lama = null;
if ($idInfo > 0) {
    $lama = info_admin_by_id($idInfo);
    if (!$lama) {
        kirim_json(404, false, 'Info tidak ditemukan (mungkin sudah terhapus otomatis).');
    }
}

$kesalahan = [];
if (mb_strlen($judul) < 5 || mb_strlen($judul) > 150) {
    $kesalahan['judul'] = 'Judul 5 sampai 150 karakter.';
}
if (mb_strlen($isi) < 10 || mb_strlen($isi) > 5000) {
    $kesalahan['isi'] = 'Isi info 10 sampai 5000 karakter.';
}
if (!in_array($kategori, KATEGORI_INFO, true)) {
    $kesalahan['kategori'] = 'Pilih kategori.';
}
if (!tanggal_valid($tanggal)) {
    $kesalahan['tanggal_kegiatan'] = 'Tanggal kegiatan wajib diisi (format YYYY-MM-DD).';
}
if ($jam !== '' && !preg_match('/^([01]\d|2[0-3]):[0-5]\d$/', $jam)) {
    $kesalahan['jam_kegiatan'] = 'Jam kegiatan tidak valid (format HH:MM).';
}
if (!in_array($status, ['terbit', 'draf'], true)) {
    $kesalahan['status'] = 'Status harus terbit atau draf.';
}
if (empty($kesalahan) && $otomatis) {
    $hapus = waktu_hapus_info($tanggal, $jam === '' ? null : $jam);
    if ($hapus <= date('Y-m-d H:i:s')) {
        $kesalahan['tanggal_kegiatan'] = 'Kegiatan ini sudah lewat lebih dari ' . INFO_HAPUS_SETELAH
            . ' hari, jadi info akan langsung terhapus. Periksa tanggalnya, atau matikan hapus otomatis.';
    }
}
if (!empty($kesalahan)) {
    kirim_json(422, false, reset($kesalahan), ['kesalahan' => $kesalahan]);
}

$lampiranBaru = simpan_lampiran_info();
$lampiran     = $lama['lampiran'] ?? null;
if ($lampiranBaru !== null || $buangLampiran) {
    $lampiran = $lampiranBaru;
}

$data = [$judul, $isi, $kategori, $tanggal, $jam === '' ? null : $jam . ':00', $lampiran, $status, $otomatis ? 1 : 0];
try {
    if ($lama) {
        db()->prepare(
            'UPDATE info_kegiatan
                SET judul = ?, isi = ?, kategori = ?, tanggal_kegiatan = ?, jam_kegiatan = ?,
                    lampiran = ?, status = ?, hapus_otomatis = ?
              WHERE id_info = ?'
        )->execute(array_merge($data, [$idInfo]));
    } else {
        db()->prepare(
            'INSERT INTO info_kegiatan
               (judul, isi, kategori, tanggal_kegiatan, jam_kegiatan, lampiran, status, hapus_otomatis,
                dibuat_oleh, dibuat_pada)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)'
        )->execute(array_merge($data, [$admin['id_pengguna'], date('Y-m-d H:i:s')]));
        $idInfo = (int) db()->lastInsertId();
    }
} catch (Throwable $e) {
    if ($lampiranBaru !== null) {
        hapus_file_lampiran_info($lampiranBaru);
    }
    throw $e;
}

// Lampiran lama yang diganti / dibuang ikut dihapus dari server
if ($lama && $lama['lampiran'] !== null && $lama['lampiran'] !== $lampiran) {
    hapus_file_lampiran_info($lama['lampiran']);
}

$pesan = $lama ? 'Info diperbarui.' : 'Info ditambahkan.';
if ($status === 'draf') {
    $pesan .= ' Masih draf, belum tampil di aplikasi guru.';
}
kirim_json($lama ? 200 : 201, true, $pesan, ['info' => data_info_admin(info_admin_by_id($idInfo))]);
