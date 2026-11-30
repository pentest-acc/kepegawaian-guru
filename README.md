# Sistem Informasi Kepegawaian Guru
### Yayasan Tiara Harapan Jaya (KB / TK / SD)

Aplikasi kepegawaian guru berbasis **Flutter** (bisa dijalankan di **Android** dan **web/Chrome**) dengan backend **PHP + MySQL** yang dijalankan memakai **Laragon** (XAMPP juga bisa), atau memakai **Docker** agar versinya sama persis di setiap laptop.
Proyek tugas kelompok mata kuliah Manajemen Proyek Perangkat Lunak (MPPL), Universitas Bina Sarana Informatika.

---

## Progres pengembangan

Dikerjakan bertahap, mulai dari dasar seperti programmer pada umumnya.

| Sesi | Isi | Status |
|---|---|---|
| **1** | Fondasi proyek, rancangan database lengkap, API login/register, animasi splash & loading, Login, Register, Beranda Guru | ✅ Selesai |
| **2** | Info Kegiatan (daftar, cari, tandai penting, detail, unduh lampiran), banner info bergulir otomatis di Beranda, logo & foto Yayasan, nama + gelar terpisah, pengamanan login | ✅ Selesai |
| **3** | Jadwal Mengajar dengan **sistem jadwal mingguan** (guru: tab Senin–Jumat + pindah minggu; admin: atur jadwal per guru + cek bentrok), **Docker** | ✅ Selesai |
| **4** | **Absen per mata pelajaran** dengan kamera langsung + lokasi GPS saat foto diambil, **banyak lokasi absen** (lokasi terdekat terlihat oleh guru), gedung di jadwal mengajar; admin **Monitoring Absensi** (tanda warna & ubah kehadiran), **Lokasi Absen**, **Pengaturan Sistem** | ✅ Selesai |
| **5** | **Riwayat Absen**: kalender setiap bulan dalam satu tahun ajaran (Semester Ganjil–Genap), hijau = hadir, merah = izin/sakit/cuti, detail absen per tanggal, rekap bulan & jam mengajar | ✅ Selesai |
| **6** | **Cuti / Izin / Sakit**: pengajuan dengan pratinjau hari kerja & mapel yang ditinggalkan, kuota cuti tahunan, lampiran foto surat dokter, status; admin **Persetujuan Cuti** & **Riwayat Absen Guru** | ✅ Selesai |
| **7** | **Profil** (data pribadi & kontak, foto profil dari kamera/galeri, kelengkapan profil) & **Pengaturan** (ubah kata sandi, perangkat yang login, pengingat absen di Beranda, tentang aplikasi, keluar) — untuk guru & admin | ✅ Selesai |
| **8** | **Halaman Admin**: Dashboard baru (kehadiran hari ini, mapel yang belum diabsen, guru cuti, menu), **Data Guru** (tambah/ubah, aktif/nonaktifkan, reset kata sandi, rekap kehadiran), **Kelola Info Kegiatan** (tambah/ubah/hapus, jam kegiatan, lampiran file, draf, **hapus otomatis 2 hari setelah kegiatan**) | ✅ Selesai |
| **9** | **Laporan PDF/Excel** (admin): rekap kehadiran guru & laporan cuti/izin/sakit per bulan atau per semester, bisa disaring per unit; PDF siap cetak (kop + logo Yayasan, tanda tangan) dan Excel (rekap + rincian). **Logo Yayasan Tiara Harapan Jaya** yang benar | ✅ Selesai |

### Yang baru di Sesi 9

- **Laporan** (menu **Laporan** di Dashboard Admin) — pilih:
  1. **Jenis**: **Kehadiran Guru** atau **Cuti, Izin & Sakit**.
  2. **Periode**: **Per Bulan** atau **Per Semester** (Ganjil = Juli–Desember, Genap = Januari–Juni), geser dengan tombol **‹ ›**.
  3. **Unit**: Semua, KB, TK, atau SD.
  4. Pratinjau langsung tampil di layar, lalu tekan **Unduh PDF** atau **Unduh Excel**.
- **Laporan Kehadiran Guru**: per guru — hari mengajar, mapel wajib, hadir, terlambat, izin, sakit, cuti, tidak hadir, jam mengajar, dan **persentase kehadiran**, beserta baris total. Perhitungannya **sama persis** dengan kalender Riwayat Absen (izin/sakit/cuti yang disetujui tidak mengurangi persentase).
  - **PDF** (A4 mendatar, siap cetak): kop surat dengan **logo Yayasan**, judul, periode, kotak ringkasan, tabel per guru, keterangan, dan kolom **tanda tangan** (Kepala Sekolah & admin pembuat).
  - **Excel (.xlsx)**: lembar **Rekap Kehadiran** + **Detail Absensi** (setiap mapel per tanggal: jam absen, status, menit terlambat, lokasi). Angka tersimpan sebagai angka, jadi bisa langsung dijumlah/diurutkan/dibuat grafik.
- **Laporan Cuti, Izin & Sakit**: ringkasan per guru (hari cuti/izin/sakit yang **disetujui** di dalam periode + kuota cuti tahunan) dan daftar semua pengajuan (status, diproses oleh, catatan admin).
  - Kolom **Ditandai Admin\***: hari ketika admin menandai izin/sakit/cuti di **Monitoring Absensi** padahal guru **tidak punya pengajuan yang disetujui** pada tanggal itu, beserta rinciannya (bagian C di PDF, lembar *Ditandai Admin* di Excel). Angka ini hanya informasi untuk ditindaklanjuti (mis. meminta pengajuan susulan / surat dokter): **tidak memotong kuota** dan **tidak dihitung sebagai hari resmi**. Tanggal yang sudah punya pengajuan disetujui tidak dihitung lagi, jadi tidak ada hitungan ganda.
  - Tanda dari admin per mapel tetap tercatat juga di laporan **Kehadiran Guru** (kolom Izin/Sakit/Cuti per mapel).
- File tersimpan dengan nama otomatis, mis. `laporan-kehadiran-guru_2026-11_semua-unit.pdf`.
  - Di **Chrome (laptop/HP)** file langsung masuk ke folder **Unduhan (Downloads)**.
  - Di **aplikasi Android** muncul menu **bagikan**: pilih *Simpan ke File/Drive*, atau kirim lewat WhatsApp/email.
- Contoh hasilnya ada di folder [`docs/contoh-laporan`](docs/contoh-laporan), dan screenshot semua halaman (versi terbaru) di [`docs/screenshot`](docs/screenshot).
- **Logo** diganti dengan logo **Yayasan Tiara Harapan Jaya** yang benar (splash, login, Beranda, laporan PDF, ikon aplikasi Android & web).
- Sesi 9 **tidak mengubah database**. Ada paket baru `pdf`, `excel`, `share_plus`, dan `web`, jadi `flutter pub get` wajib dijalankan lalu aplikasi di-**stop** dan dijalankan ulang.

### Yang baru di Sesi 8

- **Dashboard Admin baru** — halaman pertama setelah admin login.
  1. **Kehadiran Hari Ini**: berapa mapel yang sudah diabsen dari seluruh mapel hari ini, beserta jumlah *tepat waktu*, *terlambat*, *izin/sakit*, *belum absen*, *sedang berlangsung*, dan *belum mulai*. Ketuk untuk membuka **Monitoring Absensi**.
  2. **Selesai tapi belum diabsen**: daftar mapel yang jam pelajarannya sudah lewat tetapi gurunya belum absen.
  3. **Cuti / izin / sakit hari ini**: guru yang pengajuannya disetujui untuk hari ini.
  4. **Menu Admin** berbentuk kotak: Data Guru, Kelola Info, Jadwal Mengajar, Monitoring Absensi, Riwayat Absen Guru, Persetujuan Cuti (dengan angka "menunggu"), Lokasi Absen, Pengaturan Sistem, dan Laporan (*segera*). Tarik layar ke bawah untuk memuat ulang.
