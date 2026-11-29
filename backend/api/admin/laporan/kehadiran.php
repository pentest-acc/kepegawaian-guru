<?php
/**
 * GET /api/admin/laporan/kehadiran.php?dari=2026-11-01&sampai=2026-11-30&unit=SD   (khusus admin)
 * Header: Authorization: Bearer <token>
 *
 * Laporan rekap kehadiran guru dalam satu periode (maks. 1 tahun):
 *   guru   : rekap per guru (mapel wajib, hadir, terlambat, izin, sakit, cuti,
 *            tidak absen, alpa, menit mengajar & terlambat, persentase hadir)
 *   total  : jumlah seluruh guru
 *   detail : setiap mapel per tanggal (untuk lembar "Detail Absensi" di Excel)
 * unit opsional (KB/TK/SD). Guru nonaktif hanya ikut jika punya data di periode itu.
 * Aturan perhitungan sama dengan kalender Riwayat Absen (lihat core/laporan.php).
 */
require_once __DIR__ . '/../../../core/bootstrap.php';
require_once __DIR__ . '/../../../core/laporan.php';

wajib_method('GET');
$admin = wajib_login('admin');
[$dari, $sampai, $unit] = periode_laporan();
$sekarang = time();

$sql   = "SELECT * FROM pengguna WHERE role = 'guru'";
$nilai = [];
if ($unit !== null) {
    $sql    .= ' AND unit = ?';
    $nilai[] = $unit;
}
$stmt = db()->prepare($sql . ' ORDER BY unit, nama_lengkap');
$stmt->execute($nilai);

$kolomJumlah = ['hari_mengajar', 'mapel_wajib', 'hadir', 'terlambat', 'izin', 'sakit', 'cuti',
                'tidak_absen', 'alpa', 'menit_terlambat', 'menit_mengajar'];
$total  = array_fill_keys($kolomJumlah, 0);
$daftar = [];
$detail = [];
foreach ($stmt->fetchAll() as $guru) {
    [$r, $d] = rekap_kehadiran_guru($guru, $dari, $sampai, $sekarang);
    if ($guru['status'] !== 'aktif' && empty($d)) {
        continue;   // guru nonaktif tanpa data di periode ini
    }
    $daftar[] = $r;
    $detail   = array_merge($detail, $d);
    foreach ($kolomJumlah as $k) {
        $total[$k] += $r[$k];
    }
}
$total['jumlah_guru']  = count($daftar);
$total['persen_hadir'] = $total['mapel_wajib'] > 0
    ? round(($total['hadir'] + $total['terlambat']) * 100 / $total['mapel_wajib'], 1)
    : null;

usort($detail, function ($a, $b) {
    return [$a['tanggal'], $a['jam_mulai'], $a['nama_tampil']] <=> [$b['tanggal'], $b['jam_mulai'], $b['nama_tampil']];
});

kirim_json(200, true, 'Laporan kehadiran ' . count($daftar) . ' guru.', [
    'periode'         => ['dari' => $dari, 'sampai' => $sampai],
    'unit'            => $unit,
    'yayasan'         => identitas_yayasan(),
    'dibuat_pada'     => date('Y-m-d H:i:s', $sekarang),
    'dibuat_oleh'     => nama_dengan_gelar($admin['nama_lengkap'], $admin['gelar']),
    'toleransi_menit' => (int) pengaturan_absen()['toleransi_terlambat'],
    'guru'            => $daftar,
    'total'           => $total,
    'detail'          => $detail,
]);
