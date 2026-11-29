<?php
/**
 * Fungsi bantu Profil & Pengaturan akun (guru maupun admin).
 *
 * - Data yang boleh diubah sendiri: nama, gelar, email, no. HP, jenis kelamin,
 *   tempat & tanggal lahir, alamat, foto, dan pengingat absen.
 * - NIY, role, jabatan, unit, dan status akun hanya diubah admin.
 * - Foto profil disimpan di uploads/profil/ (tertutup), diambil lewat
 *   api/profil/foto.php oleh pengguna yang sudah login.
 */

const MAKS_FOTO_PROFIL_KB = 3072;
const PESAN_EMAIL_DIPAKAI = 'Email ini sudah dipakai akun lain.';
const MAKS_GAGAL_SANDI     = 5;   // percobaan sandi lama yang salah
const LAMA_KUNCI_SANDI     = 15;  // menit

/**
 * Memeriksa isian ubah profil. Aturan sama dengan pendaftaran akun.
 * @return array [data yang sudah dirapikan, daftar kesalahan per kolom]
 */
function periksa_isian_profil(array $input, $idPengguna)
{
    $nama     = preg_replace('/\s+/', ' ', input_teks($input, 'nama_lengkap'));
    $gelar    = input_teks($input, 'gelar');
    $email    = strtolower(input_teks($input, 'email'));
    $noHp     = preg_replace('/[\s\-]/', '', input_teks($input, 'no_hp'));
    $kelamin  = strtoupper(input_teks($input, 'jenis_kelamin'));
    $tempat   = preg_replace('/\s+/', ' ', input_teks($input, 'tempat_lahir'));
    $tanggal  = input_teks($input, 'tanggal_lahir');
    $alamat   = trim(preg_replace('/[ \t]+/', ' ', input_teks($input, 'alamat')));

    $kesalahan = [];
    if (mb_strlen($nama) < 3 || mb_strlen($nama) > 100) {
        $kesalahan['nama_lengkap'] = 'Nama lengkap minimal 3 dan maksimal 100 karakter.';
    } elseif (strpos($nama, ',') !== false) {
        $kesalahan['nama_lengkap'] = 'Tulis nama tanpa gelar. Gelar dipilih di kolom Gelar.';
    }
    if (!preg_match('/^[A-Za-z., ]{0,30}$/', $gelar)) {
        $kesalahan['gelar'] = 'Gelar tidak valid.';
    }
    if (!filter_var($email, FILTER_VALIDATE_EMAIL) || strlen($email) > 100) {
        $kesalahan['email'] = 'Format email tidak valid.';
    } else {
        $stmt = db()->prepare('SELECT 1 FROM pengguna WHERE email = ? AND id_pengguna <> ?');
        $stmt->execute([$email, $idPengguna]);
        if ($stmt->fetchColumn()) {
            $kesalahan['email'] = PESAN_EMAIL_DIPAKAI;
        }
    }
    if (!preg_match('/^(\+62|62|0)8[0-9]{7,12}$/', $noHp)) {
        $kesalahan['no_hp'] = 'Nomor HP tidak valid. Contoh: 081234567890.';
    }
    if (!in_array($kelamin, ['L', 'P'], true)) {
        $kesalahan['jenis_kelamin'] = 'Pilih jenis kelamin.';
    }
    if ($tempat !== '' && !preg_match('/^[\p{L} .\'\-]{2,50}$/u', $tempat)) {
        $kesalahan['tempat_lahir'] = 'Tempat lahir 2-50 huruf.';
    }
    if ($tanggal !== '') {
        if (!tanggal_valid_profil($tanggal)) {
            $kesalahan['tanggal_lahir'] = 'Tanggal lahir tidak valid (format YYYY-MM-DD).';
        } else {
            $umur = (int) (new DateTime($tanggal))->diff(new DateTime(date('Y-m-d')))->y;
            if ($tanggal > date('Y-m-d') || $umur < 17 || $umur > 80) {
                $kesalahan['tanggal_lahir'] = 'Tanggal lahir tidak masuk akal (umur 17-80 tahun).';
            }
        }
    }
    if (mb_strlen($alamat) > 255) {
        $kesalahan['alamat'] = 'Alamat maksimal 255 karakter.';
    }

    return [[
        'nama_lengkap'  => $nama,
        'gelar'         => $gelar === '' ? null : $gelar,
        'email'         => $email,
        'no_hp'         => $noHp,
        'jenis_kelamin' => $kelamin,
        'tempat_lahir'  => $tempat === '' ? null : $tempat,
        'tanggal_lahir' => $tanggal === '' ? null : $tanggal,
        'alamat'        => $alamat === '' ? null : $alamat,
    ], $kesalahan];
}

