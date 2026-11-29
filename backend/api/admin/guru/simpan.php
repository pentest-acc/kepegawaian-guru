<?php
/**
 * POST /api/admin/guru/simpan.php   (khusus admin, body JSON)
 * Header: Authorization: Bearer <token>
 * {
 *   "id_pengguna": 5,                  (kosong = tambah guru baru)
 *   "nomor_induk": "12345678913",
 *   "nama_lengkap": "Dewi Lestari",    (tanpa gelar)
 *   "gelar": "S.Pd.",
 *   "email": "dewi@contoh.test",
 *   "no_hp": "081200000005",
 *   "jenis_kelamin": "P",
 *   "unit": "TK",
 *   "jabatan": "Wali Kelas",
 *   "kata_sandi": ""                   (hanya saat tambah; kosong = dibuat otomatis)
 * }
 *
 * Saat menambah guru, jawaban berisi "sandi_awal" (ditampilkan SEKALI) untuk
 * diberikan ke guru. Guru bisa menggantinya di menu Pengaturan.
 */
require_once __DIR__ . '/../../../core/bootstrap.php';
require_once __DIR__ . '/../../../core/guru.php';

wajib_method('POST');
wajib_login('admin');
$input = ambil_input();

$id   = (int) ($input['id_pengguna'] ?? 0);
$lama = null;
if ($id > 0) {
    $lama = guru_by_id($id);
    if (!$lama) {
        kirim_json(404, false, 'Guru tidak ditemukan.');
    }
}

[$data, $kesalahan] = periksa_isian_guru($input, $id);
$sandi = '';
if (!$lama) {
    $sandi = input_sandi($input, 'kata_sandi');
    if ($sandi !== '' && strlen($sandi) < 6) {
        $kesalahan['kata_sandi'] = 'Kata sandi minimal 6 karakter (atau kosongkan agar dibuat otomatis).';
    }
}
if (!empty($kesalahan)) {
    $dipakai = array_intersect(array_values($kesalahan), ['NIY ini sudah dipakai akun lain.', 'Email ini sudah dipakai akun lain.']);
    kirim_json(count($dipakai) === count($kesalahan) ? 409 : 422, false, reset($kesalahan), ['kesalahan' => $kesalahan]);
}

$kolom = [
    $data['nomor_induk'], $data['nama_lengkap'], $data['gelar'], $data['email'], $data['no_hp'],
    $data['jenis_kelamin'], $data['unit'], $data['jabatan'],
];
if ($lama) {
    db()->prepare(
        'UPDATE pengguna
            SET nomor_induk = ?, nama_lengkap = ?, gelar = ?, email = ?, no_hp = ?,
                jenis_kelamin = ?, unit = ?, jabatan = ?
          WHERE id_pengguna = ?'
    )->execute(array_merge($kolom, [$id]));
    kirim_json(200, true, 'Data guru diperbarui.', ['guru' => data_guru_admin(guru_by_id($id))]);
}

$sandiAwal = $sandi !== '' ? $sandi : sandi_acak();
db()->prepare(
    "INSERT INTO pengguna
       (nomor_induk, nama_lengkap, gelar, email, no_hp, jenis_kelamin, unit, jabatan, password, role, status, dibuat_pada)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 'guru', 'aktif', ?)"
)->execute(array_merge($kolom, [password_hash($sandiAwal, PASSWORD_DEFAULT), date('Y-m-d H:i:s')]));
$idBaru = (int) db()->lastInsertId();

kirim_json(201, true, 'Guru ' . nama_dengan_gelar($data['nama_lengkap'], $data['gelar']) . ' ditambahkan.', [
    'guru'       => data_guru_admin(guru_by_id($idBaru)),
    'sandi_awal' => $sandi === '' ? $sandiAwal : null,
]);
