<?php
/**
 * Fungsi bantu untuk fitur Info Kegiatan.
 *
 * Info dihapus OTOMATIS 2 hari setelah kegiatannya (jika hapus_otomatis = 1),
 * mis. rapat 1 November pukul 08.00 terhapus 3 November pukul 08.00. Info
 * tanpa jam dianggap berlangsung sampai akhir hari (23.59). Pembersihan
 * dijalankan setiap kali daftar/detail info dibuka (tanpa perlu cron),
 * sekaligus menghapus file lampirannya.
 */

const KATEGORI_INFO        = ['Pengumuman', 'Rapat', 'Acara', 'Libur', 'Lainnya'];
const INFO_HAPUS_SETELAH   = 2;      // hari setelah kegiatan
const MAKS_LAMPIRAN_INFO_KB = 10240; // 10 MB

/** Ekstensi lampiran yang diizinkan => jenis isi (MIME) yang cocok. */
const LAMPIRAN_INFO_DIIZINKAN = [
    'pdf'  => ['application/pdf'],
    'jpg'  => ['image/jpeg'],
    'jpeg' => ['image/jpeg'],
    'png'  => ['image/png'],
    'webp' => ['image/webp'],
    'doc'  => ['application/msword', 'application/vnd.ms-office', 'application/octet-stream'],
    'docx' => ['application/vnd.openxmlformats-officedocument.wordprocessingml.document', 'application/zip', 'application/octet-stream'],
    'xls'  => ['application/vnd.ms-excel', 'application/vnd.ms-office', 'application/octet-stream'],
    'xlsx' => ['application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', 'application/zip', 'application/octet-stream'],
    'ppt'  => ['application/vnd.ms-powerpoint', 'application/vnd.ms-office', 'application/octet-stream'],
    'pptx' => ['application/vnd.openxmlformats-officedocument.presentationml.presentation', 'application/zip', 'application/octet-stream'],
];

/**
 * Query dasar info kegiatan yang sudah terbit, sekaligus menandai apakah
 * info tersebut ditandai "penting" (bintang) oleh pengguna yang login.
 * Parameter pertama query ini selalu id_pengguna.
 */
const SQL_INFO_DASAR = '
    SELECT i.id_info, i.judul, i.isi, i.kategori, i.tanggal_kegiatan, i.jam_kegiatan,
           i.lampiran, i.dibuat_pada,
           (p.id_info IS NOT NULL) AS penting
      FROM info_kegiatan i
      LEFT JOIN info_penting p
             ON p.id_info = i.id_info AND p.id_pengguna = ?
     WHERE i.status = \'terbit\'';

/** Query info untuk admin (termasuk draf). */
const SQL_INFO_ADMIN = '
    SELECT i.*, u.nama_lengkap AS nama_pembuat, u.gelar AS gelar_pembuat,
           (SELECT COUNT(*) FROM info_penting p WHERE p.id_info = i.id_info) AS jumlah_penting
      FROM info_kegiatan i
      LEFT JOIN pengguna u ON u.id_pengguna = i.dibuat_oleh';

/** Nama lampiran untuk ditampilkan (tanpa awalan acak "a1b2c3d4-"). */
function nama_tampil_lampiran($file)
{
    return preg_replace('/^[0-9a-f]{8}-/', '', $file);
}

function data_lampiran_info($file)
{
    if (empty($file)) {
        return null;
    }
    return [
        'nama' => nama_tampil_lampiran($file),
        'url'  => url_backend() . '/uploads/lampiran/' . rawurlencode($file),
    ];
}

/** "08:00:00" -> "08:00", null tetap null. */
function jam_info($jam)
{
    return $jam === null ? null : substr($jam, 0, 5);
}

/**
 * Waktu info dihapus otomatis (Y-m-d H:i:s), atau null jika tidak dihapus
 * otomatis. Info tanpa jam dianggap sampai pukul 23.59.
 */
function waktu_hapus_info($tanggal, $jam, $hapusOtomatis = true)
{
    if (!$hapusOtomatis) {
        return null;
    }
    $mulai = $tanggal . ' ' . ($jam === null || $jam === '' ? '23:59:00' : substr($jam, 0, 5) . ':00');
    return date('Y-m-d H:i:s', strtotime($mulai . ' +' . INFO_HAPUS_SETELAH . ' days'));
}

/**
 * Ubah baris info_kegiatan menjadi data JSON untuk aplikasi.
 */
function data_info_publik(array $baris)
{
    return [
        'id_info'          => (int) $baris['id_info'],
        'judul'            => $baris['judul'],
        'isi'              => $baris['isi'],
        'kategori'         => $baris['kategori'],
        'tanggal_kegiatan' => $baris['tanggal_kegiatan'],
        'jam_kegiatan'     => jam_info($baris['jam_kegiatan'] ?? null),
        'dibuat_pada'      => $baris['dibuat_pada'],
        'lampiran'         => data_lampiran_info($baris['lampiran']),
        'penting'          => (bool) ($baris['penting'] ?? false),
    ];
}

