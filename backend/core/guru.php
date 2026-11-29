<?php
/**
 * Fungsi bantu menu Data Guru (khusus admin).
 *
 * - Admin menambah / mengubah data kepegawaian guru (NIY, nama, gelar, email,
 *   no. HP, jenis kelamin, unit, jabatan). Biodata lain (tempat & tanggal
 *   lahir, alamat, foto) diisi guru sendiri di menu Profil.
 * - Guru tidak dihapus agar riwayat absen & cuti tetap utuh; cukup
 *   dinonaktifkan (tidak bisa login, tidak muncul di Monitoring).
 * - Reset kata sandi membuat sandi sementara yang ditampilkan SEKALI ke admin.
 */

require_once __DIR__ . '/jadwal.php';

const UNIT_GURU = ['KB', 'TK', 'SD'];

/** Kata sandi acak yang mudah dibaca/diketik (tanpa huruf/angka yang mirip). */
function sandi_acak($panjang = 8)
{
    $huruf = 'abcdefghjkmnpqrstuvwxyz';
    $angka = '23456789';
    $semua = $huruf . $angka;
    $hasil = '';
    for ($i = 0; $i < $panjang - 2; $i++) {
        $hasil .= $semua[random_int(0, strlen($semua) - 1)];
    }
    // Pastikan ada huruf dan angka
    $hasil .= $huruf[random_int(0, strlen($huruf) - 1)] . $angka[random_int(0, strlen($angka) - 1)];
    return str_shuffle($hasil);
}

/** Akun guru (bukan admin) berdasarkan id, atau null. */
function guru_by_id($idPengguna)
{
    $stmt = db()->prepare(
        "SELECT p.*, (SELECT COUNT(*) FROM jadwal_mengajar j WHERE j.id_pengguna = p.id_pengguna) AS jumlah_jadwal
           FROM pengguna p WHERE p.id_pengguna = ? AND p.role = 'guru'"
    );
    $stmt->execute([(int) $idPengguna]);
    return $stmt->fetch() ?: null;
}

/** Data guru untuk menu Data Guru: data publik + jumlah jadwal & waktu bergabung. */
function data_guru_admin(array $p)
{
    return data_pengguna_publik($p) + [
        'nama_tampil'   => nama_dengan_gelar($p['nama_lengkap'], $p['gelar']),
        'jumlah_jadwal' => (int) ($p['jumlah_jadwal'] ?? 0),
        'dibuat_pada'   => $p['dibuat_pada'],
    ];
}

/**
 * Memeriksa isian tambah / ubah guru. Aturannya sama dengan pendaftaran akun.
 * @return array [data rapi, kesalahan per kolom]
 */
function periksa_isian_guru(array $input, $idPengguna = 0)
{
    $nomorInduk = input_teks($input, 'nomor_induk');
    $nama       = preg_replace('/\s+/', ' ', input_teks($input, 'nama_lengkap'));
    $gelar      = input_teks($input, 'gelar');
    $email      = strtolower(input_teks($input, 'email'));
    $noHp       = preg_replace('/[\s\-]/', '', input_teks($input, 'no_hp'));
    $kelamin    = strtoupper(input_teks($input, 'jenis_kelamin'));
    $unit       = strtoupper(input_teks($input, 'unit'));
    $jabatan    = preg_replace('/\s+/', ' ', input_teks($input, 'jabatan'));

    $kesalahan = [];
    if (!preg_match('/^[0-9A-Za-z.\-]{4,30}$/', $nomorInduk)) {
        $kesalahan['nomor_induk'] = 'Nomor Induk Yayasan 4-30 karakter (angka/huruf).';
    } else {
        $stmt = db()->prepare('SELECT 1 FROM pengguna WHERE nomor_induk = ? AND id_pengguna <> ?');
        $stmt->execute([$nomorInduk, (int) $idPengguna]);
        if ($stmt->fetchColumn()) {
            $kesalahan['nomor_induk'] = 'NIY ini sudah dipakai akun lain.';
        }
    }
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
        $stmt->execute([$email, (int) $idPengguna]);
        if ($stmt->fetchColumn()) {
            $kesalahan['email'] = 'Email ini sudah dipakai akun lain.';
        }
    }
    if (!preg_match('/^(\+62|62|0)8[0-9]{7,12}$/', $noHp)) {
        $kesalahan['no_hp'] = 'Nomor HP tidak valid. Contoh: 081234567890.';
    }
    if (!in_array($kelamin, ['L', 'P'], true)) {
        $kesalahan['jenis_kelamin'] = 'Pilih jenis kelamin.';
    }
    if (!in_array($unit, UNIT_GURU, true)) {
        $kesalahan['unit'] = 'Pilih unit tempat mengajar (KB, TK, atau SD).';
    }
    if (mb_strlen($jabatan) < 2 || mb_strlen($jabatan) > 50) {
        $kesalahan['jabatan'] = 'Jabatan 2 sampai 50 karakter, mis. Guru Kelas.';
    }

    return [[
        'nomor_induk'   => $nomorInduk,
        'nama_lengkap'  => $nama,
        'gelar'         => $gelar === '' ? null : $gelar,
        'email'         => $email,
        'no_hp'         => $noHp,
        'jenis_kelamin' => $kelamin,
        'unit'          => $unit,
        'jabatan'       => $jabatan,
    ], $kesalahan];
}
