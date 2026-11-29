# Database `db_kepegawaian_guru`

File SQL: [`db_kepegawaian_guru.sql`](db_kepegawaian_guru.sql). Bisa langsung di-import lewat phpMyAdmin (tombol **Database** di Laragon) — langkah bergambar ada di [README utama](../README.md#3-menyalakan-laragon--menyiapkan-database). Sudah diuji di MySQL 8.0, MySQL 8.4 (Docker), MariaDB 10.11, dan phpMyAdmin 5.2.

Jika memakai Docker (`docker compose up -d`), file ini otomatis di-import saat database Docker pertama kali dibuat.

> Struktur database dirancang lengkap dari awal sesuai Project Charter, jadi semua tabel sudah ada walaupun fiturnya dibuat bertahap.
> Bagian ini juga bisa dipakai sebagai bahan **ERD** dan **Kamus Data** untuk tugas analisa & desain sistem.

## ERD (Entity Relationship Diagram)

```mermaid
erDiagram
    pengguna ||--o{ token_login : "memiliki"
    pengguna ||--o{ jadwal_mengajar : "mengajar"
    pengguna ||--o{ absensi : "melakukan"
    pengguna ||--o{ cuti : "mengajukan"
    pengguna ||--o{ info_kegiatan : "membuat (admin)"
    pengguna ||--o{ info_penting : "menandai"
    info_kegiatan ||--o{ info_penting : "ditandai"
    pengguna |o--o{ absensi : "mengoreksi (admin)"
    pengguna |o--o{ cuti : "memproses (admin)"
    jadwal_mengajar |o--o{ absensi : "diabsen per tanggal"
    lokasi_absen |o--o{ jadwal_mengajar : "gedung mengajar"
    lokasi_absen |o--o{ absensi : "lokasi absen"

    pengguna {
        INT id_pengguna PK
        VARCHAR nomor_induk UK
        VARCHAR nama_lengkap
        VARCHAR gelar
        VARCHAR email UK
        VARCHAR password
        ENUM role
        VARCHAR jabatan
        ENUM unit
        ENUM status
    }
    token_login {
        INT id_token PK
        INT id_pengguna FK
        CHAR token_hash UK
        DATETIME kedaluwarsa_pada
    }
    info_kegiatan {
        INT id_info PK
        VARCHAR judul
        TEXT isi
        ENUM kategori
        DATE tanggal_kegiatan
        TIME jam_kegiatan
        BOOLEAN hapus_otomatis
        INT dibuat_oleh FK
    }
    info_penting {
        INT id_pengguna PK,FK
        INT id_info PK,FK
    }
    jadwal_mengajar {
        INT id_jadwal PK
        INT id_pengguna FK
        ENUM hari
        TIME jam_mulai
        TIME jam_selesai
        ENUM unit
        VARCHAR kelas
        VARCHAR mata_pelajaran
        INT id_lokasi FK
    }
    absensi {
        INT id_absensi PK
        INT id_pengguna FK
        INT id_jadwal FK
        DATE tanggal
        VARCHAR mata_pelajaran
        TIME jam_mulai
        TIME jam_selesai
        TIME jam_absen
        ENUM status
        SMALLINT menit_terlambat
        INT id_lokasi FK
        INT dikoreksi_oleh FK
    }
    lokasi_absen {
        INT id_lokasi PK
        VARCHAR nama UK
        DECIMAL lat
        DECIMAL lng
        SMALLINT radius
        BOOLEAN aktif
    }
    cuti {
        INT id_cuti PK
        INT id_pengguna FK
        ENUM jenis
        DATE tanggal_mulai
        DATE tanggal_selesai
        ENUM status
        INT diproses_oleh FK
    }
    hari_libur {
        INT id_libur PK
        DATE tanggal UK
        VARCHAR keterangan
    }
    percobaan_login {
        INT id_percobaan PK
        VARCHAR identitas
        VARCHAR alamat_ip
        DATETIME waktu
    }
    pengaturan {
        TINYINT id_pengaturan PK
        SMALLINT toleransi_terlambat
        SMALLINT buka_absen_menit
        TINYINT kuota_cuti_tahunan
    }
```

## Kamus Data

Keterangan: **PK** = Primary Key, **FK** = Foreign Key, **UK** = Unique Key.

### 1. `pengguna` — akun login & biodata Guru/Admin

| Kolom | Tipe | Keterangan |
|---|---|---|
| id_pengguna | INT, PK, auto increment | ID pengguna |
| nomor_induk | VARCHAR(30), UK | Nomor Induk Yayasan (NIY), bisa dipakai login |
| nama_lengkap | VARCHAR(100) | Nama lengkap **tanpa** gelar |
| gelar | VARCHAR(30) | Gelar akademik, mis. `S.Pd.`, `S.Pd., M.Pd.`, `Drs.` (kosong jika tanpa gelar) |
| email | VARCHAR(100), UK | Email, bisa dipakai login |
| no_hp | VARCHAR(20) | Nomor HP/WhatsApp |
| password | VARCHAR(255) | Hash bcrypt (kata sandi asli **tidak** disimpan) |
| role | ENUM('guru','admin') | Hak akses |
| jabatan | VARCHAR(50) | Contoh: Guru Kelas, Wali Kelas |
| unit | ENUM('KB','TK','SD') | Unit tempat mengajar (kosong untuk admin) |
| jenis_kelamin | ENUM('L','P') | Laki-laki / Perempuan |
| tempat_lahir, tanggal_lahir, alamat | VARCHAR / DATE / TEXT | Biodata (diisi sendiri di menu Profil; umur 17–80 tahun, alamat maks. 255 karakter) |
| foto | VARCHAR(255) | Path foto profil di `backend/uploads/profil/` (folder tertutup, diambil lewat `api/profil/foto.php`). Nama file acak, berganti setiap foto diganti |
| notifikasi_aktif | BOOLEAN (TINYINT(1)) | Pengingat absen di Beranda guru (1 = aktif), diatur di menu Pengaturan |
| status | ENUM('aktif','nonaktif') | Akun nonaktif tidak bisa login dan tidak dihitung di Monitoring/Dashboard. Diatur admin di menu **Data Guru** (guru tidak dihapus agar riwayat absen & cuti tetap utuh) |
| dibuat_pada, diubah_pada | DATETIME | Waktu data dibuat/diubah |

### 2. `token_login` — sesi login di setiap perangkat

| Kolom | Tipe | Keterangan |
|---|---|---|
| id_token | INT, PK | ID token |
| id_pengguna | INT, FK → pengguna | Pemilik token |
| token_hash | CHAR(64), UK | Hash SHA-256 dari token di aplikasi |
| perangkat | VARCHAR(100) | Android / Web (ditampilkan di Pengaturan → Perangkat yang login) |
| dibuat_pada | DATETIME | Waktu login |
| kedaluwarsa_pada | DATETIME | Token tidak berlaku setelah waktu ini (default 30 hari) |

### 2b. `percobaan_login` — catatan login yang gagal

Dipakai untuk mengunci sementara akun yang kata sandinya salah 5 kali (15 menit). Tidak berelasi langsung dengan tabel lain karena orang bisa saja mencoba login dengan email yang tidak terdaftar.

| Kolom | Tipe | Keterangan |
|---|---|---|
| id_percobaan | INT, PK | ID catatan |
| identitas | VARCHAR(100) | `akun:<id_pengguna>` jika akunnya ada, atau email/NIY yang dicoba jika tidak terdaftar |
| alamat_ip | VARCHAR(45) | Alamat IP perangkat yang mencoba |
| waktu | DATETIME | Waktu percobaan gagal (catatan > 1 hari dihapus otomatis) |

### 3. `info_kegiatan` — informasi & pengumuman Yayasan

| Kolom | Tipe | Keterangan |
|---|---|---|
| id_info | INT, PK | ID info |
| judul | VARCHAR(150) | Judul kegiatan |
| isi | TEXT | Isi/keterangan |
| kategori | ENUM | Pengumuman, Rapat, Acara, Libur, Lainnya |
| tanggal_kegiatan | DATE | Tanggal kegiatan |
| jam_kegiatan | TIME | Jam mulai kegiatan (kosong/NULL = sepanjang hari). Sejak Sesi 8 |
| lampiran | VARCHAR(255) | Nama file di `backend/uploads/lampiran/` yang bisa diunduh guru (mis. `a1b2c3d4-undangan-rapat.pdf`) |
| status | ENUM('draf','terbit') | Hanya yang `terbit` tampil di aplikasi guru |
| hapus_otomatis | BOOLEAN | 1 (bawaan) = **dihapus otomatis 2 hari setelah kegiatan** (tanggal + jam; tanpa jam dianggap 23.59), beserta file lampiran & tanda bintangnya. 0 = disimpan sampai dihapus admin. Sejak Sesi 8 |
| dibuat_oleh | INT, FK → pengguna | Admin pembuat |
| dibuat_pada | DATETIME | Waktu info diumumkan (ditampilkan di daftar & banner Beranda) |

Index `idx_info_hapus (hapus_otomatis, tanggal_kegiatan)` mempercepat pencarian info yang sudah waktunya dihapus. Penghapusan dijalankan backend setiap kali daftar/detail info atau Dashboard admin dibuka (tidak memakai MySQL Event / cron), sehingga tetap jalan di Laragon, XAMPP, maupun hosting biasa.

### 4. `info_penting` — info yang ditandai bintang oleh guru

| Kolom | Tipe | Keterangan |
|---|---|---|
| id_pengguna | INT, PK, FK → pengguna | Guru |
| id_info | INT, PK, FK → info_kegiatan | Info yang ditandai |
| ditandai_pada | DATETIME | Waktu ditandai |

### 5. `jadwal_mengajar` — jadwal mingguan guru

Tabel ini menyimpan **pola mingguan** (hari + jam), bukan tanggal. Satu baris = satu jam pelajaran yang **berulang setiap minggu**, jadi admin cukup mengisi sekali. Untuk menampilkan jadwal pada tanggal tertentu, aplikasi mencocokkan nama harinya (mis. 12 Oktober 2026 = Senin) lalu mengecek tabel `hari_libur`.

| Kolom | Tipe | Keterangan |
|---|---|---|
| id_jadwal | INT, PK | ID jadwal |
| id_pengguna | INT, FK → pengguna | Guru yang mengajar |
| hari | ENUM('Senin'..'Sabtu') | Hari mengajar |
| jam_mulai, jam_selesai | TIME | Jam pelajaran |
| unit | ENUM('KB','TK','SD') | Unit |
| kelas | VARCHAR(20) | Contoh: 3A, TK A (disimpan huruf besar) |
| mata_pelajaran | VARCHAR(100) | Mata pelajaran / kegiatan |
| id_lokasi | INT, FK → lokasi_absen | Gedung/lokasi tempat mengajar (NULL = belum ditentukan). Hanya informasi untuk guru, tidak membatasi lokasi absen |

Index: `idx_jadwal_guru_hari (id_pengguna, hari)` dan `idx_jadwal_kelas_hari (unit, kelas, hari)` untuk mempercepat pengecekan **jadwal bentrok**. Dua jadwal dianggap bentrok jika harinya sama dan jamnya beririsan (`jam_mulai_lama < jam_selesai_baru` **dan** `jam_selesai_lama > jam_mulai_baru`), baik untuk guru yang sama maupun untuk kelas yang sama.

### 6. `absensi` — absen per mata pelajaran (foto + GPS)

Satu baris = kehadiran guru di **satu jadwal mengajar pada satu tanggal**. Guru dengan 2 mapel di hari itu absen 2 kali (2 baris). Tidak ada jam masuk/pulang per unit: jam masuk mengikuti mapel pertama, dan guru boleh pulang setelah mapel terakhir selesai. Jam absen diisi dari jam **server**. Foto disimpan di `backend/uploads/absen/TAHUN-BULAN/` (folder tertutup, hanya bisa diambil lewat API).

| Kolom | Tipe | Keterangan |
|---|---|---|
| id_absensi | INT, PK | ID absensi |
| id_pengguna | INT, FK → pengguna | Guru |
| id_jadwal | INT, FK → jadwal_mengajar | Jadwal (mapel) yang diabsen; NULL jika jadwalnya sudah dihapus admin. UK bersama `tanggal`: 1 baris per mapel per tanggal |
| tanggal | DATE | Tanggal absen |
| mata_pelajaran, unit, kelas | VARCHAR/ENUM | Salinan data mapel saat absen, agar riwayat tidak berubah walaupun jadwal diubah/dihapus |
| jam_mulai, jam_selesai | TIME | Salinan jam pelajaran saat absen |
| jam_absen | TIME | Jam guru absen (NULL jika ditandai oleh admin tanpa absen) |
| foto | VARCHAR(255) | Foto saat absen |
| lat, lng | DECIMAL(10,7) | Lokasi GPS saat foto diambil |
| id_lokasi | INT, FK → lokasi_absen | Lokasi absen terdekat saat absen (NULL jika belum ada lokasi absen, atau lokasinya sudah dihapus) |
| jarak | INT | Jarak ke lokasi absen terdekat (meter) |
| status | ENUM | hadir, terlambat, izin, sakit, cuti, alpa |
| menit_terlambat | SMALLINT | Lama terlambat dari jam mulai mapel (menit), diisi jika lewat toleransi. Absen setelah `jam_selesai` = **lewat jam pelajaran** (ditandai merah di Monitoring Absensi) |
| keterangan | VARCHAR(255) | Catatan dari admin |
| dikoreksi_oleh | INT, FK → pengguna | Admin yang menandai/mengubah kehadiran |
| dibuat_pada, diubah_pada | DATETIME | Waktu data dibuat/diubah |

Index: `uk_absensi_jadwal_tanggal (id_jadwal, tanggal)`, `idx_absensi_guru_tanggal (id_pengguna, tanggal)` untuk riwayat absen guru, dan `idx_absensi_tanggal (tanggal)` untuk Monitoring Absensi admin.

### 7. `cuti` — pengajuan cuti/izin/sakit

Dipakai mulai Sesi 6. Guru mengajukan, admin menyetujui / menolak. Hanya jenis `cuti` yang memotong kuota tahunan (`pengaturan.kuota_cuti_tahunan`, dihitung per tahun kalender dari `tanggal_mulai`). Pengajuan yang **disetujui** membuat guru tidak perlu absen pada tanggal-tanggal tersebut, dan mapel yang tidak diabsen tercatat cuti/izin/sakit di Monitoring & Riwayat Absen (tanpa menambah baris di tabel `absensi`).

| Kolom | Tipe | Keterangan |
|---|---|---|
| id_cuti | INT, PK | ID pengajuan |
| id_pengguna | INT, FK → pengguna | Guru yang mengajukan |
| jenis | ENUM('cuti','izin','sakit') | Jenis pengajuan |
| tanggal_mulai, tanggal_selesai | DATE | Rentang tanggal (maks. 30 hari) |
| jumlah_hari | SMALLINT | Jumlah hari kerja dalam rentang (Minggu & `hari_libur` tidak dihitung), dihitung server saat diajukan |
| alasan | TEXT | Alasan (10–1000 karakter) |
| lampiran | VARCHAR(255) | Foto lampiran, mis. surat dokter (path di `backend/uploads/cuti/`, bersifat pribadi). Wajib untuk sakit 2 hari kerja atau lebih |
| status | ENUM | menunggu, disetujui, ditolak. Pengajuan yang masih menunggu bisa dibatalkan (dihapus) oleh guru |
| catatan_admin | VARCHAR(255) | Catatan dari admin (wajib jika ditolak) |
| diproses_oleh | INT, FK → pengguna | Admin yang memproses |
| diproses_pada | DATETIME | Waktu diproses |
| dibuat_pada | DATETIME | Waktu diajukan |

### 8. `hari_libur`

| Kolom | Tipe | Keterangan |
|---|---|---|
| id_libur | INT, PK | ID |
| tanggal | DATE, UK | Tanggal libur |
| keterangan | VARCHAR(100) | Contoh: Hari Raya Natal |

### 9. `pengaturan` — pengaturan sistem (1 baris)

| Kolom | Tipe | Keterangan |
|---|---|---|
| id_pengaturan | TINYINT, PK | Selalu 1 |
| nama_yayasan, alamat_yayasan | VARCHAR | Identitas Yayasan |
| toleransi_terlambat | SMALLINT | Menit setelah jam mulai mapel sebelum dianggap terlambat (default 15) |
| buka_absen_menit | SMALLINT | Absen sebuah mapel dibuka sekian menit sebelum jam mulainya (default 30) |
| kuota_cuti_tahunan | TINYINT | Jatah cuti per tahun dalam hari kerja (default 12, diatur admin di Pengaturan Sistem). Izin & sakit tidak memotong kuota |

### 10. `lokasi_absen` — titik-titik lokasi absen (gedung)

Admin bisa menambah banyak lokasi (mis. 3 gedung Yayasan yang terpencar) di menu **Lokasi Absen**. Guru boleh absen jika berada di dalam radius **salah satu** lokasi yang aktif; yang dicatat di `absensi` adalah lokasi terdekat. Jika tabel ini kosong, jarak tidak dicek. Lokasi ini juga dipakai sebagai pilihan **gedung** di jadwal mengajar.

| Kolom | Tipe | Keterangan |
|---|---|---|
| id_lokasi | INT, PK | ID lokasi (urutannya menjadi nomor Lokasi 1, 2, 3, ...) |
| nama | VARCHAR(100), UK | Contoh: Gedung SD |
| lat, lng | DECIMAL(10,7) | Titik koordinat lokasi |
| radius | SMALLINT | Jarak maksimal absen dari titik ini (meter, bawaan 100) |
| aktif | BOOLEAN | Lokasi nonaktif tidak dipakai untuk absen |
| dibuat_pada, diubah_pada | DATETIME | Waktu data dibuat/diubah |

## Riwayat perubahan (migrasi)

| File | Isi |
|---|---|
| `migrasi/2026-10-09_sesi2.sql` | Sesi 2: kolom `pengguna.gelar` (nama bergelar lama dipisah otomatis), tabel `percobaan_login`, 5 info kegiatan contoh + lampiran, alamat Yayasan |
| `migrasi/2026-10-10_sesi3.sql` | Sesi 3: index `idx_jadwal_kelas_hari`, 2 akun guru demo, jadwal mengajar contoh (hanya untuk akun demo yang belum punya jadwal). Aman dijalankan ulang |
| `migrasi/2026-11-09_sesi4.sql` | Sesi 4: tabel `jam_kerja_unit` (jam lama di `pengaturan` dipindahkan lalu kolomnya dihapus), kolom `absensi.menit_pulang_awal`, `jarak_masuk`, `jarak_pulang`. Aman dijalankan ulang |
| `migrasi/2026-11-16_sesi4b.sql` | Sesi 4b: tabel `lokasi_absen` (banyak lokasi), kolom `absensi.id_lokasi_masuk` & `id_lokasi_pulang`; titik lokasi lama di `pengaturan` dipindahkan menjadi "Lokasi Utama" lalu kolomnya dihapus. Aman dijalankan ulang |
| `migrasi/2026-11-23_sesi4c.sql` | Sesi 4c: absen **per mata pelajaran**. Tabel `absensi` lama (masuk/pulang harian) diganti nama menjadi `absensi_lama` dan dibuat tabel `absensi` baru; kolom `jadwal_mengajar.id_lokasi` (gedung) dan `pengaturan.buka_absen_menit`; tabel `jam_kerja_unit` dihapus. Jalankan setelah migrasi Sesi 4b. Aman dijalankan ulang |
| `migrasi/2026-11-29_sesi8.sql` | Sesi 8: kolom `info_kegiatan.jam_kegiatan` dan `info_kegiatan.hapus_otomatis` (bawaan 1) + index `idx_info_hapus`. Info lama yang kegiatannya sudah lewat lebih dari 2 hari akan terhapus saat aplikasi dibuka berikutnya. Jalankan setelah migrasi Sesi 4c. Aman dijalankan ulang |

File migrasi hanya untuk database lama yang datanya ingin dipertahankan. Untuk instalasi baru cukup import `db_kepegawaian_guru.sql`.

Sesi 9 (Laporan PDF/Excel) **tidak mengubah struktur database**: laporan dihitung dari tabel `jadwal_mengajar`, `absensi`, `hari_libur`, `cuti`, `pengguna`, dan `pengaturan` (nama & alamat Yayasan untuk kop laporan diambil dari `pengaturan.nama_yayasan` dan `pengaturan.alamat_yayasan`).

Menu **Data Guru** (Sesi 8) memakai tabel `pengguna` yang sudah ada: guru yang ditambahkan admin langsung `aktif`, menonaktifkan akun menghapus semua baris `token_login` guru itu, dan reset kata sandi juga menghapus token serta catatan `percobaan_login` (`akun:<id>` dan `ubah_sandi:<id>`) agar guru bisa langsung login.

Sesi 7 (Profil & Pengaturan) juga tidak mengubah struktur database: kolom profil di tabel `pengguna` sudah ada sejak Sesi 1. Gagal memasukkan kata sandi lama saat ubah kata sandi dicatat di tabel `percobaan_login` dengan identitas `ubah_sandi:<id_pengguna>`.

Sesi 6 (Cuti / Izin) juga tidak mengubah struktur database: tabel `cuti` dan kolom `pengaturan.kuota_cuti_tahunan` sudah disiapkan sejak Sesi 1.

Sesi 5 (Riwayat Absen) tidak mengubah struktur database: riwayat dibaca dari tabel `absensi`, `jadwal_mengajar` (kolom `dibuat_pada` menentukan sejak kapan sebuah jadwal dihitung), `hari_libur`, dan `cuti` (yang berstatus `disetujui`).

## Data contoh (untuk demo / presentasi)

| File | Isi |
|---|---|
| `contoh/riwayat_absen_contoh.sql` | Riwayat absen 36 hari terakhir (sampai kemarin) untuk akun guru demo `@contoh.test`: hadir, terlambat, lewat jam pelajaran, sakit & izin (ditandai admin), sebagian mapel, dan hari tanpa absen. Jadwal akun demo dianggap sudah ada sejak 36 hari lalu. Aman dijalankan ulang; akun lain tidak disentuh. **Jangan** dipakai di database berisi data asli. |

## Akun demo

| Role | Login (Email / NIY) | Kata sandi |
|---|---|---|
| Admin | `admin@contoh.test` / `ADM001` | `admin123` |
| Guru (SD) | `guru@contoh.test` / `12345678910` | `guru123` |
| Guru (TK) | `siti@contoh.test` / `12345678911` | `guru123` |
| Guru (SD) | `ahmad@contoh.test` / `12345678912` | `guru123` |

Ganti kata sandi akun demo sebelum aplikasi dipakai sungguhan.