/** Data info untuk halaman Kelola Info admin. */
function data_info_admin(array $b)
{
    $data = data_info_publik($b);
    unset($data['penting']);
    return $data + [
        'status'         => $b['status'],
        'hapus_otomatis' => (bool) $b['hapus_otomatis'],
        'waktu_hapus'    => waktu_hapus_info($b['tanggal_kegiatan'], $b['jam_kegiatan'], (bool) $b['hapus_otomatis']),
        'dibuat_oleh'    => isset($b['nama_pembuat']) ? nama_dengan_gelar($b['nama_pembuat'], $b['gelar_pembuat']) : null,
        'diubah_pada'    => $b['diubah_pada'],
        'jumlah_penting' => (int) ($b['jumlah_penting'] ?? 0),
    ];
}

function info_admin_by_id($idInfo)
{
    $stmt = db()->prepare(SQL_INFO_ADMIN . ' WHERE i.id_info = ?');
    $stmt->execute([(int) $idInfo]);
    return $stmt->fetch() ?: null;
}

/**
 * Menghapus info yang sudah lewat 2 hari dari waktu kegiatannya (beserta
 * file lampirannya). Mengembalikan jumlah info yang dihapus.
 */
function bersihkan_info_kedaluwarsa()
{
    $batas = date('Y-m-d H:i:s', strtotime('-' . INFO_HAPUS_SETELAH . ' days'));
    $stmt  = db()->prepare(
        "SELECT id_info, lampiran FROM info_kegiatan
          WHERE hapus_otomatis = 1
            AND tanggal_kegiatan <= DATE(?)
            AND TIMESTAMP(tanggal_kegiatan, COALESCE(jam_kegiatan, '23:59:00')) <= ?"
    );
    $stmt->execute([$batas, $batas]);
    $kedaluwarsa = $stmt->fetchAll();
    if (empty($kedaluwarsa)) {
        return 0;
    }

    $id    = array_map('intval', array_column($kedaluwarsa, 'id_info'));
    $tanda = implode(',', array_fill(0, count($id), '?'));
    db()->prepare("DELETE FROM info_kegiatan WHERE id_info IN ($tanda)")->execute($id);

    foreach ($kedaluwarsa as $info) {
        hapus_file_lampiran_info($info['lampiran']);
    }
    return count($id);
}

/** Menghapus file lampiran jika tidak dipakai info lain. */
function hapus_file_lampiran_info($file)
{
    if (empty($file) || basename($file) !== $file) {
        return;
    }
    $stmt = db()->prepare('SELECT COUNT(*) FROM info_kegiatan WHERE lampiran = ?');
    $stmt->execute([$file]);
    if ((int) $stmt->fetchColumn() > 0) {
        return;
    }
    $lokasi = __DIR__ . '/../uploads/lampiran/' . $file;
    if (is_file($lokasi)) {
        @unlink($lokasi);
    }
}

/**
 * Menyimpan file lampiran info dari field 'lampiran'.
 * @return string|null nama file di uploads/lampiran, null jika tidak ada file.
 */
function simpan_lampiran_info()
{
    $berkas = $_FILES['lampiran'] ?? null;
    if (!is_array($berkas) || !isset($berkas['error']) || is_array($berkas['error'])
        || $berkas['error'] === UPLOAD_ERR_NO_FILE) {
        return null;
    }
    if (in_array($berkas['error'], [UPLOAD_ERR_INI_SIZE, UPLOAD_ERR_FORM_SIZE], true)
        || $berkas['size'] > MAKS_LAMPIRAN_INFO_KB * 1024) {
        kirim_json(413, false, 'Ukuran lampiran maksimal ' . (MAKS_LAMPIRAN_INFO_KB / 1024) . ' MB.');
    }
    if ($berkas['error'] !== UPLOAD_ERR_OK || !is_uploaded_file($berkas['tmp_name'])) {
        kirim_json(422, false, 'Lampiran gagal diunggah. Silakan coba lagi.');
    }

    $asli = (string) $berkas['name'];
    $ext  = strtolower(pathinfo($asli, PATHINFO_EXTENSION));
    if (!isset(LAMPIRAN_INFO_DIIZINKAN[$ext])) {
        kirim_json(422, false, 'Lampiran harus berupa PDF, gambar (JPG/PNG/WEBP), Word, Excel, atau PowerPoint.');
    }
    if (function_exists('finfo_open')) {
        $finfo = finfo_open(FILEINFO_MIME_TYPE);
        $mime  = $finfo ? finfo_file($finfo, $berkas['tmp_name']) : false;
        if ($mime !== false && !in_array($mime, LAMPIRAN_INFO_DIIZINKAN[$ext], true)) {
            kirim_json(422, false, 'Isi file tidak sesuai dengan jenisnya (.' . $ext . ').');
        }
    }

    // Nama file: awalan acak + nama asli yang dirapikan, mis. "a1b2c3d4-undangan-rapat.pdf"
    $dasar = strtolower(pathinfo($asli, PATHINFO_FILENAME));
    $dasar = trim(preg_replace('/[^a-z0-9]+/', '-', $dasar), '-');
    $dasar = $dasar === '' ? 'lampiran' : substr($dasar, 0, 60);
    $nama  = bin2hex(random_bytes(4)) . '-' . $dasar . '.' . $ext;

    $folder = __DIR__ . '/../uploads/lampiran';
    if (!@move_uploaded_file($berkas['tmp_name'], $folder . '/' . $nama)) {
        throw new RuntimeException('Lampiran gagal disimpan ke ' . $folder . ' (cek izin tulis folder).');
    }
    return $nama;
}