function tanggal_valid_profil($teks)
{
    if (!preg_match('/^(\d{4})-(\d{2})-(\d{2})$/', $teks, $m)) {
        return false;
    }
    return checkdate((int) $m[2], (int) $m[3], (int) $m[1]);
}

function pengguna_by_id($idPengguna)
{
    $stmt = db()->prepare('SELECT * FROM pengguna WHERE id_pengguna = ?');
    $stmt->execute([(int) $idPengguna]);
    return $stmt->fetch() ?: null;
}

/**
 * Menyimpan foto profil dari field 'foto'.
 * @return string path relatif di folder uploads
 */
function simpan_foto_profil($idPengguna)
{
    $berkas = $_FILES['foto'] ?? null;
    if (!is_array($berkas) || !isset($berkas['error']) || is_array($berkas['error'])
        || $berkas['error'] === UPLOAD_ERR_NO_FILE) {
        kirim_json(422, false, 'Pilih foto terlebih dahulu.');
    }
    if (in_array($berkas['error'], [UPLOAD_ERR_INI_SIZE, UPLOAD_ERR_FORM_SIZE], true)
        || $berkas['size'] > MAKS_FOTO_PROFIL_KB * 1024) {
        kirim_json(413, false, 'Ukuran foto maksimal ' . (MAKS_FOTO_PROFIL_KB / 1024) . ' MB.');
    }
    if ($berkas['error'] !== UPLOAD_ERR_OK || !is_uploaded_file($berkas['tmp_name'])) {
        kirim_json(422, false, 'Foto gagal diunggah. Silakan coba lagi.');
    }

    $ekstensi = [IMAGETYPE_JPEG => 'jpg', IMAGETYPE_PNG => 'png', IMAGETYPE_WEBP => 'webp'];
    $info     = @getimagesize($berkas['tmp_name']);
    if ($info === false || !isset($ekstensi[$info[2]]) || $info[0] < 64 || $info[1] < 64) {
        kirim_json(422, false, 'File harus berupa foto JPG, PNG, atau WEBP (minimal 64 x 64 piksel).');
    }

    $folder = __DIR__ . '/../uploads/profil';
    if (!is_dir($folder) && !@mkdir($folder, 0775, true) && !is_dir($folder)) {
        throw new RuntimeException('Folder foto profil tidak bisa dibuat: ' . $folder);
    }
    $nama = sprintf('%d-%s.%s', $idPengguna, bin2hex(random_bytes(12)), $ekstensi[$info[2]]);
    if (!@move_uploaded_file($berkas['tmp_name'], $folder . '/' . $nama)) {
        throw new RuntimeException('Foto profil gagal disimpan ke ' . $folder . ' (cek izin tulis folder).');
    }
    return 'profil/' . $nama;
}

function hapus_file_foto_profil($relatif)
{
    if ($relatif === null || $relatif === '') {
        return;
    }
    $lokasi = __DIR__ . '/../uploads/' . $relatif;
    if (is_file($lokasi)) {
        @unlink($lokasi);
    }
}

/** Hash token yang dipakai request ini (untuk menandai "perangkat ini"). */
function hash_token_sekarang()
{
    $token = ambil_token_request();
    return $token === null ? '' : hash('sha256', $token);
}
