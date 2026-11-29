-- =====================================================================
-- Migrasi Sesi 8: Kelola Info Kegiatan oleh admin
--   - info_kegiatan.jam_kegiatan   : jam mulai kegiatan (boleh kosong)
--   - info_kegiatan.hapus_otomatis : info dihapus otomatis 2 hari setelah
--                                    kegiatan (bawaan: ya)
--   - index idx_info_hapus         : mempercepat pembersihan otomatis
--
-- Catatan: setelah migrasi, info lama yang kegiatannya sudah lewat lebih
-- dari 2 hari akan langsung terhapus saat aplikasi dibuka (sesuai aturan
-- baru). Admin bisa menambah info baru di menu Kelola Info Kegiatan.
--
-- Aman dijalankan ulang. Jalankan setelah migrasi Sesi 4c.
-- =====================================================================

SET @db := DATABASE();

-- 1. jam_kegiatan
SET @ada := (SELECT COUNT(*) FROM information_schema.COLUMNS
              WHERE TABLE_SCHEMA = @db AND TABLE_NAME = 'info_kegiatan' AND COLUMN_NAME = 'jam_kegiatan');
SET @sql := IF(@ada = 0,
  'ALTER TABLE info_kegiatan ADD COLUMN jam_kegiatan TIME NULL COMMENT ''Jam mulai kegiatan (kosong = sepanjang hari)'' AFTER tanggal_kegiatan',
  'SELECT ''jam_kegiatan sudah ada''');
PREPARE s FROM @sql; EXECUTE s; DEALLOCATE PREPARE s;

-- 2. hapus_otomatis
SET @ada := (SELECT COUNT(*) FROM information_schema.COLUMNS
              WHERE TABLE_SCHEMA = @db AND TABLE_NAME = 'info_kegiatan' AND COLUMN_NAME = 'hapus_otomatis');
SET @sql := IF(@ada = 0,
  'ALTER TABLE info_kegiatan ADD COLUMN hapus_otomatis BOOLEAN NOT NULL DEFAULT 1 COMMENT ''Dihapus otomatis 2 hari setelah kegiatan'' AFTER status',
  'SELECT ''hapus_otomatis sudah ada''');
PREPARE s FROM @sql; EXECUTE s; DEALLOCATE PREPARE s;

-- 3. index pembersihan
SET @ada := (SELECT COUNT(*) FROM information_schema.STATISTICS
              WHERE TABLE_SCHEMA = @db AND TABLE_NAME = 'info_kegiatan' AND INDEX_NAME = 'idx_info_hapus');
SET @sql := IF(@ada = 0,
  'ALTER TABLE info_kegiatan ADD KEY idx_info_hapus (hapus_otomatis, tanggal_kegiatan)',
  'SELECT ''idx_info_hapus sudah ada''');
PREPARE s FROM @sql; EXECUTE s; DEALLOCATE PREPARE s;