- **Kelola Info Kegiatan** (Informasi Akademik) — admin sekarang bisa **menambah, mengubah, dan menghapus** info yang tampil di Beranda & menu Info Kegiatan guru.
  - Isian: judul, kategori (Pengumuman / Rapat / Acara / Libur / Lainnya), **tanggal & jam kegiatan** (jam boleh dikosongkan = sepanjang hari), isi, dan **lampiran file** (PDF, Word, Excel, PowerPoint, atau gambar, maks. 10 MB).
  - **Draf**: info bisa disimpan dulu tanpa tampil di aplikasi guru, lalu diterbitkan nanti.
  - **Hapus otomatis 2 hari setelah kegiatan** (agar info lama tidak menumpuk dan tidak membebani database). Contoh: rapat **1 November pukul 08.00** otomatis terhapus **3 November pukul 08.00**, beserta file lampirannya. Info tanpa jam dianggap berlangsung sampai pukul **23.59**. Waktu hapusnya terlihat di setiap info ("Terhapus otomatis …") dan di form ("Akan terhapus otomatis …"). Untuk info yang ingin disimpan lebih lama, matikan sakelar **Hapus otomatis** pada info tersebut.
  - Penghapusan berjalan sendiri setiap kali daftar/detail info dibuka (tidak perlu Task Scheduler/cron). Guru juga melihat **jam kegiatan** di detail info.
- **Data Guru**
  - Daftar semua guru dengan foto, unit, jabatan, dan jumlah jam pelajaran per minggu. Bisa dicari (nama/NIY/email) dan disaring per status (aktif/nonaktif) dan unit (KB/TK/SD).
  - **Tambah Guru**: admin mengisi data kepegawaian & kontak; kata sandi awal boleh dikosongkan agar **dibuat otomatis**, lalu ditampilkan sekali untuk diberikan ke guru (ada tombol **Salin**). Guru tetap bisa mendaftar sendiri lewat halaman Daftar.
  - **Detail Guru**: rekap kehadiran bulan ini (diabsen, terlambat, tidak absen, hari izin + persentase), data kepegawaian & kontak, dan tombol **Jadwal Mengajar**, **Riwayat Absen**, **Reset Kata Sandi** (jika guru lupa sandi), serta **Nonaktifkan Akun** / **Aktifkan Kembali**. Guru yang dinonaktifkan langsung keluar dari semua perangkat, tidak bisa login, dan tidak muncul di Monitoring — riwayat absen & cutinya tetap tersimpan (guru tidak dihapus).
