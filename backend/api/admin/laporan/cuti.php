<?php
/**
 * GET /api/admin/laporan/cuti.php?dari=2026-11-01&sampai=2026-11-30&unit=SD   (khusus admin)
 * Header: Authorization: Bearer <token>
 *
 * Laporan cuti / izin / sakit dalam satu periode (maks. 1 tahun):
 *   pengajuan : semua pengajuan yang tanggalnya beririsan dengan periode
 *               (menunggu, disetujui, ditolak)
 *   guru      : ringkasan per guru: hari cuti/izin/sakit yang DISETUJUI di dalam
 *               periode (hari kerja) + kuota cuti tahunan (tahun tanggal akhir)
 *   jumlah    : jumlah pengajuan per status
 * unit opsional (KB/TK/SD).
 */
require_once __DIR__ . '/../../../core/bootstrap.php';
require_once __DIR__ . '/../../../core/cuti.php';
require_once __DIR__ . '/../../../core/laporan.php';

wajib_method('GET');
$admin = wajib_login('admin');
[$dari, $sampai, $unit] = periode_laporan();
$sekarang = time();

$sql   = SQL_CUTI . ' WHERE c.tanggal_mulai <= ? AND c.tanggal_selesai >= ?';
$nilai = [$sampai, $dari];
if ($unit !== null) {
    $sql    .= ' AND p.unit = ?';
    $nilai[] = $unit;
}
$stmt = db()->prepare($sql . ' ORDER BY c.tanggal_mulai, p.nama_lengkap');
$stmt->execute($nilai);
$baris = $stmt->fetchAll();

$pengajuan = [];
$jumlah    = ['semua' => 0, 'menunggu' => 0, 'disetujui' => 0, 'ditolak' => 0];
$hariDalam = [];   // id_pengguna => [jenis => hari kerja di dalam periode]
foreach ($baris as $b) {
    $data = data_cuti_publik($b);
    // Hari kerja yang berada DI DALAM periode laporan
    $data['hari_dalam_periode'] = count(hari_kerja_cuti(max($b['tanggal_mulai'], $dari), min($b['tanggal_selesai'], $sampai)));
    $pengajuan[] = $data;
    $jumlah['semua']++;
    $jumlah[$b['status']]++;
    if ($b['status'] === 'disetujui') {
        $id = (int) $b['id_pengguna'];
        $hariDalam[$id][$b['jenis']] = ($hariDalam[$id][$b['jenis']] ?? 0) + $data['hari_dalam_periode'];
    }
}

// Ringkasan per guru (semua guru aktif di unit itu + guru yang punya pengajuan)
$sqlGuru   = "SELECT * FROM pengguna WHERE role = 'guru'";
$nilaiGuru = [];
if ($unit !== null) {
    $sqlGuru    .= ' AND unit = ?';
    $nilaiGuru[] = $unit;
}
$stmt = db()->prepare($sqlGuru . ' ORDER BY unit, nama_lengkap');
$stmt->execute($nilaiGuru);
$adaPengajuan = array_flip(array_map('intval', array_column($baris, 'id_pengguna')));
$tahunKuota   = (int) substr($sampai, 0, 4);
$guru = [];
foreach ($stmt->fetchAll() as $g) {
    $id = (int) $g['id_pengguna'];
    if ($g['status'] !== 'aktif' && !isset($adaPengajuan[$id])) {
        continue;
    }
    $kuota  = kuota_cuti($id, $tahunKuota);
    $guru[] = [
        'id_pengguna'    => $id,
        'nomor_induk'    => $g['nomor_induk'],
        'nama_tampil'    => nama_dengan_gelar($g['nama_lengkap'], $g['gelar']),
        'unit'           => $g['unit'],
        'status_akun'    => $g['status'],
        'hari_cuti'      => $hariDalam[$id]['cuti'] ?? 0,
        'hari_izin'      => $hariDalam[$id]['izin'] ?? 0,
        'hari_sakit'     => $hariDalam[$id]['sakit'] ?? 0,
        'jumlah_pengajuan' => count(array_filter($baris, function ($b) use ($id) {
            return (int) $b['id_pengguna'] === $id;
        })),
        'kuota'          => $kuota,
    ];
}

kirim_json(200, true, 'Laporan cuti/izin: ' . count($pengajuan) . ' pengajuan.', [
    'periode'     => ['dari' => $dari, 'sampai' => $sampai],
    'unit'        => $unit,
    'yayasan'     => identitas_yayasan(),
    'dibuat_pada' => date('Y-m-d H:i:s', $sekarang),
    'dibuat_oleh' => nama_dengan_gelar($admin['nama_lengkap'], $admin['gelar']),
    'tahun_kuota' => $tahunKuota,
    'pengajuan'   => $pengajuan,
    'guru'        => $guru,
    'jumlah'      => $jumlah,
]);