- Laporan **PDF/Excel** dikerjakan di **Sesi 9**.
- Sesi 8 **mengubah database** (kolom `jam_kegiatan` & `hapus_otomatis` di tabel `info_kegiatan`) dan menambah paket `file_picker` — lihat [Pembaruan database Sesi 8](#pembaruan-database-sesi-8--kelola-info-wajib-cukup-sekali).

### Yang baru di Sesi 7

- **Profil** — menu **Profil** di Beranda, atau ketuk foto/avatar di Beranda. Admin membukanya lewat ikon akun di kanan atas Dashboard.
  1. **Foto profil**: ketuk foto atau ikon kamera, lalu pilih **Ambil foto dengan kamera**, **Pilih dari galeri**, atau **Hapus foto**. Foto langsung tampil di Beranda/Dashboard. Selama belum ada foto, yang tampil adalah inisial nama.
  2. Data **Kepegawaian** (NIY, jabatan, unit, status akun) hanya bisa dilihat, karena diatur admin.
  3. Data **Pribadi** (jenis kelamin, tempat & tanggal lahir, alamat) dan **Kontak** (email, nomor HP).
  4. Kartu **"Profil X% lengkap"** menunjukkan data yang belum diisi, dengan tombol **Lengkapi**.
  5. **Ubah Profil**: nama (tanpa gelar), gelar, jenis kelamin, tempat lahir, tanggal lahir, alamat, email, dan nomor HP. Aturannya sama seperti saat daftar akun (email tidak boleh sama dengan akun lain).
- **Pengaturan** — menu **Pengaturan** di Beranda, atau ikon roda gigi di halaman Profil.
  - **Ubah kata sandi**: wajib memasukkan kata sandi lama. Ada pilihan untuk sekaligus **mengeluarkan akun dari perangkat lain**. Salah memasukkan kata sandi lama 5 kali membuat fitur ini dikunci 15 menit.
  - **Perangkat yang login**: daftar HP/browser yang sedang login (Android / Web), kapan login, dan sampai kapan berlaku. Perangkat lain bisa **dikeluarkan** satu per satu atau sekaligus.
  - **Pengingat absen di Beranda** (khusus guru, bisa dimatikan): kartu di Beranda yang menunjukkan **"Saatnya absen"** untuk mapel yang bisa diabsen sekarang (dengan tombol **Absen**), **"Absen berikutnya"** beserta jam bukanya, atau **"Absen hari ini selesai"**. Kartu tidak muncul saat libur, cuti, atau tidak ada jadwal.
  - **Tentang aplikasi**: versi aplikasi, fitur, dan alamat server yang dipakai (berguna untuk mengecek pengaturan IP Laragon).
  - **Keluar**.
- Foto profil bersifat pribadi: disimpan di `backend/uploads/profil` (tidak bisa dibuka langsung dan tidak ikut di-commit) dan hanya bisa diambil oleh pengguna yang sudah login.
- Sesi 7 **tidak mengubah struktur database**: semua kolom profil (`foto`, `tempat_lahir`, `tanggal_lahir`, `alamat`, `notifikasi_aktif`) sudah ada di tabel `pengguna` sejak Sesi 1.

### Yang baru di Sesi 6

- **Cuti / Izin (guru)** — menu **Cuti / Izin** di Beranda.
  1. Kartu **Kuota Cuti** tahun ini: sisa, terpakai (sudah disetujui), dan yang masih menunggu persetujuan.
  2. Daftar pengajuan dengan status **Menunggu** (kuning), **Disetujui** (hijau), **Ditolak** (merah) + catatan dari admin. Bisa disaring per status. Ketuk untuk melihat detail & lampiran. Pengajuan yang masih menunggu bisa **dibatalkan**.
  3. Tombol **Ajukan** → pilih jenis (**Cuti / Izin / Sakit**), tanggal mulai & sampai, lalu aplikasi langsung menghitung **jumlah hari kerja** (Minggu & hari libur tidak dihitung), **mapel yang ditinggalkan** per tanggal, dan **sisa kuota** jika disetujui. Isi alasan, dan lampirkan **foto** (dari kamera atau galeri) bila perlu.
- **Aturan pengajuan** (dicek di server):
  - **Cuti** memotong kuota tahunan (bawaan 12 hari kerja, bisa diubah admin) dan hanya untuk hari ini atau tanggal mendatang.
  - **Izin** dan **sakit** tidak memotong kuota dan boleh diajukan menyusul paling lambat 7 hari.
  - **Sakit 2 hari atau lebih** wajib melampirkan foto surat dokter.
  - Satu pengajuan paling lama 30 hari dan tidak boleh bertumpuk dengan pengajuan lain.
- **Setelah disetujui admin**: di halaman **Absen** guru muncul keterangan "tidak perlu absen" (absen hari itu ditolak). Di **Riwayat Absen**, tanggalnya berwarna merah. Di **Monitoring Absensi**, mapelnya tertulis "Cuti/Izin/Sakit (disetujui)".
- **Persetujuan Cuti (admin)**: di Dashboard Admin terlihat jumlah pengajuan yang menunggu. Daftar pengajuan bisa disaring (Menunggu / Disetujui / Ditolak / Semua) dan dicari per guru. Halaman detail menampilkan alasan, **foto lampiran** (ketuk untuk memperbesar), **kuota cuti** guru, dan **mapel yang ditinggalkan** per tanggal (untuk mencari guru pengganti). Lalu admin memilih **Setujui** atau **Tolak** (wajib menulis alasan penolakan).
- **Riwayat Absen Guru (admin)**: kalender riwayat absen setiap guru. Dibuka dari menu **Riwayat Absen Guru** (pilih guru), dari ikon riwayat di setiap guru pada **Monitoring Absensi**, atau dari detail pengajuan cuti.
- **Pengaturan Sistem**: tambahan **Kuota cuti per tahun**.
- Lampiran cuti bersifat pribadi: disimpan di `backend/uploads/cuti` (tidak bisa dibuka langsung dan tidak ikut di-commit), hanya bisa dilihat guru pemilik & admin.
- Sesi 6 **tidak mengubah struktur database**: tabel `cuti` dan kolom `pengaturan.kuota_cuti_tahunan` sudah ada sejak Sesi 1. Ada paket baru `image_picker`, jadi jalankan `flutter pub get`.

### Yang baru di Sesi 5

- **Riwayat Absen (guru)** — dibuka dari menu **Riwayat Absen** di Beranda, atau ikon riwayat di kanan atas halaman Absen.
  1. **Tahun ajaran**: pilih bulan dari **Semester Ganjil** (Juli–Desember) atau **Semester Genap** (Januari–Juni). Bisa juga dengan tombol **‹ ›** atau menggeser kalender ke kiri/kanan. Tahun ajaran sebelumnya bisa dipilih lewat **Ganti** jika guru sudah punya riwayat di tahun itu.
  2. **Kalender bulanan** (Minggu di kolom pertama, tanggal merah = Minggu/libur). Warna tanggal:
     - **hijau** = semua mapel hari itu diabsen,
     - **merah** = izin / sakit / cuti,
     - **kuning** = hanya sebagian mapel yang diabsen,
     - **abu-abu** = tidak absen sama sekali.

     Angka kecil seperti **2/3** berarti 2 dari 3 mapel diabsen. Titik oranye menandai ada mapel yang terlambat. Hari ini dilingkari biru.
  3. **Ketuk tanggal** untuk melihat detail setiap mapel: jam absen, terlambat berapa menit, lewat jam pelajaran, lokasi absen, catatan admin, atau nama hari liburnya.
  4. **Rekap bulan**: jumlah hari hadir / hadir sebagian / izin-sakit-cuti / tidak absen, jumlah mapel diabsen, berapa kali terlambat, dan **jam mengajar** (total jam mapel yang diabsen).
- Mapel dihitung mulai tanggal jadwalnya dibuat admin, jadi jadwal baru tidak membuat hari-hari sebelumnya terlihat "tidak absen". Cuti/izin/sakit yang sudah **disetujui** admin otomatis berwarna merah.
- **Data contoh** untuk presentasi: `database/contoh/riwayat_absen_contoh.sql` mengisi riwayat absen 36 hari terakhir untuk akun guru demo (lihat bagian *Mencoba Riwayat Absen*).
- Sesi 5 **tidak mengubah struktur database**.

### Yang baru di Sesi 4

- **Absen per mata pelajaran (guru).** Tidak ada lagi jam masuk/pulang per unit KB/TK/SD. Setiap mapel di jadwal mengajar hari itu = **satu kali absen** (2 mapel = 2 kali absen). Jam masuk mengikuti mapel pertama, dan guru **boleh pulang setelah mapel terakhir selesai**.
  1. Menu **Absen** menampilkan ringkasan hari ini (jumlah mapel yang sudah diabsen, jam masuk, jam boleh pulang) dan **daftar mapel hari ini** lengkap dengan kelas, gedung, dan status berwarna.
  2. Tombol **Absen** muncul di mapel yang sudah dibuka (bawaan **30 menit sebelum** jam mulai) → kamera langsung terbuka **di dalam aplikasi** (tidak bisa dari galeri), lokasi absen terdekat tampil di atas kamera, dan posisi GPS saat foto diambil ikut disimpan.
  3. Setelah foto: perkiraan status (**Tepat waktu** / **Terlambat X menit** / **Lewat jam pelajaran**), lokasi terdekat + jarak ke semua lokasi absen, lalu **Kirim Absen**. Jika guru berada di gedung lain dari jadwalnya, muncul pemberitahuan (absen tetap bisa dikirim).
  4. **Terlambat tetap bisa absen**, bahkan setelah jam pelajarannya selesai. Status dicatat **terlambat** (menit dihitung dari jam mulai) dan diberi tanda khusus di Monitoring Absensi.
- **Monitoring Absensi (admin)**: pilih tanggal, lalu terlihat setiap guru dan setiap mapelnya dengan **warna**: hijau = hadir tepat waktu, kuning = terlambat, merah = lewat jam pelajaran / belum absen padahal mapel sudah selesai, biru = izin/sakit/cuti, merah tua = alpa. Ketuk sebuah mapel untuk melihat foto & lokasi absen, atau **mengubah tanda kehadiran** (mis. guru lupa absen → tandai *Hadir* + catatan). Tanda dari admin terlihat juga di aplikasi guru ("diisi admin").
- **Gedung di jadwal mengajar**: admin memilih gedung/lokasi di setiap jadwal, sehingga guru tahu harus mengajar di gedung mana (tampil di Jadwal Mengajar & Absen). Guru tetap boleh absen di gedung mana pun yang terdaftar.
- **Lokasi Absen (admin)**: tambah lokasi sebanyak yang dibutuhkan (mis. 3 gedung Yayasan yang terpencar, maks. 20), masing-masing dengan nama, titik koordinat, dan radiusnya sendiri. Titik bisa diisi dengan *Gunakan lokasi saya sekarang* saat berada di gedung tersebut, atau dengan menempel koordinat dari Google Maps. Lokasi bisa diganti namanya, dinonaktifkan sementara, atau dihapus.
- **Pengaturan Sistem (admin)**: **absen dibuka sebelum mapel** (menit) dan **toleransi terlambat** (menit).
- **Aturan dihitung di server**: jam absen memakai jam server (tidak bisa diakali dengan mengubah jam HP), hari Minggu & hari libur tidak ada absen, aplikasi **Fake GPS** ditolak, dan foto absen bersifat pribadi (hanya guru pemilik & admin).
- Kotak "Akun demo (mode debug)" di halaman login dihapus.

### Yang baru di Sesi 3

- **Sistem jadwal mingguan.** Admin cukup mengatur jadwal **sekali** untuk setiap guru (hari, jam, unit, kelas, mata pelajaran). Jadwal itu otomatis **berulang setiap minggu**, seperti jadwal pelajaran di sekolah atau KRS di kampus. Jika ada perubahan, admin cukup mengubah jadwalnya dan perubahan berlaku untuk minggu-minggu berikutnya.
- **Jadwal Mengajar (guru)** sesuai desain: tab hari **Senin–Jumat** (tab **Sabtu** muncul jika guru punya jadwal Sabtu), kartu biru tua berisi daftar jam pelajaran, keterangan **Sedang berlangsung**/**Selesai** untuk hari ini, total jam mengajar per hari, serta tombol **‹ ›** untuk melihat jadwal minggu lalu/minggu depan. Tanggal yang ditetapkan sebagai **hari libur** ditandai otomatis.
- **Kelola Jadwal Mengajar (admin)**: login sebagai admin → **Kelola Jadwal Mengajar** → pilih guru → tambah/ubah/hapus jadwal per hari.
- **Cek jadwal bentrok otomatis**: sistem menolak jadwal jika guru yang sama sudah mengajar di jam itu, atau kelas yang sama sudah diajar guru lain di jam itu, lengkap dengan pesan penjelasannya.
- **Docker** (opsional): backend PHP, MySQL, dan phpMyAdmin bisa dijalankan dengan satu perintah dan versinya sama di setiap laptop. Lihat [bagian 8](#8-alternatif-menjalankan-backend-dengan-docker-opsional).
- Teks bawaan aplikasi (pemilih jam, tombol OK/Batal) kini berbahasa Indonesia.
- 2 akun guru demo baru (Siti Rahmawati & Ahmad Fauzi) beserta jadwal contohnya.

### Yang baru di Sesi 2

- **Info Kegiatan** (menu pertama di Beranda) sesuai desain: kolom pencarian, kartu info berisi tanggal dibuat & judul, **bintang** untuk menandai info penting, tombol **Penting** di kanan atas untuk menampilkan info yang ditandai saja, tombol **unduh** untuk info yang punya lampiran (contoh: PDF jadwal pengambilan raport), dan halaman **detail** info.
- **Banner Informasi Akademik** di Beranda kini berisi 5 info terbaru yang **bergulir otomatis ke atas setiap 5 detik** (bisa juga digeser manual). Setiap info menampilkan kategori dan tanggal dibuat; ketuk untuk membuka detailnya.
- **Logo Yayasan** menggantikan ikon toga (splash, login, Beranda, ikon aplikasi Android & web).
- **Foto bersama Yayasan** menjadi latar header halaman Login (filter navy) dan Beranda (memudar ke putih).
- Label unit (KB/TK/SD) di kartu hijau Beranda dihapus.
- Form register: **Nama Lengkap** dan **Gelar** (dropdown) dipisah. Nama tampil otomatis dengan gelar, mis. *Siti Aminah, S.Pd.* atau *Drs. Budi Santoso*.
- **Pengamanan login**: setelah 5 kali salah kata sandi, akun dikunci sementara 15 menit (berlaku untuk login lewat email maupun NIY).

### Yang sudah bisa dicoba (Sesi 1)

- **Splash screen** dengan animasi logo + animasi loading titik memantul, sekaligus cek otomatis apakah masih login.
- **Login** memakai email **atau** Nomor Induk Yayasan (NIY), tombol lihat/sembunyikan kata sandi, overlay loading.
- **Register** akun guru dengan validasi lengkap (nama, NIY, email, no. HP, unit, jenis kelamin, kata sandi).
- **Beranda Guru** sesuai desain: header foto sekolah + logo, foto profil, kartu identitas hijau (Nama, NIY, Jabatan), banner Informasi Akademik, dan 7 menu.
- **Logout**, dan sesi tetap tersimpan (tidak perlu login ulang setiap membuka aplikasi).
- Login sebagai **admin** masuk ke halaman Dashboard Admin sementara.
- Menu yang belum dibuat membuka halaman "Sedang dalam tahap pengembangan".

---

## Struktur folder

```
kepegawaian-guru/
├── aplikasi/     -> aplikasi Flutter (Android + Web)
│   ├── lib/
│   │   ├── config/     (alamat API, warna, tema, daftar halaman)
│   │   ├── models/     (bentuk data, mis. Pengguna)
│   │   ├── services/   (komunikasi ke API & penyimpanan sesi)
│   │   ├── screens/    (halaman per bagian: auth, guru, admin (dashboard, data guru, kelola info, ...), akun = profil & pengaturan)
│   │   ├── widgets/    (komponen yang dipakai ulang: tombol, input, loading)
│   │   └── utils/      (validasi form, pesan snackbar, tanggal & tahun ajaran)
│   ├── assets/   (font Poppins & gambar)
│   └── test/     (unit test & widget test)
├── backend/      -> API PHP (lihat backend/README.md)
├── database/     -> file SQL + ERD & Kamus Data (lihat database/README.md)
├── docker/       -> resep Docker (backend PHP & aplikasi web)
├── docs/         -> gambar panduan, screenshot semua halaman (docs/screenshot), contoh laporan PDF & Excel (docs/contoh-laporan)
├── docker-compose.yml -> daftar layanan Docker (backend, MySQL, phpMyAdmin)
└── .vscode/      -> konfigurasi tombol Run (F5) di VS Code
```

---

## 1. Persiapan (cukup sekali)

Pasang aplikasi berikut di laptop (Windows):

1. **Laragon** (berisi Apache + MySQL + PHP + phpMyAdmin) — <https://laragon.org/download>
2. **Git** — <https://git-scm.com/download/win>
3. **Flutter SDK** versi **3.41 atau lebih baru** (disarankan versi stable terbaru) — ikuti panduan <https://docs.flutter.dev/get-started/install/windows>
4. **Android Studio** — dibutuhkan untuk Android SDK (agar bisa menjalankan di HP).
5. **VS Code** + ekstensi **Flutter** dan **Dart** (VS Code akan menyarankannya otomatis saat folder proyek dibuka).

Cek instalasi Flutter di terminal VS Code (`Ctrl + ~`):

```bash
flutter --version
flutter doctor
```

Pastikan `flutter doctor` tidak menunjukkan tanda ❌ pada bagian Flutter, Android toolchain, dan Chrome.

> **Pengaturan Laragon yang dipakai proyek ini** (semuanya bawaan Laragon, tidak perlu diubah):
> web server **Apache**, MySQL port **3306**, user **root** tanpa kata sandi.
> Jika kamu pernah memberi kata sandi pada user root MySQL, isi kata sandinya di `backend/config/database.php`.

---

## 2. Mengambil proyek dari GitHub (pertama kali)

Proyek diletakkan di folder `www` milik Laragon supaya backend PHP langsung bisa diakses Apache.
Buka VS Code → **Terminal → New Terminal**, lalu jalankan:

```bash
cd C:\laragon\www
git clone https://github.com/pentest-acc/kepegawaian-guru.git
cd kepegawaian-guru
code .
```

> - Jika diminta login GitHub, login dengan akun pemilik repository.
> - `code .` membuka folder proyek di VS Code (atau buka manual: **File → Open Folder** → `C:\laragon\www\kepegawaian-guru`).
> - Lokasi folder `www` bisa dicek lewat tombol **Root** di Laragon. Jika Laragon dipasang di drive lain (mis. `D:\laragon`), sesuaikan perintah `cd`-nya.

Lalu unduh paket-paket Flutter:

```bash
cd aplikasi
flutter pub get
```

## 3. Menyalakan Laragon & menyiapkan database

1. Buka **Laragon**, klik **Start All** (Apache dan MySQL menyala).
   Jika Windows menampilkan peringatan Firewall untuk Apache/httpd, centang **Private networks** lalu klik **Allow access** (dibutuhkan agar HP bisa terhubung).
2. Import database, pilih salah satu cara:

   **Cara A — phpMyAdmin (lewat tombol Database di Laragon)**

   File SQL proyek ini **sudah berisi perintah untuk membuat database-nya sendiri**, jadi kamu **tidak perlu** membuat database baru dulu dan **tidak perlu** memilih database apa pun di panel kiri.

   1. Di Laragon klik tombol **Database**. Browser akan membuka phpMyAdmin.
      Jika muncul halaman login, isi **Username** `root`, **kosongkan Password**, lalu klik **Log in** (atau **Go**).

      ![Login phpMyAdmin](docs/gambar/import-1-login.png)

   2. Di deretan menu atas, klik tab **Import** (jika phpMyAdmin berbahasa Indonesia: **Impor**).

      ![Tab Import](docs/gambar/import-2-tab-import.png)

   3. Pada bagian **File to import**, klik **Choose File** (atau **Browse** / **Pilih File**), lalu buka file
      `C:\laragon\www\kepegawaian-guru\database\db_kepegawaian_guru.sql`.
      Pengaturan lain (Character set `utf-8`, Format `SQL`) biarkan apa adanya.

      ![Pilih file SQL](docs/gambar/import-3-pilih-file.png)

   4. Gulir ke paling bawah, klik tombol **Import** (atau **Go** / **Kirim**).

      ![Klik Import](docs/gambar/import-4-klik-import.png)

   5. Jika berhasil, muncul kotak hijau **"Import has been successfully finished, … queries executed"** (jumlahnya bisa berbeda dengan gambar) dan database `db_kepegawaian_guru` muncul di panel kiri (klik untuk melihat 11 tabelnya).

      ![Import berhasil](docs/gambar/import-5-berhasil.png)

   > **Cara cadangan** jika tombol Choose File bermasalah: buka file `database/db_kepegawaian_guru.sql` di VS Code → tekan `Ctrl + A` lalu `Ctrl + C` → di phpMyAdmin klik tab **SQL** → klik kotak teksnya, tekan `Ctrl + V` → klik **Go** (pojok kanan bawah). Hasilnya beberapa kotak hijau, dan `db_kepegawaian_guru` muncul di panel kiri setelah halaman di-refresh (`F5`).
   >
   > Laragon versi lama membuka **HeidiSQL** (bukan phpMyAdmin) saat tombol Database diklik. Di HeidiSQL: klik **Open** → menu **File → Run SQL file...** → pilih file SQL di atas → tekan **F5** untuk refresh.

   **Cara B — Terminal Laragon**
   Di Laragon klik tombol **Terminal**, lalu ketik:

   ```bash
   cd C:\laragon\www\kepegawaian-guru
   mysql -u root -e "source database/db_kepegawaian_guru.sql"
   ```

   > Perintah `mysql` bisa juga dipakai di terminal VS Code setelah mengaktifkan
   > **Menu Laragon → Tools → Path → Add Laragon to Path**, lalu tutup & buka lagi VS Code.

3. Cek backend: buka <http://localhost/kepegawaian-guru/backend/api/> di browser. Jika tampil tulisan seperti ini, backend sudah siap:

   ```json
   {"sukses":true,"pesan":"API Kepegawaian Guru berjalan dengan baik.", ...}
   ```

   (Laragon juga otomatis membuat alamat cantik <http://kepegawaian-guru.test/backend/api/> setelah Laragon di-*Reload*. Alamat `.test` ini hanya bisa dibuka dari laptop, jadi aplikasi tetap memakai alamat `localhost`/IP laptop.)

## 4. Menjalankan aplikasi di Chrome (paling mudah)

Dari folder `aplikasi`:

```bash
flutter run -d chrome
```

Atau di VS Code tekan **F5** → pilih **"Aplikasi - Chrome (web)"**.

## 5. Menjalankan aplikasi di HP Android

1. **Sambungkan HP dan laptop ke Wi-Fi yang sama.**
2. Cari IP laptop: buka CMD/terminal, ketik `ipconfig`, lihat **IPv4 Address** di bagian Wi-Fi (contoh `192.168.1.7`).
3. Buka file `aplikasi/lib/config/api_config.dart`, ganti nilai `ipLaptop`:
   ```dart
   static const String ipLaptop = '192.168.1.7';
   ```
4. Tes dulu dari **browser HP**: buka `http://192.168.1.7/kepegawaian-guru/backend/api/`.
   Jika JSON-nya tampil, HP sudah bisa menghubungi laptop. Jika tidak, izinkan **Apache** di Windows Firewall (lihat Troubleshooting).
5. Aktifkan **Opsi Pengembang** di HP (Pengaturan → Tentang ponsel → ketuk **Nomor versi/Build number** 7×), lalu nyalakan **Debugging USB**.
6. Colok HP ke laptop dengan kabel USB, izinkan debugging di HP, lalu jalankan:
   ```bash
   flutter devices
   flutter run
   ```
   Atau tekan **F5** di VS Code → **"Aplikasi - HP Android / perangkat terpilih"** (pilih HP di pojok kanan bawah VS Code).

Membuat file APK untuk dipasang/dibagikan:

```bash
flutter build apk --release
```

File APK ada di `aplikasi/build/app/outputs/flutter-apk/app-release.apk`.

## 6. Akun demo

| Role | Login (Email atau NIY) | Kata sandi |
|---|---|---|
| Guru (SD) | `guru@contoh.test` atau `12345678910` | `guru123` |
| Guru (TK) | `siti@contoh.test` atau `12345678911` | `guru123` |
| Guru (SD, PAI) | `ahmad@contoh.test` atau `12345678912` | `guru123` |
| Admin | `admin@contoh.test` atau `ADM001` | `admin123` |

Bisa juga membuat akun guru sendiri lewat tombol **Daftar di sini** di halaman login.

Mencoba absen:

1. Login sebagai **Admin** → **Lokasi Absen** → **Tambah Lokasi** → isi nama (mis. *Gedung SD*) → **Gunakan lokasi saya sekarang** (atau tempel koordinat dari Google Maps) → **Simpan Lokasi**. Ulangi untuk gedung lainnya. (Boleh dilewati; selama belum ada lokasi, jarak tidak dicek.)
2. Masih sebagai admin: **Kelola Jadwal Mengajar** → pilih guru → ketuk jadwal → pilih **Gedung / lokasi mengajar**.
3. Logout, login sebagai guru → menu **Absen** → tekan **Absen** di mapel yang sedang/akan berlangsung → tekan tombol bulat untuk memotret → **Kirim Absen**. Absen hanya muncul pada hari yang ada jadwalnya (akun demo punya jadwal Senin–Jumat).
4. Login sebagai admin → **Monitoring Absensi** untuk melihat warna kehadiran setiap guru, dan ketuk mapel untuk mengubah tanda kehadiran.
5. Saat pertama kali, aplikasi/browser meminta izin **kamera** dan **lokasi**: pilih **Izinkan/Allow**. Di Chrome laptop, yang dipakai adalah webcam laptop.

Mencoba Riwayat Absen:

1. (Opsional, agar kalender langsung berwarna) Di phpMyAdmin pilih database `db_kepegawaian_guru` → tab **Import** → pilih `database/contoh/riwayat_absen_contoh.sql` → **Import**. File ini mengisi riwayat absen contoh 36 hari terakhir **hanya untuk akun guru demo** (`@contoh.test`): ada hari hadir, terlambat, sakit, izin, dan tidak absen. Jangan dipakai di database yang berisi data asli.
2. Login sebagai guru → menu **Riwayat Absen** → pilih bulan, lalu ketuk tanggal untuk melihat detailnya.

Mencoba Profil & Pengaturan:

1. Login sebagai guru → ketuk foto/avatar di Beranda (atau menu **Profil**) → ketuk ikon kamera untuk memasang foto → **Ubah Profil** untuk melengkapi data.
2. Ikon roda gigi (atau menu **Pengaturan**) → coba **Ubah kata sandi**, lihat **Perangkat yang login**, dan nyalakan/matikan **Pengingat absen di Beranda**.
3. Login sebagai admin → ikon akun di kanan atas Dashboard untuk profil & pengaturan akun admin.

Mencoba Cuti / Izin:

1. Login sebagai guru → menu **Cuti / Izin** → **Ajukan** → pilih jenis & tanggal → lihat pratinjau hari kerja dan mapel yang ditinggalkan → isi alasan → **Kirim Pengajuan**.
2. Logout, login sebagai **Admin** → angka "menunggu" muncul di menu **Persetujuan Cuti** → buka pengajuannya → **Setujui** atau **Tolak**.
3. Login lagi sebagai guru: status berubah. Jika disetujui untuk hari ini, halaman **Absen** menampilkan "tidak perlu absen" dan **Riwayat Absen** menandai tanggalnya merah.

Mencoba Laporan (Sesi 9): login sebagai **Admin** → menu **Laporan** → pilih jenis, periode, dan unit → lihat pratinjau → **Unduh PDF** / **Unduh Excel**. (Agar angkanya terisi, import dulu data contoh `database/contoh/riwayat_absen_contoh.sql` seperti pada bagian Riwayat Absen di atas.)

Mencoba Halaman Admin (Sesi 8):

1. Login sebagai **Admin** → lihat **Kehadiran Hari Ini** di Dashboard (pada hari Senin–Jumat yang ada jadwalnya).
2. **Kelola Info** → **Tambah Info** → isi judul, pilih kategori, tanggal & jam, isi info, pilih file lampiran → **Simpan Info**. Login sebagai guru: info baru muncul di banner Beranda dan menu Info Kegiatan. Coba juga simpan sebagai **draf** (matikan sakelar **Terbitkan**) — info draf tidak tampil di aplikasi guru.
3. **Data Guru** → **Tambah Guru** → catat kata sandi awal yang muncul → logout dan login dengan akun guru baru tersebut. Buka guru lain → coba **Reset Kata Sandi** atau **Nonaktifkan Akun**.

Mencoba sistem jadwal: login sebagai **Admin** → **Kelola Jadwal Mengajar** → pilih guru → ubah/tambah jadwal. Lalu logout, login sebagai guru tersebut → menu **Jadwal Mengajar**: perubahan langsung terlihat, dan berlaku juga di minggu-minggu berikutnya (tekan tombol **›**).

---

## 7. Mengambil pembaruan dari sesi berikutnya

Setiap sesi selesai, hasilnya dikirim sebagai **Pull Request** ke branch `main`. Setelah Pull Request di-*merge* di GitHub, ambil kode terbarunya dari terminal VS Code:

```bash
cd C:\laragon\www\kepegawaian-guru
git checkout main
git pull
cd aplikasi
flutter pub get
```

> Jika sesi berikutnya mengubah database, akan ada file SQL tambahan + petunjuknya. Jangan import ulang `db_kepegawaian_guru.sql` kalau database sudah berisi data asli, karena file itu menghapus tabel lama.
>
> **Sesi 5 (Riwayat Absen), Sesi 6 (Cuti / Izin), dan Sesi 7 (Profil & Pengaturan) tidak mengubah database.** Sesi 6 menambah paket `image_picker` (untuk lampiran foto) dan **Sesi 8 menambah paket `file_picker`** (untuk lampiran info), jadi `flutter pub get` wajib dijalankan, lalu **stop** dan jalankan ulang aplikasi (hot reload tidak cukup).
>
> **Sesi 8 mengubah database** — jalankan pembaruan Sesi 8 di bawah (setelah Sesi 4c).
>
> **Sesi 9 (Laporan) tidak mengubah database**, tetapi menambah paket `pdf`, `excel`, `share_plus`, dan `web`: jalankan `flutter pub get`, lalu **stop** dan jalankan ulang aplikasi. Untuk Android, karena ikon aplikasi berganti, sebaiknya hapus (uninstall) dulu aplikasi lama di HP agar ikon baru langsung terlihat.

### Pembaruan database Sesi 8 — Kelola Info (wajib, cukup sekali)

Pembaruan ini menambah kolom **`jam_kegiatan`** (jam mulai kegiatan) dan **`hapus_otomatis`** (hapus 2 hari setelah kegiatan) di tabel `info_kegiatan`. Pilih **salah satu**:

- **Cara mudah (data lama boleh hilang)** — import ulang `database/db_kepegawaian_guru.sql` lewat phpMyAdmin seperti langkah 3. Info contoh otomatis bertanggal beberapa hari ke depan.
- **Cara aman (data lama dipertahankan)** — di phpMyAdmin pilih database `db_kepegawaian_guru` → tab **Import** → pilih file `database/migrasi/2026-11-29_sesi8.sql` → **Import**. Aman dijalankan lebih dari sekali. (Jika pembaruan Sesi 4c belum pernah dijalankan, jalankan itu dulu.)

> Setelah pembaruan, info lama yang tanggal kegiatannya sudah lewat lebih dari 2 hari akan **langsung terhapus** saat aplikasi dibuka berikutnya (itu memang tujuannya). Jika ada info lama yang ingin dipertahankan, ubah dulu info itu di **Kelola Info** dan matikan **Hapus otomatis**, atau ubah kolom `hapus_otomatis` menjadi `0` di phpMyAdmin sebelum membuka aplikasi.

Setelah itu jalankan `flutter pub get`, lalu **stop** aplikasi dan jalankan ulang (`flutter run`).

### Pembaruan database Sesi 4c — absen per mapel (wajib, cukup sekali)

Pembaruan ini mengganti tabel `absensi` menjadi absen **per mata pelajaran**, menambah kolom gedung (`id_lokasi`) di jadwal mengajar dan pengaturan "absen dibuka sebelum mapel", serta menghapus tabel `jam_kerja_unit`. Pilih **salah satu**:

- **Cara mudah (data lama boleh hilang)** — import ulang `database/db_kepegawaian_guru.sql` lewat phpMyAdmin seperti langkah 3.
- **Cara aman (data lama dipertahankan)** — di phpMyAdmin klik tab **Import**, pilih file `database/migrasi/2026-11-23_sesi4c.sql`, lalu klik **Import**. Absen harian lama (masuk/pulang) tidak dipakai lagi dan disimpan sebagai tabel `absensi_lama` (boleh dihapus setelah dicek). (Jika migrasi Sesi 4b belum pernah dijalankan, jalankan `2026-11-16_sesi4b.sql` dulu.)

Setelah itu **stop** aplikasi dan jalankan ulang (`flutter run`).

### Pembaruan database Sesi 4b — banyak lokasi absen

Hanya untuk yang belum memperbarui database di Sesi 4b. Pembaruan ini menambah tabel `lokasi_absen` (banyak titik lokasi) dan kolom lokasi di tabel `absensi`. Pilih **salah satu**:

- **Cara mudah (data lama boleh hilang)** — import ulang `database/db_kepegawaian_guru.sql` lewat phpMyAdmin seperti langkah 3.
- **Cara aman (data lama dipertahankan)** — di phpMyAdmin klik tab **Import**, pilih file `database/migrasi/2026-11-16_sesi4b.sql`, lalu klik **Import**. Jika sebelumnya admin sudah mengisi satu titik lokasi, titik itu otomatis menjadi lokasi bernama **Lokasi Utama** (namanya bisa diubah di menu Lokasi Absen). (Jika migrasi Sesi 4 belum pernah dijalankan, jalankan `2026-11-09_sesi4.sql` dulu.)

Setelah itu jalankan `flutter pub get`, lalu **stop** aplikasi dan jalankan ulang (`flutter run`), karena paket `image_picker` diganti paket `camera` (kamera langsung). Paket `camera` membutuhkan **Flutter 3.38 atau lebih baru** (cek dengan `flutter --version`, perbarui dengan `flutter upgrade`) dan HP **Android 6.0** ke atas. Saat pertama kali absen, HP meminta izin **kamera** dan **lokasi**: pilih **Izinkan**.

### Pembaruan database Sesi 4

Hanya untuk yang belum memperbarui database di Sesi 4. Sesi 4 menambah kolom baru di tabel `absensi` (lalu diubah lagi menjadi absen per mapel di Sesi 4c). Pilih **salah satu**:

- **Cara mudah (data lama boleh hilang)** — import ulang `database/db_kepegawaian_guru.sql` lewat phpMyAdmin seperti langkah 3.
- **Cara aman (data lama dipertahankan)** — import berurutan `database/migrasi/2026-11-09_sesi4.sql`, `2026-11-16_sesi4b.sql`, lalu `2026-11-23_sesi4c.sql`. (Jika migrasi Sesi 3 belum pernah dijalankan, jalankan `2026-10-10_sesi3.sql` dulu.)

> Pengguna Docker: jalankan `docker compose up -d --build` (ada perubahan kecil di resep backend), lalu import file migrasi di phpMyAdmin Docker (<http://localhost:8081>), atau `docker compose down -v` lalu `docker compose up -d` untuk mulai dari database baru.

### Pembaruan database Sesi 3

Hanya untuk yang belum memperbarui database di Sesi 3. Sesi 3 menambah index untuk pengecekan jadwal bentrok, 2 akun guru demo, dan jadwal contoh. Pilih **salah satu**:

- **Cara mudah (data lama boleh hilang)** — import ulang `database/db_kepegawaian_guru.sql` lewat phpMyAdmin seperti langkah 3.
- **Cara aman (data lama dipertahankan)** — di phpMyAdmin klik tab **Import**, pilih file `database/migrasi/2026-10-10_sesi3.sql`, lalu klik **Import**. Jadwal contoh hanya ditambahkan untuk akun demo yang belum punya jadwal. (Jika migrasi Sesi 2 belum pernah dijalankan, jalankan `2026-10-09_sesi2.sql` dulu.)

### Pembaruan database Sesi 2

Hanya untuk yang belum memperbarui database di Sesi 2. Sesi 2 menambah kolom `gelar`, tabel `percobaan_login`, dan info kegiatan contoh. Pilih **salah satu**:

- **Cara mudah (data lama boleh hilang)** — import ulang `database/db_kepegawaian_guru.sql` lewat phpMyAdmin seperti langkah 3. Semua tabel dibuat ulang (akun yang pernah kamu daftarkan sendiri ikut terhapus; akun demo tetap ada).
- **Cara aman (data lama dipertahankan)** — di phpMyAdmin klik tab **Import**, pilih file `database/migrasi/2026-10-09_sesi2.sql`, lalu klik **Import**. Nama yang sudah berisi gelar (mis. "Siti Aminah, S.Pd.") otomatis dipisah menjadi nama + gelar.

Setelah itu jalankan ulang aplikasi (`flutter run`), karena ada gambar & paket baru (`url_launcher`).

### Memakai XAMPP (opsional)

Proyek ini juga berjalan di XAMPP tanpa perubahan kode: clone ke `C:\xampp\htdocs` (bukan `C:\laragon\www`), nyalakan Apache & MySQL dari XAMPP Control Panel, lalu import SQL lewat <http://localhost/phpmyadmin> (tab **Import**).

---

## 8. Alternatif: menjalankan backend dengan Docker (opsional)

**Docker** membungkus PHP, MySQL, dan phpMyAdmin dalam "kontainer" dengan versi yang **sudah dikunci** (PHP 8.3, MySQL 8.4, phpMyAdmin 5.2). Hasilnya sama persis di laptop siapa pun, jadi tidak ada lagi masalah "di laptopku jalan, di laptopmu error". Database juga **otomatis di-import** saat pertama kali dinyalakan.

Laragon tetap bisa dipakai seperti biasa; Docker hanyalah pilihan lain. **Jangan nyalakan keduanya bersamaan** jika memakai port yang sama.

**Persiapan (sekali):**

1. Pasang **Docker Desktop** — <https://www.docker.com/products/docker-desktop/>. Saat instalasi, biarkan opsi **Use WSL 2** tercentang. Restart laptop jika diminta.
2. Buka Docker Desktop dan tunggu sampai tulisan **Engine running** (ikon paus di taskbar berhenti bergerak).

**Menyalakan** (di terminal VS Code, dari folder proyek):

```bash
cd C:\laragon\www\kepegawaian-guru
docker compose up -d
```

Pertama kali akan mengunduh ± 1 GB, jadi butuh beberapa menit. Berikutnya hanya beberapa detik. Setelah selesai:

| Layanan | Alamat | Keterangan |
|---|---|---|
| Backend API | <http://localhost:8080/kepegawaian-guru/backend/api/> | Harus tampil `"sukses": true` |
| phpMyAdmin | <http://localhost:8081> | Username `kepegawaian`, password `kepegawaian123` (atau `root` / `root_rahasia`) |
| MySQL | `localhost:3307` | Untuk HeidiSQL/DBeaver jika perlu |

**Menjalankan aplikasi Flutter dengan backend Docker:**

- Chrome: tekan **F5** di VS Code → pilih **"Aplikasi - Chrome (backend Docker)"**, atau dari folder `aplikasi`:
  ```bash
  flutter run -d chrome --dart-define=API_URL=http://localhost:8080/kepegawaian-guru/backend/api
  ```
- HP Android (satu Wi-Fi dengan laptop, ganti IP-nya):
  ```bash
  flutter run --dart-define=API_URL=http://192.168.1.7:8080/kepegawaian-guru/backend/api
  ```
  Jika HP tidak bisa membuka alamat itu, izinkan **Docker Desktop** di Windows Firewall untuk jaringan Private.

**Perintah lain yang sering dipakai:**

```bash
docker compose ps          # melihat status layanan
docker compose logs -f     # melihat log (keluar: Ctrl + C)
docker compose down        # mematikan (data database tetap tersimpan)
docker compose down -v     # mematikan + MENGHAPUS database (import ulang otomatis saat up berikutnya)
```

> - Kode backend dibaca langsung dari folder `backend/`, jadi setelah `git pull` perubahan PHP langsung berlaku tanpa perlu build ulang.
> - Database di Docker **terpisah** dari database Laragon. Jika ada pembaruan database di sesi berikutnya, import file migrasinya lewat phpMyAdmin Docker (<http://localhost:8081>), atau jalankan `docker compose down -v` lalu `docker compose up -d` untuk mulai dari awal.
> - Port atau kata sandi bisa diubah: salin `.env.example` menjadi `.env`, ubah isinya, lalu `docker compose up -d` lagi.
> - **Opsional:** aplikasi versi web juga bisa dibangun di Docker tanpa memasang Flutter: `docker compose --profile web up -d --build`, lalu buka <http://localhost:8082>. Proses build pertama cukup lama (mengunduh Flutter ± 1 GB).

---

## Rencana online (nanti)

Agar aplikasi bisa dipakai dari mana saja (bukan hanya satu Wi-Fi), backend + database perlu ditaruh di server internet:

| Pilihan | Cocok untuk | Perkiraan biaya |
|---|---|---|
| **Shared hosting** (cPanel, sudah ada PHP + MySQL + phpMyAdmin) | Paling mudah, cara kerjanya mirip Laragon | ± Rp15–50 ribu/bulan + domain |
| **VPS** (server sendiri) + Docker | Lebih fleksibel, bisa memakai `docker-compose.yml` proyek ini | ± Rp50–100 ribu/bulan + domain |

- **Database ikut online** di hosting/VPS yang sama (di shared hosting dibuat lewat menu *MySQL Databases*, lalu file SQL di-import lewat phpMyAdmin hosting).
- **Domain**: misalnya `.my.id`/`.web.id` (murah), `.com`/`.id`, atau `.sch.id` (khusus sekolah, butuh dokumen resmi sekolah).
- **Cloudflare** (gratis) bukan tempat database; fungsinya sebagai pengelola DNS domain, HTTPS (gembok), dan pelindung dari serangan.
- Yang perlu diubah di proyek: alamat API di aplikasi (`--dart-define=API_URL=https://domain-kamu/backend/api`), isi `backend/config/database.php` (atau variabel lingkungan `DB_*`), dan `tampilkan_error` menjadi `false` di `backend/config/app.php`. Wajib memakai **HTTPS**.

---

## Gambar Yayasan (logo & foto header)

Gambar ada di `aplikasi/assets/images/`:

- `logo_yayasan.png` — logo Yayasan Tiara Harapan Jaya (splash, login, Beranda, kop laporan PDF)
- `header_sekolah.jpg` — foto bersama untuk latar header Login & Beranda

Untuk mengganti, timpa file tersebut dengan gambar baru (nama file sama), **stop** aplikasi, lalu jalankan ulang (`flutter run`). Ikon aplikasi Android ada di `aplikasi/android/app/src/main/res/mipmap-*/ic_launcher.png` dan ikon web di `aplikasi/web/`.

## Keamanan login

- Login bisa memakai **email** atau **Nomor Induk Yayasan (NIY)**. Keduanya hanya berfungsi sebagai *nama pengguna*; yang benar-benar melindungi akun adalah **kata sandi** (disimpan sebagai hash bcrypt, tidak bisa dibaca siapa pun).
- Untuk mencegah orang menebak-nebak kata sandi, akun dikunci **15 menit** setelah **5 kali** salah kata sandi (dihitung per akun, jadi tidak bisa diakali dengan bergantian memakai email lalu NIY). Angka ini bisa diubah di `backend/config/app.php`.

## Menjalankan test

```bash
cd aplikasi
flutter analyze
flutter test
```

---

## Troubleshooting

| Masalah | Solusi |
|---|---|
| "Tidak dapat terhubung ke server" | Pastikan Laragon sudah **Start All**. Di HP: cek `ipLaptop` di `api_config.dart` dan HP satu Wi-Fi dengan laptop. |
| Browser HP tidak bisa membuka `http://IP-laptop/...` | Windows Firewall memblokir Apache. Buka **Windows Defender Firewall → Allow an app** → centang **Apache HTTP Server** (httpd) untuk jaringan **Private**. Pastikan jaringan Wi-Fi di Windows diset sebagai *Private*. |
| phpMyAdmin menolak login (`#1045 Access denied` atau *"Login without a password is forbidden"*) | Login dengan username `root` dan password kosong. Jika muncul pesan *forbidden*, buka file `config.inc.php` milik phpMyAdmin di Laragon (biasanya `C:\laragon\etc\apps\phpMyAdmin\config.inc.php`) lalu tambahkan baris `$cfg['Servers'][$i]['AllowNoPassword'] = true;`. Jika root MySQL kamu memakai password, isi password itu juga di `backend/config/database.php`. |
| "Gagal terhubung ke database" | MySQL di Laragon belum menyala, atau database belum di-import (langkah 3). Jika user root MySQL memakai kata sandi, isi di `backend/config/database.php`. |
| Setiap aplikasi dibuka ulang selalu kembali ke halaman Login | Apache membuang header token. Pastikan file `backend/.htaccess` ikut ter-clone (file tersembunyi) dan Laragon memakai **Apache** (Menu → Preferences → Services & Ports). |
| Apache tidak mau menyala karena port 80 dipakai | Matikan aplikasi yang memakai port 80 (mis. IIS/Skype), atau ganti port Apache di Laragon (Menu → Preferences → Services & Ports) lalu jalankan aplikasi dengan `flutter run --dart-define=API_URL=http://localhost:PORT/kepegawaian-guru/backend/api`. |
| `flutter pub get` gagal karena versi SDK | Perbarui Flutter: `flutter upgrade`. |
| `docker` tidak dikenali / *"cannot connect to the Docker daemon"* | Pastikan Docker Desktop sudah dibuka dan statusnya **Engine running**, lalu tutup & buka lagi terminal VS Code. |
| Docker: *"port is already allocated"* | Port 8080/8081/3307 dipakai aplikasi lain (mis. Laragon). Matikan aplikasi itu, atau salin `.env.example` menjadi `.env` dan ganti nomor portnya. |
| Docker: halaman API menampilkan *"Gagal terhubung ke database"* | MySQL di Docker masih menyiapkan database (± 30 detik saat pertama kali). Cek dengan `docker compose ps` sampai `db` berstatus **healthy**. |
| `Failed to launch browser ... msedge.exe` saat `flutter run` | Flutter memakai Edge karena Chrome tidak terdeteksi, dan Edge gagal dibuka. Pakai `flutter run -d chrome` (pasang Google Chrome jika belum ada), atau tutup semua Edge lewat Task Manager lalu coba lagi. Cara cadangan: `flutter run -d web-server --web-port 5000`, lalu buka <http://localhost:5000> di browser apa saja. |
| Absen: "Lokasi tidak terbaca saat foto diambil" | Nyalakan GPS/lokasi di HP dan izinkan akses lokasi untuk aplikasi, tunggu sampai lokasi tampil di atas kamera, lalu foto ulang. Di Chrome laptop, klik ikon gembok di address bar → izinkan **Location**. Lokasi di browser hanya bisa dibaca dari alamat `localhost` atau `https`. |
| Absen: "Izin kamera ditolak" / layar kamera hitam | Izinkan akses **kamera** untuk aplikasi (Pengaturan HP → Aplikasi → Kepegawaian Guru → Izin), atau di Chrome klik ikon gembok → izinkan **Camera**. Tutup aplikasi lain yang sedang memakai kamera (mis. Zoom/WhatsApp video). |
| Absen: "Di luar area lokasi absen" padahal sudah di gedung | Titik lokasi gedung tersebut di menu **Lokasi Absen** (admin) belum tepat, radiusnya terlalu kecil, atau lokasinya nonaktif. Atur ulang dengan **Gunakan lokasi saya sekarang** saat berada di gedung itu, atau perbesar radiusnya (mis. 150 m). |
| Absen: "Foto absen gagal disimpan" | Folder `backend/uploads/absen` harus bisa ditulis oleh Apache. Di Laragon/Windows biasanya otomatis bisa; di Linux jalankan `chmod 777 backend/uploads/absen`. |
| Cuti: "Lampiran cuti gagal disimpan" / error saat mengirim dengan foto | Sama seperti di atas, untuk folder `backend/uploads/cuti` (di Linux: `chmod 777 backend/uploads/cuti`). |
| Cuti: tombol **Kamera/Galeri** tidak bereaksi / *MissingPluginException* | Paket `image_picker` baru ditambahkan: jalankan `flutter pub get`, lalu **stop** aplikasi dan jalankan ulang `flutter run` (hot reload tidak cukup). |
| Profil: "Foto profil gagal disimpan" | Folder `backend/uploads/profil` harus bisa ditulis Apache (di Linux: `chmod 777 backend/uploads/profil`). |
| Guru lupa kata sandi | Admin membuka **Data Guru** → pilih guru → **Reset Kata Sandi**, lalu memberikan kata sandi baru yang muncul. Guru bisa menggantinya di **Pengaturan → Ubah kata sandi**. |
| Admin lupa kata sandi | Ganti lewat phpMyAdmin: kolom `password` diisi hash baru, mis. hasil `php -r "echo password_hash('sandiBaru123', PASSWORD_DEFAULT);"`. |
| Kelola Info: *Unknown column 'jam_kegiatan'* / daftar info gagal dimuat setelah `git pull` | Database belum diperbarui ke Sesi 8. Jalankan [Pembaruan database Sesi 8](#pembaruan-database-sesi-8--kelola-info-wajib-cukup-sekali). |
| Kelola Info: tombol **Pilih file lampiran** tidak bereaksi / *MissingPluginException* | Paket `file_picker` baru ditambahkan: jalankan `flutter pub get`, lalu **stop** aplikasi dan jalankan ulang `flutter run`. |
| Kelola Info: "Lampiran gagal disimpan" | Folder `backend/uploads/lampiran` harus bisa ditulis Apache (di Linux: `chmod 777 backend/uploads/lampiran`). |
| Kelola Info: "Kegiatan ini sudah lewat lebih dari 2 hari…" | Info dengan hapus otomatis akan langsung terhapus jika kegiatannya sudah lewat 2 hari. Periksa tanggalnya, atau matikan sakelar **Hapus otomatis** untuk info tersebut. |
| Info kegiatan hilang sendiri | Itu fitur **hapus otomatis**: info dihapus 2 hari setelah tanggal & jam kegiatannya (tanpa jam = setelah pukul 23.59). Matikan **Hapus otomatis** pada info yang ingin disimpan lebih lama. |
| Laporan: tombol **Unduh PDF/Excel** tidak bereaksi / *MissingPluginException* | Paket baru Sesi 9 belum terpasang: jalankan `flutter pub get`, lalu **stop** aplikasi dan jalankan ulang `flutter run`. |
| Laporan: file tidak ditemukan setelah diunduh | Di Chrome, cek folder **Unduhan / Downloads** (atau ikon unduhan di pojok kanan atas Chrome). Di aplikasi Android, pilih tujuan penyimpanan di menu bagikan yang muncul (mis. *Files* / *Drive*). |
| Laporan: persentase kehadiran rendah / banyak "tidak hadir" | Mapel yang tidak diabsen setelah jam pelajarannya lewat dihitung **tidak hadir**. Periksa di **Monitoring Absensi** / **Riwayat Absen Guru**; admin bisa menandai izin/sakit/cuti. Untuk presentasi, import data contoh `database/contoh/riwayat_absen_contoh.sql`. |
| Guru tidak bisa login: "Akun Anda sedang dinonaktifkan" | Admin menonaktifkan akun itu. Aktifkan lagi di **Data Guru** → pilih guru → **Aktifkan Kembali**. |
| Pengingat absen tidak muncul di Beranda | Pastikan **Pengaturan → Pengingat absen di Beranda** menyala, dan hari ini ada jadwal mengajar (bukan hari libur / cuti). Tarik layar Beranda ke bawah untuk memuat ulang. |
| Cuti: "Sisa kuota cuti ... tinggal X hari" | Kuota tahun itu sudah terpakai / sedang diajukan. Admin bisa menambah kuota di **Pengaturan Sistem → Kuota cuti per tahun**, atau gunakan jenis **izin**. |
| Jadwal Mengajar guru kosong | Admin belum mengatur jadwal guru tersebut (Kelola Jadwal Mengajar), atau database belum diperbarui ke Sesi 3. |
| Absen: "Tidak ada jadwal mengajar hari ini" | Absen mengikuti jadwal mengajar. Admin perlu menambahkan jadwal guru untuk hari tersebut di **Kelola Jadwal Mengajar**. Hari Minggu dan hari libur memang tidak ada absen. |
| Absen: tombol **Absen** belum muncul / "Absen dibuka pukul …" | Absen sebuah mapel baru dibuka beberapa menit sebelum jam mulainya (bawaan 30 menit, bisa diubah admin di **Pengaturan Sistem**). |
| Riwayat Absen: tanggal-tanggal sebelumnya tidak berwarna | Riwayat dihitung mulai tanggal jadwal mengajar dibuat admin, dan warna baru muncul setelah guru absen. Untuk presentasi, import data contoh `database/contoh/riwayat_absen_contoh.sql` (khusus akun demo). |
| Absen: *Unknown column* / *Table 'absensi' doesn't exist* setelah `git pull` | Database belum diperbarui ke Sesi 4c. Jalankan pembaruan database Sesi 4c di atas. |
| Folder proyek bukan `kepegawaian-guru` | Ubah `folderProyek` di `aplikasi/lib/config/api_config.dart`. |
