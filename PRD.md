# UrunanAja

---

## 1. Ringkasan & Tujuan Aplikasi

- **Nama Aplikasi**: UrunanAja
- **Penjelasan Singkat**: Aplikasi Android untuk mencatat patungan dan membagi jadwal piket di rumah kontrakan bersama. Pengeluaran bersama tercatat transparan, dan setiap pelunasan harus dikonfirmasi penerima sebelum saldo berubah.
- **Platform & Teknologi**: Flutter dan Dart dengan Material 3, Firebase Auth, Cloud Firestore, Firebase Storage, Firebase Cloud Messaging (FCM), dan Cloud Functions. Target Android 10 (API 29) ke atas. iOS tidak termasuk.
- **Masalah yang Diselesaikan**:
  - Tidak ada transparansi pengeluaran bersama. Anggota tidak tahu siapa membayar apa dan berapa sisa utangnya.
  - Iuran sering telat karena penagih sungkan menagih dan pihak yang berutang lupa.
  - Jadwal piket tidak terstruktur sehingga sering terjadi tumpang tindih atau ada yang tidak kebagian.
  - Pengguna sering belanja di pasar dengan satu tangan dan sinyal internet yang buruk, sehingga aplikasi harus tetap bisa dipakai saat offline.
- **Pengguna Aplikasi**:
  - **Bima (Koordinator & Bendahara)**: Mengelola rumah, mencatat pengeluaran belanja bersama, memantau saldo hutang-piutang, mengonfirmasi pelunasan, dan menyusun jadwal piket.
  - **Dinda (Anggota Sibuk)**: Melihat tagihan, membayar lewat transfer manual, menandai pelunasan, dan menyelesaikan tugas piket dengan cepat.
  - **Anggota Rumah (umum)**: Seluruh penghuni rumah yang tergabung lewat kode undangan dan memiliki hak sesuai peran.
- **Target Keberhasilan**:
  - Pengguna dapat mencatat pengeluaran beserta foto struk dalam waktu di bawah 60 detik.
  - Tingkat keberhasilan tugas (task success) pada uji usability mencapai 90%.
  - Skor System Usability Scale (SUS) minimal 75.
  - Seluruh iuran tercatat dan dapat dilacak status pelunasannya tanpa perlu menagih secara langsung.

---

## 2. Batasan Pembuatan Sistem (Versi Awal MVP)

Bagian ini menegaskan ruang lingkup rilis. Semua fitur di luar daftar berikut dianggap tidak termasuk. Kode prioritas dibagi menjadi P0 (MVP wajib), P1 (Tahap 3 teknis dan integrasi lanjutan), dan P2 (nilai tambah).

Label kewajiban yang digunakan:
- **MUST**: wajib ada pada rilis.
- **SHOULD**: sangat dianjurkan, boleh ditunda jika ada alasan kuat yang dicatat.
- **MAY**: opsional.

### ✅ Yang Dikerjakan

| Kode | Fitur | Label | Keterangan |
| :--- | :--- | :---: | :--- |
| P0-1 | Login email dan Google (Firebase Auth) | MUST | Multi-login sesuai klarifikasi user |
| P0-2 | Buat rumah dan gabung rumah via kode undangan 6 karakter | MUST | Kode unik per rumah |
| P0-3 | Split bill: bagi rata atau pilih anggota, kategori, pembayar | MUST | Nominal lebih dari nol |
| P0-4 | Foto struk dari kamera atau galeri, kompresi maksimal 500 KB | MUST | Kompresi di Isolate |
| P0-5 | Konfirmasi pelunasan dua langkah (Transfer Manual) | MUST | Saldo berubah setelah konfirmasi penerima |
| P0-6 | Saldo hutang-piutang per anggota | MUST | Dihitung dari data utang |
| P0-7 | Push notification tagihan baru dan pengingat hari ke-3 dan ke-7 | MUST | Nada sopan |
| P0-8 | Jadwal piket rotasi mingguan round-robin dengan tombol Tandai Selesai | MUST | Otomatis dibuat Cloud Function |
| P0-9 | Riwayat transaksi dengan filter | MUST | Filter tanggal, kategori, pembayar, status |
| P1-1 | REST API via Cloud Functions dengan DTO, parsing JSON, dan token JWT Firebase | MUST | Tahap 3 |
| P1-2 | Penanganan offline, timeout, retry exponential backoff, dan error HTTP 401, 404, 500 | MUST | Tahap 3 |
| P1-3 | Proses asynchronous anti-ANR (async/await dan Isolate) | MUST | Tahap 3 |
| P1-4 | LBS untuk mengisi nama toko | SHOULD | [OPEN] penyedia data toko |
| P1-5 | Sensor shake dan sensor cahaya | SHOULD | Perilaku final [OPEN] |
| P1-6 | Telephony: tagih via WhatsApp, SMS, dan telepon | MUST | Membuka aplikasi tujuan dengan teks siap kirim |
| P1-7 | State lifecycle form (pemulihan draf) | MUST | Tahap 3 |
| P2-1 | Ekspor CSV dan PDF | SHOULD | Nilai tambah |
| P2-2 | Grafik pengeluaran bulanan | SHOULD | Nilai tambah |
| P2-3 | Nudge (pengingat manual) maksimal sekali per 24 jam | SHOULD | Nilai tambah |

### ⛔ Yang Tidak Dikerjakan di Versi Awal

- Integrasi payment gateway (Midtrans, Xendit, Stripe, dan sejenisnya). Pembayaran hanya melalui transfer manual di luar aplikasi.
- Aplikasi iOS dan versi web.
- Anggaran per kategori.
- Transaksi berulang.
- OCR struk (membaca teks dari foto struk secara otomatis). Pengguna mengetik nominal secara manual *(tetap OUT OF SCOPE meskipun label/laser OCR tampil di mock Figma v4, lihat `OPN-013`)*.
- Menyimpan nomor rekening bank atau e-wallet di profil pengguna MVP (`DEC-006`, `OPN-014` — kartu rekening di `SCR-10` Figma v4 berstatus `PROTOTYPE_ONLY` / `OUT OF SCOPE` sampai disetujui).
- Fitur keluar/menghapus anggota dari rumah kontrakan (`K-05` / `OPN-009` — dialog keluar di `SCR-10` Figma v4 berstatus `PENDING_OWNER_APPROVAL`).
- Fitur di luar daftar P0, P1, dan P2 di atas (termasuk format ekspor Excel yang berstatus `OPEN` pada `OPN-015`).

### Risiko dan Keputusan [OPEN]

| No | Jenis | Uraian | Mitigasi | Status |
| :--- | :--- | :--- | :--- | :--- |
| R-01 | Risiko | Cloud Functions dan Scheduler memerlukan paket Firebase Blaze. | Gunakan Firebase Local Emulator Suite saat pengembangan awal (`DEC-010`). Aktifkan billing dengan batas anggaran dan alert sebelum rilis. | `[OPEN]` (`OPN-008`) Persetujuan jadwal aktivasi Blaze |
| R-02 | Risiko | Akses data toko melalui LBS mungkin memerlukan API berbayar. | Lokasi perangkat membantu menyarankan nama toko, dan nama toko tetap bisa diisi secara manual (`DEC-008`). | Diputuskan (`DEC-008`), detail penyedia teknis saat Task 3.1 |
| R-03 | Risiko | Sinyal buruk menyebabkan konflik data saat offline. | Firestore offline persistence dan antrean tulis dengan status "menunggu sinkron". | Diputuskan |
| R-04 | Risiko | Kompresi foto lambat pada perangkat Android lama. | Kompresi di Isolate, batas resolusi 1280 px. | Diputuskan |
| R-05 | Risiko | Pengingat dianggap mengganggu. | Nada sopan, maksimal sekali per 24 jam untuk nudge manual. | Diputuskan |
| K-01 | Keputusan | Perilaku dan ambang sensor shake. | Belum disetujui untuk implementasi (`PENDING_SPECIFICATION`). | `[OPEN]` (`OPN-006`) |
| K-02 | Keputusan | Perilaku dan ambang lux sensor cahaya. | Belum disetujui untuk implementasi (`PENDING_SPECIFICATION`). | `[OPEN]` (`OPN-006`) |
| K-03 | Keputusan | Bukti transfer sebagai lampiran pada pelunasan. | Tidak diwajibkan dalam MVP (`DEC-007`). Pelunasan cukup 2 langkah tombol. | Diputuskan (`DEC-007`) |
| K-04 | Keputusan | Kebijakan kode undangan (kedaluwarsa atau regenerasi). | Kode berlaku selama rumah aktif, dapat dibuat ulang oleh koordinator. | `[OPEN]` |
| K-05 | Keputusan | Anggota keluar atau dihapus dari rumah (`SCR-10 Dialog Keluar` Figma v4). | Belum termasuk ruang lingkup MVP; butuh penyelesaian saldo `Rp0` sebelum keluar. | `[OPEN]` (`OPN-009`) |
| K-06 | Keputusan | Konflik Bottom Nav (`DEC-005` 4 tab + FAB vs Figma v4 `Beranda/Piket/Laporan/Profil`). | Diselesaikan via **`DEC-015`**: 4 destinasi (`Beranda`, `Piket`, `Laporan`, `Profil`) + FAB `"Catat"` (bukan tab kelima); Riwayat (`P0-9`) diakses melalui `Laporan` dan/atau `Beranda`. *(Master Figma `Catat` akan disesuaikan).* | `RESOLVED` (`DEC-015`) |
| K-07 | Keputusan | Layar awal (`DEC-003` Splash saja vs Figma v4 `SCR-02 Onboarding`). | Pertahankan `DEC-003` sampai diputuskan pemilik proyek. | `[OPEN]` (`OPN-012`) |
| K-08 | Keputusan | Format ekspor Excel (`PDF/Excel` di `SCR-09` Figma v4 vs `CSV/PDF` P2-1). | Fitur ekspor tetap `P2 / DEFERRED` (`DEF-001`); format Excel menunggu persetujuan. | `[OPEN]` (`OPN-015`) |
| K-09 | Keputusan | Kesenjangan alur layar Figma v4 (`SCR-03 Buat/Gabung Rumah` belum ada di v4, aksi `SCR-07` 2-langkah belum tergambar, tombol tanpa target). | Implementasi Flutter tetap mengikuti PRD & `DECISIONS.md`; lihat Sub-bab 3.1. | `[OPEN]` (`OPN-016`) |

---

## 3. Daftar Halaman & Struktur Menu (Pages & Routing)

Aplikasi memiliki 10 layar utama. Seluruh layar wajib dibuat lengkap dengan data dummy sebelum integrasi backend. Navigasi menggunakan `go_router`.

### A. Area Sebelum Masuk (Tanpa Login)

- `/splash` (Layar 1: Splash): Logo UrunanAja, memeriksa sesi login dan koneksi Firebase. Tujuan: cold start maksimal 3 detik. Splash saja tanpa onboarding (`DEC-003`). Jika sesi valid, diarahkan ke `/beranda`. Jika tidak, diarahkan ke `/login`.
- `/login` (Layar 2: Login): Masuk dengan email dan kata sandi, atau Google. Terdapat tautan daftar akun baru.

### B. Area Setelah Login, Belum Memiliki Rumah

- `/rumah/setup` (Layar 3: Buat atau Gabung Rumah): Dua pilihan utama. Buat rumah baru (hanya input nama rumah sesuai `DEC-004`) atau gabung dengan kode undangan 6 karakter. Kode tidak valid menampilkan pesan sopan.

### C. Area Utama (Setelah Login dan Memiliki Rumah)

Navigasi bawah (**4 destinasi Bottom Navigation**: `Beranda`, `Piket`, `Laporan`, `Profil`) dengan tombol aksi utama **Floating Action Button (FAB) "Catat"** di zona ibu jari untuk membuka Catat Pengeluaran (**bukan** tab kelima) sesuai keputusan resmi **`DEC-015`** (resolusi `OPN-011`):
- **Beranda**, **Piket**, **Laporan**, **Profil** (+ **FAB "Catat"**).

- `/beranda` (Layar 4: Beranda): Ringkasan saldo pribadi (utang dan piutang), daftar tagihan aktif beserta akses cepat ke riwayat transaksi (`"Lihat Semua"`), shortcut konfirmasi pelunasan untuk koordinator, dan akses cepat ke **FAB "Catat Pengeluaran"**.
- `/transaksi/baru` (Layar 5: Form Split Bill — diakses via **FAB "Catat"**): Form nominal, kategori, nama toko (dapat dibantu LBS dan tetap bisa diisi manual sesuai `DEC-008`), pembayar, mode bagi rata atau pilih anggota. Mendukung pemulihan draf.
- `/struk/kamera` (Layar 6: Kamera Struk): Ambil foto dari kamera atau galeri. Pratinjau, kompresi, dan lanjut ke form (tanpa editor crop/rotate pada MVP sesuai `DEC-011`).
- `/transaksi/:id` (Layar 7: Detail Transaksi): Rincian pembayar, pembagian per anggota, status per anggota dengan ikon dan teks, foto struk, dan tombol tagih (WhatsApp, SMS, telepon) serta Konfirmasi Pelunasan.
- `/piket` (Layar 8: Papan Piket): Jadwal mingguan rotasi round-robin, tugas minggu ini, tombol Tandai Selesai.
- `/laporan` (Layar 9: Laporan & Riwayat Transaksi — P0): Menampilkan **Riwayat Transaksi dengan Filter (`P0-9`, tetap wajib MVP)** meliputi filter tanggal, kategori, pembayar, dan status (juga dapat diakses melalui bagian transaksi pada Beranda). Menu grafik dan ekspor CSV/PDF tetap ditampilkan terpisah dengan label **P2 (`DEF-001`)**.
- `/profil` (Layar 10: Profil & Pengaturan Rumah): Profil (tanpa menyimpan rekening/e-wallet dalam MVP sesuai `DEC-006`), kode undangan rumah, pengaturan notifikasi, pengaturan sensor (`[OPEN]` menunggu spesifikasi final), keluar akun. Menu ekspor (P2) bila tersedia ditampilkan dengan label P2.

### 3.1 Pemetaan & Klasifikasi Layar Figma v4 (`UrunanAja v4 - Redesign`, `1:3`)

Acuan visual dan interaksi UI menggunakan Figma v4 (`DEC-012`), tetapi **cakupan dan prioritas fitur tetap tunduk pada PRD dan `DECISIONS.md` (`DEC-014`)**. Keberadaan layar atau tombol pada prototipe tidak otomatis mengubah status fitur menjadi P0.

| Layar / Elemen Figma v4 | Fitur Terkait | Klasifikasi PRD | Status Cakupan & Catatan Rekonsiliasi |
|---|---|---|---|
| `SCR-01 Splash` (`1:56`) | P0-1 (cek sesi login) | **Existing requirement** | **P0** — Sesuai `DEC-003` dan target *cold start* $\le 3$ detik. |
| `SCR-02 Onboarding` | Slide edukasi sebelum login | **Pending owner approval** | **`PENDING_OWNER_APPROVAL` (`OPN-012`)** — Berkonflik dengan `DEC-003` (*Splash saja*). |
| `SCR-03 Login & Daftar` | P0-1 (Email, Password, Google Sign-In) | **Existing requirement** | **P0** — `Tab Daftar` belum memiliki target layar di prototype v4; kebijakan verifikasi email masih `OPN-002`. |
| *(Belum ada di v4)* Buat/Gabung Rumah | P0-2 (Nama rumah 3–40 char, kode 6 char tanpa 0/O/1/I) | **Existing requirement** | **P0** — Wajib diimplementasikan (`/rumah/setup`, `DEC-004`) meski belum digambar ulang di halaman v4 (`OPN-016`). |
| `SCR-04 Beranda` | P0-6 (Saldo), ringkasan transaksi & piket | **Existing requirement** | **P0** — Format saldo `-Rp45rb` pada mock wajib diganti format Rupiah penuh `Rp 45.000` (`tabularFigures()`); tombol `Bayar Sekarang` & `Rincian Utang` belum bertarget (`OPN-016`) dan wajib patuh aturan pelunasan 2-langkah. |
| `SCR-05 Tambah Pengeluaran` | P0-3 (Split bill bagi rata/pilih), P1-4 (LBS), P1-7 (Draf) | **Existing requirement** + **Prototype-only** | **P0** untuk split bill bagi rata/pilih anggota, nominal $> 0$, selisih pembulatan ke pembayar utama. Label `"Pindai Struk Otomatis (OCR)"` berstatus **`PROTOTYPE_ONLY` / OUT OF SCOPE** (`OPN-013`). Wajib lengkapi field nama toko (`DEC-008`) & pemilih pembayar saat implementasi (`OPN-016`). |
| `SCR-06 Kamera Viewfinder` | P0-4 (Foto kamera/galeri, kompresi $\le 500$ KB di Isolate) | **Existing requirement** + **Prototype-only** | **P0** untuk kamera/galeri struk manual (`DEC-011` tanpa crop/rotate). Visual laser scanner OCR berstatus **`PROTOTYPE_ONLY` / OUT OF SCOPE** (`OPN-013`). |
| `SCR-07 Detail Transaksi` | P0-5 (Pelunasan 2 tahap), P0-6, P1-6 (Telephony), P2-3 (Nudge) | **Existing requirement** + **Proposed requirement** | **P0** untuk detail split & pelunasan 2-langkah (`Saya Sudah Bayar` $\rightarrow$ `Konfirmasi Diterima` sesuai `DEC-007` tanpa transisi tolak/rollback pada MVP), wajib melengkapi tombol aksi 2-langkah, pratinjau struk, serta opsi SMS/Telepon (`P1-6`). Tombol `"Ingatkan Teman"` tunduk pada aturan **P2-3** (maks 1x/24 jam, nada sopan, hak kirim `OPN-007`). |
| `SCR-08 Papan Jadwal Piket` | P0-8 (Rotasi mingguan round-robin & Tandai Selesai) | **Existing requirement** | **P0** — Tugas harian/mingguan harus tetap mematuhi `OPN-003` (daftar baku 4 tugas vs dinamis) dan `OPN-004` (notif 07.00 WIB). |
| `SCR-09 Riwayat & Laporan` | P0-9 (Riwayat berfilter), P2-1 (Ekspor), P2-2 (Grafik) | **Existing requirement** + **Pending owner approval** | **P0** untuk daftar transaksi berfilter (`P0-9`, wajib ditambahkan di implementasi karena mock v4 hanya menampilkan grafik, lihat `OPN-016`). Grafik & Ekspor tetap **P2 (`DEFERRED` `DEF-001`)**; label format `Excel` berstatus **`PENDING_OWNER_APPROVAL` (`OPN-015`)**. |
| `SCR-10 Profil & Rumah` | P0-2 (Info rumah & kode undangan 6 char), profil user | **Existing requirement** + **Prototype-only** + **Pending owner approval** | **P0** untuk profil & kode undangan 6 karakter. Kartu `"Rekening Pembayaran Teman"` (`BCA`) berstatus **`PROTOTYPE_ONLY` / OUT OF SCOPE** (`DEC-006`, `OPN-014`). Tombol `"Keluar dari Kontrakan Ini"` berstatus **`PENDING_OWNER_APPROVAL` (`OPN-009`)**. |
| `SCR-10 Dialog Konfirmasi Keluar` | Konfirmasi keluar kontrakan (`K-05`) | **Pending owner approval** | **`PENDING_OWNER_APPROVAL` (`OPN-009`)** — Pola `AlertDialog` M3 untuk aksi destruktif (seperti Logout) tetap digunakan sesuai pedoman komponen, namun fitur keluar dari rumah belum masuk MVP. |
| Bottom Navigation v4 (`Beranda, Piket, Laporan, Profil` + FAB `Catat`) | Navigasi utama (`DEC-015`) | **Existing requirement** | **P0 (`RESOLVED` — `DEC-015`)** — Pemilik proyek menyetujui 4 destinasi (`Beranda`, `Piket`, `Laporan`, `Profil`) dengan **FAB "Catat"** (bukan tab ke-5); Riwayat `P0-9` tetap P0 dan diakses melalui `Laporan` dan/atau `Beranda`. *(Label master Figma `Catat` akan diselaraskan pada pembaruan Figma berikutnya)*. |

---

## 4. Pedoman UI/UX & Design System

Gaya visual: **Clean Flat Crisp Slate** (`DEC-012`, `DESIGN.md`) — clean, modern, minimal, light mode dominan, bright surfaces dengan kontras yang jelas, Material Design 3, dan flat design tanpa glassmorphism, decorative gradients, glow borders, maupun layered shadows berlebihan. Sumber kebenaran visual adalah Figma v4 (`UrunanAja v4 - Redesign`) yang diterjemahkan ke **Flutter Material 3** (`DEC-013`).

### Skema Warna (Token Material 3 — Disinkronkan dengan `DESIGN.md` / Figma v4 / `DEC-012`)

| Token | Nilai Hex | Penggunaan |
| :--- | :--- | :--- |
| Primary (`Primary Teal`) | `#0D9488` | Tombol utama, FAB, tab aktif, aksen interaktif |
| Primary Dark | `#0F766E` | Aksen teal gelap / state tekan |
| On Primary | `#FFFFFF` | Teks di atas primary |
| Primary Container | `#CCF2ED` | Highlight, pill brand, chip/container terpilih |
| On Primary Container | `#0F172A` | Teks di atas primary container |
| App Background | `#F8FAFC` | Latar utama bright surface |
| Card Surface | `#FFFFFF` | Kartu, input field, dialog, bottom navigation |
| Border / Outline | `#E2E8F0` | Garis tepi kartu `1px`–`1.5px` dan divider |
| On Surface (`Slate 900`) | `#0F172A` | Teks utama dan hero card gelap |
| On Surface Variant (`Slate 500`) | `#64748B` | Teks sekunder dan metadata |
| Success | `#10B981` | Status lunas (`#ECFDF5` bg, `#A7F3D0` border, `#047857` text, dengan ikon centang) |
| Warning | `#F59E0B` | Status menunggu konfirmasi (`#FFFBEB` bg, `#FDE68A` border, `#B45309` text, dengan ikon jam) |
| Error | `#EF4444` | Status belum bayar & error (`#FEF2F2` bg, `#FECACA` border, `#B91C1C` text, dengan ikon peringatan) |
| Info | `#245B9A` | Informasi tambahan |

- Kontras seluruh pasangan teks dan latar wajib minimal 4.5:1 sesuai WCAG 2.1 AA (dan diuji ulang terhadap palet final).
- Warna tidak boleh menjadi satu-satunya pembeda status. Setiap status wajib memiliki ikon Material dan teks.

### Tipografi

- **Font**: Inter (`google_fonts`) untuk seluruh teks (`DEC-001`), agar jelas dibaca di layar kecil.
- **Skala Referensi Figma v4** (diterjemahkan ke `TextTheme` M3 Flutter): Nominal display 32–36 px (`tabularFigures()`), Headline 24–32 px, Section heading 18–20 px, Top bar 17 px, Card title & CTA 15–16 px, Body & input 13–14 px, Label/status/metadata 11–12 px, Compact badge 10 px.
- **Aksesibilitas & Font Scaling (`DEC-009` & `OPN-010`)**: Ukuran kecil (10–12 px) pada mock Figma v4 tidak otomatis aman untuk semua ukuran teks; implementasi Flutter wajib mendukung pembesaran teks hingga **200%** tanpa clipping dan mengikuti ketetapan final `OPN-010` (`14sp` vs `12sp` untuk keterangan pendukung).
- **Format Nominal**: `Rp 125.000` dengan pemisah ribuan titik dan `FontFeature.tabularFigures()` (hindari singkatan `-Rp45rb` dari mock pada transaksi produksi).

### Aturan Komponen

- **Target sentuh minimal 48dp** untuk seluruh tombol, chip interaktif, ikon aksi, dan item daftar (perluas area sentuh jika ukuran visual mock Figma < 48dp).
- **Layout & Sudut membulat (acuan frame 412 × 917 dp, margin 20 dp, content width 372 dp)**: tombol utama/sekunder 54 dp (radius 16 dp), input 14 dp, chip 14 dp, row transaksi 16 dp, card besar/hero/dialog 20–24 dp.
- **Elevasi**: flat design (`elevation: 0`) dengan border `1px` `#E2E8F0`. Tidak menggunakan glassmorphism, decorative gradients, atau shadow berlapis.
- **Navigasi ibu jari**: tombol aksi utama berada di sepertiga bawah layar. Susunan bottom navigation mengikuti keputusan resmi **`DEC-015`** (**4 destinasi: `Beranda`, `Piket`, `Laporan`, `Profil`**) dengan **FAB `"Catat"`** untuk Catat Pengeluaran (bukan tab kelima).
- **Status transaksi** (wajib ikon Material — bukan emoji — teks, dan warna):
  - Lunas: ikon centang, teks "Lunas".
  - Menunggu konfirmasi: ikon jam, teks "Menunggu konfirmasi".
  - Belum bayar: ikon peringatan, teks "Belum bayar".
  - Menunggu sinkron (offline): ikon awan dengan garis, teks "Menunggu sinkron".
- **Tombol bahaya** (misal keluar rumah, logout) selalu memakai dialog konfirmasi.
- **Form**: label selalu terlihat di atas input (bukan hanya placeholder). Pesan error muncul di bawah input dengan ikon dan teks.

### Nuansa dan Vibe

- Bersih, ramah, dan tenang, seperti aplikasi catatan keuangan rumah tangga yang dapat dipercaya.
- Animasi halus dan singkat (150–250 ms) hanya untuk umpan balik, misalnya saat Tandai Selesai.
- Tidak memakai elemen dekoratif berlebihan. Konten dan kejelasan informasi diutamakan.

---

## 5. Pembagian Hak Akses Pengguna

Aplikasi ini memiliki login. Hak akses ditentukan oleh peran di dalam rumah (`role` pada dokumen anggota) dan dijaga oleh Firebase Security Rules.

| Menu / Fitur | Belum Login | Anggota | Koordinator & Bendahara (Bima) |
| :--- | :---: | :---: | :---: |
| Splash dan Login | ✅ | ✅ | ✅ |
| Buat dan gabung rumah | ❌ | ✅ | ✅ |
| Beranda (saldo pribadi) | ❌ | ✅ | ✅ |
| Buat split bill | ❌ | ✅ | ✅ |
| Lampiran foto struk | ❌ | ✅ | ✅ |
| Detail transaksi | ❌ | ✅ (rumah sendiri) | ✅ (rumah sendiri) |
| Tandai "Sudah Bayar" (langkah 1) | ❌ | ✅ (utang sendiri) | ✅ |
| Konfirmasi "Diterima" (langkah 2) | ❌ | ✅ (piutang sendiri) | ✅ (seluruh piutang rumah) |
| Papan piket: lihat | ❌ | ✅ | ✅ |
| Papan piket: Tandai Selesai | ❌ | ✅ (tugas sendiri) | ✅ (seluruh tugas) |
| Papan piket: buat ulang rotasi | ❌ | ❌ | ✅ |
| Riwayat dengan filter | ❌ | ✅ | ✅ |
| Ekspor CSV dan PDF (P2) | ❌ | ✅ (data sendiri) | ✅ (seluruh rumah) |
| Kirim pengingat atau nudge (P2) | ❌ | ❌ | ✅ |
| Buat ulang kode undangan | ❌ | ❌ | ✅ |
| Pengaturan profil | ❌ | ✅ | ✅ |

- Pengguna tidak dapat melihat data rumah lain. Batasan ini diterapkan lewat Firebase Security Rules dan verifikasi token di Cloud Functions.
- Akses ke data rumah hanya diberikan jika dokumen anggota ada di `households/{hid}/members/{uid}`.

---

## 6. Alur Kerja dan Fitur Utama

Setiap fitur memiliki cara kerja, aturan sistem, user stories beserta kriteria penerimaan, dan skenario pengujian (positif, negatif, offline, dan kegagalan jaringan). Status pengujian awal selalu "belum diuji" sampai ada bukti pengujian.

### A. Autentikasi dan Masuk (P0-1)

**User Story**: Sebagai pengguna baru, saya ingin mendaftar dan masuk dengan email atau Google agar saya bisa mengakses rumah saya.

1. **Cara Kerja**:
   1. Pengguna membuka aplikasi, Splash memeriksa sesi.
   2. Pada Login, pengguna memilih "Masuk dengan Google" atau mengisi email dan kata sandi.
   3. Setelah berhasil, aplikasi mengambil ID Token Firebase dan memeriksa apakah pengguna sudah memiliki rumah.
   4. Jika belum, diarahkan ke `/rumah/setup`. Jika sudah, diarahkan ke `/beranda`.
2. **Aturan Sistem**:
   - Email harus berformat valid dan kata sandi minimal 8 karakter.
   - Akun email wajib verifikasi email sebelum dapat membuat atau bergabung rumah [OPEN] konfirmasi kebijakan verifikasi.
   - Pesan error bersifat umum untuk kredensial salah (tidak membocorkan apakah email terdaftar).

**Kriteria Penerimaan**:
- MUST: pengguna dapat masuk dengan Google dan email dalam waktu 3 ketukan atau kurang dari layar login.
- MUST: sesi tersimpan sehingga pengguna tidak perlu login ulang setiap membuka aplikasi.
- MUST: tombol masuk memiliki tinggi minimal 48dp.

**Skenario Pengujian**:

| Jenis | Skenario | Hasil yang Diharapkan |
| :--- | :--- | :--- |
| Positif | Login Google dengan akun valid | Masuk ke `/rumah/setup` atau `/beranda` |
| Negatif | Kata sandi salah | Pesan "Email atau kata sandi belum sesuai" |
| Negatif | Format email tidak valid | Pesan error di bawah input |
| Offline | Login saat tanpa internet | Pesan "Koneksi belum tersedia, coba lagi nanti" tanpa crash |
| Kegagalan jaringan | Timeout saat verifikasi | Retry otomatis (lihat bagian G) lalu pesan ramah |

### B. Buat dan Gabung Rumah via Kode Undangan (P0-2)

**User Story**: Sebagai Bima, saya ingin membuat rumah dan membagikan kode undangan agar Dinda dan teman lainnya bisa bergabung.

1. **Cara Kerja**:
   1. Pengguna memilih "Buat Rumah" dan mengisi nama rumah. Sistem membuat rumah dengan kode undangan 6 karakter dan menjadikan pembuat sebagai koordinator.
   2. Atau pengguna memilih "Gabung Rumah" dan memasukkan kode 6 karakter. Sistem memvalidasi kode lewat Cloud Function.
   3. Setelah berhasil, pengguna masuk ke `/beranda` rumah tersebut.
2. **Aturan Sistem**:
   - Nama rumah wajib 3 sampai 40 karakter.
   - Kode undangan terdiri dari 6 karakter huruf besar dan angka. Karakter membingungkan (0, O, 1, I) tidak digunakan agar mudah dibaca.
   - Kode dibuat acak dan unik dengan pemeriksaan sebelum disimpan.
   - Satu pengguna dapat tergabung ke lebih dari satu rumah [OPEN] konfirmasi kebutuhan.
   - Kode tidak valid menghasilkan 404 dengan pesan "Kode undangan tidak ditemukan. Mohon periksa kembali."

**Kriteria Penerimaan**:
- MUST: kode 6 karakter dibuat otomatis dan dapat disalin.
- MUST: anggota baru yang memasukkan kode valid langsung masuk ke rumah.
- MUST: kode yang salah menampilkan pesan sopan tanpa mengosongkan input.

**Skenario Pengujian**:

| Jenis | Skenario | Hasil yang Diharapkan |
| :--- | :--- | :--- |
| Positif | Buat rumah dengan nama valid | Rumah dibuat, kode 6 karakter tampil |
| Positif | Gabung dengan kode valid | Masuk ke beranda rumah |
| Negatif | Nama rumah kurang dari 3 karakter | Error validasi di bawah input |
| Negatif | Kode 5 karakter | Error "Kode harus 6 karakter" |
| Negatif | Kode tidak ada | HTTP 404, pesan sopan |
| Offline | Gabung saat offline | Tombol nonaktif dengan pesan "Menunggu koneksi" |
| Kegagalan jaringan | Server 500 | Retry dengan backoff, lalu pesan error ramah |

### C. Split Bill: Catat Pengeluaran (P0-3)

**User Story**: Sebagai Bima, saya ingin mencatat belanja bersama dan membagi biayanya agar setiap orang tahu berapa yang harus dibayar.

1. **Cara Kerja**:
   1. Pengguna menekan FAB "Catat" dari beranda.
   2. Mengisi nominal total (angka rupiah), kategori (Makanan, Kebersihan, Listrik dan Air, Lainnya), nama toko (opsional, bisa dari LBS), dan tanggal.
   3. Memilih pembayar utama (default pengguna yang login).
   4. Memilih mode pembagian: "Bagi Rata" (semua anggota terpilih) atau "Pilih Anggota / Kustom" (tentukan share per anggota).
   5. Sistem menampilkan pratinjau pembagian per orang. Pengguna menekan Simpan.
   6. Sistem membuat transaksi dan dokumen utang (`debts`) secara atomik (`DEC-019`), menghasilkan utang untuk setiap anggota yang memiliki share > 0 selain pembayar, dan mengirim notifikasi tagihan baru.
2. **Aturan Sistem**:
   - Nominal wajib lebih dari nol. Nilai 0 atau negatif ditolak dengan pesan "Nominal harus lebih dari Rp 0".
   - Nominal disimpan dalam satuan rupiah bulat (integer), tanpa desimal.
   - **Mode Bagi Rata (Equal Split)**: Pembayar utama wajib selalu ikut serta dalam pembagian. Bagian dasar = total dibagi jumlah peserta, dibulatkan ke bawah. Selisih pembulatan dibebankan kepada pembayar utama:
     $$\text{share}_{\text{payer}} = \text{base} + \text{remainder}, \quad \text{share}_{\text{others}} = \text{base}$$
     Contoh: total Rp 100.000, 3 peserta. Bagian dasar Rp 33.333 per orang. Selisih Rp 1 ditambahkan ke bagian pembayar utama sehingga pembayar menanggung Rp 33.334, dan dua anggota lain masing-masing Rp 33.333.
   - **Mode Pilih Anggota / Custom Split (`DEC-020`, Resolusi `OPN-019` Opsi A)**:
     - Pembayar utama diperbolehkan memiliki share **Rp 0** (kasus murni menalangi belanjaan anggota lain / titip belanja).
     - Pembayar utama **wajib selalu tercantum** dalam daftar `participants` dan sebagai `payerUid` pada dokumen transaksi.
     - Total akumulasi seluruh share peserta wajib tepat sama dengan total pengeluaran (`amountTotal`).
     - Peserta dengan share Rp 0 **tidak menghasilkan dokumen utang (`debts`)**.
     - Dilarang membuat dokumen debt dengan nominal Rp 0.
     - Pembayar utama tidak pernah memiliki utang kepada dirinya sendiri (*no self-debt*, `fromUid != toUid`).
     - Contoh custom split: Total transaksi Rp 150.000: Anggota A (pembayar) share Rp 0, Anggota B share Rp 75.000, Anggota C share Rp 75.000. Dokumen debt yang terbentuk: B ke A Rp 75.000, C ke A Rp 75.000. Dokumen debt untuk A tidak dibuat.
   - Pilih anggota minimal 1 orang selain pembayar yang memiliki share > 0. Jika tidak ada, tampilkan error.
   - Nama toko maksimal 60 karakter. Kategori wajib dipilih.

**Kriteria Penerimaan**:
- MUST: nominal 0 atau negatif tidak dapat disimpan.
- MUST: pratinjau pembagian menampilkan jumlah per orang sebelum disimpan.
- MUST: selisih pembulatan pada bagi rata selalu masuk ke pembayar utama dan total pembagian sama dengan total transaksi.
- MUST: pada custom split, pembayar boleh share Rp 0, tetap tercantum di participants, total share tepat sama dengan total transaksi, dan tidak dibuatkan dokumen debt Rp 0 (`DEC-020`).
- MUST: transaksi tercatat dalam waktu di bawah 60 detik dari awal hingga simpan (diukur pada uji usability).

**Skenario Pengujian**:

| Jenis | Skenario | Hasil yang Diharapkan |
| :--- | :--- | :--- |
| Positif | Bagi rata Rp 100.000 untuk 3 orang | Pembayar Rp 33.334, lainnya Rp 33.333 |
| Positif | Pilih 2 dari 4 anggota | Hanya 2 utang terbentuk |
| Positif | Custom split: pembayar share Rp 0 (total Rp 150.000, B Rp 75.000, C Rp 75.000) | Transaksi tercatat, terbentuk 2 debt (B dan C ke pembayar), tidak ada debt Rp 0 untuk pembayar (`DEC-020`) |
| Negatif | Nominal 0 | Ditolak, pesan "Nominal harus lebih dari Rp 0" |
| Negatif | Nominal negatif | Ditolak |
| Negatif | Total share custom split tidak sama dengan nominal total | Ditolak, pesan "Total pembagian harus sama dengan total transaksi" |
| Negatif | Pilih anggota tanpa peserta | Error validasi |
| Offline | Simpan saat offline | Transaksi masuk antrean dengan status "Menunggu sinkron" |
| Kegagalan jaringan | Server 500 saat simpan | Retry eksponensial, data tidak hilang, pesan ramah |

### D. Foto Struk: Kamera dan Galeri (P0-4)

**User Story**: Sebagai Bima, saya ingin melampirkan foto struk agar anggota bisa memastikan belanjaan.

1. **Cara Kerja**:
   1. Dari form split bill, pengguna memilih "Tambah Struk".
   2. Memilih "Kamera" atau "Galeri".
   3. Foto dikompresi di Isolate hingga maksimal 500 KB, dengan resolusi sisi terpanjang 1280 px.
   4. Pratinjau tampil. Pengguna dapat mengganti atau menghapus foto.
   5. Saat transaksi disimpan, foto diunggah ke Firebase Storage pada jalur `households/{hid}/receipts/{txId}.jpg`.
2. **Aturan Sistem**:
   - Ukuran hasil kompresi maksimal 512.000 byte (500 KB).
   - Format yang diterima: JPEG dan PNG. Hasil akhir disimpan sebagai JPEG.
   - Izin kamera dan galeri diminta saat fitur pertama kali digunakan. Penolakan izin menampilkan penjelasan singkat dan jalan keluar ke pengaturan.
   - Foto tidak wajib. Transaksi dapat disimpan tanpa struk.
   - Kompresi maksimal 1 detik pada perangkat rujukan [OPEN] definisi perangkat rujukan.

**Kriteria Penerimaan**:
- MUST: setiap foto hasil kompresi berukuran di bawah atau sama dengan 500 KB.
- MUST: kompresi tidak memblokir antarmuka (berjalan di Isolate).
- SHOULD: kompresi selesai dalam 1 detik.

**Skenario Pengujian**:

| Jenis | Skenario | Hasil yang Diharapkan |
| :--- | :--- | :--- |
| Positif | Foto kamera 4 MB | Hasil di bawah 500 KB, pratinjau tampil |
| Positif | Pilih dari galeri | Foto terlampir |
| Negatif | Izin kamera ditolak | Penjelasan dan tombol ke pengaturan |
| Negatif | File bukan gambar | Ditolak dengan pesan ramah |
| Offline | Foto disimpan saat offline | Foto disimpan lokal, unggah saat sinyal kembali |
| Kegagalan jaringan | Unggah gagal dua kali | Antrean retry, status "Menunggu sinkron" |

### E. Konfirmasi Pelunasan Dua Langkah dan Saldo (P0-5, P0-6)

**User Story**: Sebagai Dinda, saya ingin menandai sudah membayar, lalu Bima mengonfirmasi agar saldo kami akurat.

1. **Cara Kerja (Transfer Manual)**:
   1. **Langkah 1 (pihak berutang)**: Dinda membuka detail transaksi dan menekan "Saya Sudah Bayar". Status utang berubah menjadi "Menunggu konfirmasi". Waktu pembayaran dicatat menggunakan server timestamp (`paidMarkedAt`). Bukti transfer tidak diwajibkan dalam MVP (`DEC-007`).
   2. **Langkah 2 (pihak penerima)**: Bima menerima notifikasi, membuka detail, lalu menekan "Konfirmasi Diterima". Status berubah menjadi "Lunas", waktu konfirmasi dicatat dengan server timestamp (`confirmedAt`), dan saldo kedua pihak terperbarui secara reaktif. Status "Lunas" bersifat final dan terkunci (*immutable*).
   3. **Batasan Transisi MVP**: Alur settlement pada MVP dikunci murni **dua transisi sah** (`belum_bayar` $\rightarrow$ `menunggu_konfirmasi` $\rightarrow$ `lunas`) tanpa alur penolakan/rollback ("Tolak") pada Security Rules untuk mencegah risiko osilasi status. Apabila uang belum diterima, penerima tidak menekan tombol konfirmasi (status tetap "Menunggu konfirmasi"), dan konfirmasi diselesaikan melalui komunikasi personal. Alur dispute/rejection formal ditunda ke pasca-MVP.
2. **Aturan Sistem**:
   - Saldo hanya berubah setelah langkah 2 (konfirmasi penerima / status `lunas`). Langkah 1 tidak mengubah saldo.
   - Saldo hutang-piutang per anggota dihitung secara dinamis dan reaktif dari stream agregasi koleksi `debts` yang belum lunas (`status != 'lunas'`).
   - Hanya pihak penerima (`toUid`) yang dapat mengonfirmasi. Pihak berutang (`fromUid`) dilarang keras mengonfirmasi pembayarannya sendiri (*anti self-confirmation*).
   - Seluruh pembaruan timestamp settlement wajib menggunakan waktu server Firestore (`request.time`).
   - **Arsitektur Transaksi MVP (`DEC-019`)**: Pembuatan transaksi induk dan dokumen utang anak ditulis secara atomik melalui **Client Atomic Write** (Firestore `WriteBatch`). Validasi bisnis (pencocokan total share dan nominal debt) ditegakkan di Domain Layer. Diterima kompromi risiko residual terhadap modifikasi client pada lingkungan MVP kos tertutup. Pendekatan Server-Authoritative via Cloud Functions ditunda ke pasca-MVP untuk menjaga kuota gratis Spark tanpa aktivasi Firebase Blaze (`DEC-010`).

**Kriteria Penerimaan**:
- MUST: saldo tidak berubah sebelum konfirmasi penerima (`status == 'lunas'`).
- MUST: pihak berutang tidak dapat mengonfirmasi pelunasannya sendiri (diuji lewat Security Rules, `permission-denied`).
- MUST: setiap langkah tampil dengan ikon dan teks status.
- MUST: seluruh transisi di luar alur 2-langkah sah ditolak oleh Security Rules.

**Skenario Pengujian**:

| Jenis | Skenario | Hasil yang Diharapkan |
| :--- | :--- | :--- |
| Positif | Dinda tandai bayar, Bima konfirmasi | Status "Lunas", saldo berubah secara reaktif |
| Negatif | Percobaan transisi ilegal atau rollback (mis. tolak kembali ke `belum_bayar`) | Ditolak oleh Security Rules (`permission-denied`) |
| Negatif | Dinda mencoba konfirmasi sendiri | Ditolak oleh Security Rules (`permission-denied`) |
| Negatif | Bima menekan konfirmasi dua kali | Ditolak / Idempotent (status sudah `lunas`, tidak dapat diubah lagi) |
| Offline | Dinda tandai bayar saat offline | Status "Menunggu sinkron", sinkron saat online |
| Kegagalan jaringan | Konfirmasi timeout | Retry dengan backoff, tidak ada saldo ganda |

### F. Notifikasi: Tagihan Baru dan Pengingat (P0-7)

**User Story**: Sebagai Dinda, saya ingin diberi tahu saat ada tagihan baru dan diingatkan dengan sopan jika belum membayar.

1. **Cara Kerja**:
   1. Saat transaksi disimpan, Cloud Function mengirim push FCM ke setiap anggota yang berutang: "Ada tagihan baru di rumah {nama rumah}, sebesar {nominal}. Mohon dicek ya, terima kasih."
   2. Scheduler harian memeriksa utang berstatus belum bayar. Pada hari ke-3 dan hari ke-7 sejak tagihan dibuat, dikirim pengingat sopan.
   3. Jika notifikasi diketuk, aplikasi membuka `/transaksi/:id`.
2. **Aturan Sistem**:
   - Pengingat hari ke-3 dan ke-7 hanya dikirim jika utang masih belum bayar atau menunggu konfirmasi.
   - Pesan pengingat sopan, tidak mengandung kata menekan atau ancaman.
   - Pengguna dapat mematikan pengingat di pengaturan, kecuali tagihan baru `[OPEN]` kebijakan notifikasi wajib.
   - Pengingat harian tugas piket pukul 07.00 WIB (`[OPEN]` `OPN-004` konfirmasi penambahan dari SRS).
   - Zona waktu acuan: Asia/Jakarta (WIB).

**Contoh Teks Pengingat**:
- Hari ke-3: "Halo, sekadar mengingatkan dengan ramah, tagihan {nama toko} sebesar {nominal} di rumah {nama rumah} belum tercatat lunas. Terima kasih atas perhatiannya."
- Hari ke-7: "Halo, mohon maaf mengganggu. Tagihan {nama toko} sebesar {nominal} masih menunggu pelunasan. Mohon dicek kembali saat sempat, terima kasih."

**Kriteria Penerimaan**:
- MUST: push tagihan baru diterima dalam waktu 30 detik setelah transaksi disimpan (sinyal normal).
- MUST: pengingat hari ke-3 dan ke-7 terkirim tepat satu kali per hari.
- MUST: teks notifikasi berbahasa Indonesia yang sopan.

**Skenario Pengujian**:

| Jenis | Skenario | Hasil yang Diharapkan |
| :--- | :--- | :--- |
| Positif | Transaksi baru disimpan | Push diterima anggota berutang |
| Positif | Utang masih belum bayar pada hari ke-3 | Pengingat terkirim |
| Negatif | Utang sudah lunas pada hari ke-3 | Pengingat tidak terkirim |
| Negatif | Token FCM tidak valid | Token dihapus, error tercatat di log |
| Offline | Perangkat offline saat push | Push ditampilkan saat kembali online |
| Kegagalan jaringan | Cloud Function gagal kirim | Percobaan ulang pada jadwal berikutnya |

### G. Penagihan via WhatsApp, SMS, dan Telepon (P1-6)

**User Story**: Sebagai Bima, saya ingin menagih anggota lewat WhatsApp, SMS, atau telepon dengan pesan yang sudah disiapkan agar tidak canggung.

1. **Cara Kerja**:
   1. Di detail transaksi, Bima memilih anggota yang belum bayar.
   2. Memilih WhatsApp, SMS, atau Telepon.
   3. Untuk WhatsApp dan SMS, aplikasi membuka aplikasi tujuan dengan teks pesan sudah terisi. Pengguna tetap menekan kirim sendiri.
   4. Untuk Telepon, aplikasi membuka aplikasi panggilan dengan nomor tujuan.
2. **Aturan Sistem**:
   - Aplikasi tidak mengirim pesan secara otomatis tanpa persetujuan pengguna.
   - Nomor telepon tujuan harus tersimpan di profil dan berformat Indonesia (diawali 08 atau +62).
   - Tombol WhatsApp nonaktif jika aplikasi WhatsApp tidak terpasang, dengan pesan penjelasan.
   - Pesan penagihan memakai bahasa sopan (lihat Bab 9).

**Kriteria Penerimaan**:
- MUST: teks pesan WhatsApp dan SMS sudah terisi dengan nominal dan nama rumah.
- MUST: pengguna selalu menekan kirim sendiri.
- MUST: nomor yang tidak valid menampilkan error sebelum membuka aplikasi.

**Skenario Pengujian**:

| Jenis | Skenario | Hasil yang Diharapkan |
| :--- | :--- | :--- |
| Positif | Tagih via WhatsApp | WhatsApp terbuka dengan teks terisi |
| Positif | Tagih via telepon | Aplikasi telepon terbuka dengan nomor |
| Negatif | Nomor kosong | Error "Nomor belum tersedia" |
| Negatif | WhatsApp tidak terpasang | Pesan ramah dan opsi SMS |
| Offline | Tagih saat offline | Aplikasi eksternal tetap terbuka (tidak bergantung internet) |
| Kegagalan jaringan | Tidak berlaku langsung | Diuji pada skenario pembuka aplikasi eksternal |

### H. Jadwal Piket Rotasi Mingguan (P0-8)

**User Story**: Sebagai Dinda, saya ingin tahu jadwal piket saya minggu ini agar tidak tumpang tindih dengan teman.

1. **Cara Kerja**:
   1. Setiap Senin pukul 00.00 WIB, Cloud Function membuat jadwal minggu tersebut.
   2. Anggota diurutkan berdasarkan urutan bergabung. Urutan diputar setiap minggu (round-robin): minggu ke-n, anggota pada indeks (n mod jumlah anggota) mendapat tugas utama.
   3. Papan piket menampilkan tugas dan status per anggota.
   4. Anggota yang bertugas menekan "Tandai Selesai". Status berubah menjadi "Selesai" dengan ikon centang.
2. **Aturan Sistem**:
   - Satu tugas piket hanya dimiliki satu anggota per minggu.
   - Jenis tugas: Cuci piring, Sapu dan pel, Buang sampah, Bersihkan kamar mandi (daftar dapat diubah koordinator [OPEN] daftar tetap atau dinamis).
   - Hanya anggota yang bertugas atau koordinator yang dapat menandai selesai.
   - Koordinator dapat membuat ulang rotasi minggu berjalan.

**Kriteria Penerimaan**:
- MUST: rotasi berpindah tanpa anggota mendapat tugas yang sama dua minggu berturut-turut (bila jumlah anggota lebih dari satu).
- MUST: tombol Tandai Selesai berada dalam zona ibu jari dan minimal 48dp.
- MUST: status selesai memakai ikon dan teks.

**Skenario Pengujian**:

| Jenis | Skenario | Hasil yang Diharapkan |
| :--- | :--- | :--- |
| Positif | Anggota menandai selesai | Status "Selesai" dengan ikon centang |
| Positif | Pergantian minggu | Rotasi bergeser satu indeks |
| Negatif | Anggota lain menekan selesai | Ditolak (HTTP 403) |
| Negatif | Rumah hanya 1 anggota | Tugas tetap ke satu orang, tanpa error |
| Offline | Tandai selesai saat offline | Status "Menunggu sinkron" |
| Kegagalan jaringan | Server 500 | Retry dan pesan ramah |

### I. Riwayat dengan Filter (P0-9)

**User Story**: Sebagai Bima, saya ingin menyaring riwayat transaksi agar mudah mencari pengeluaran tertentu.

1. **Cara Kerja**:
   1. Halaman **Laporan** (`/laporan`) — serta akses cepat `"Lihat Semua"` dari bagian transaksi pada **Beranda** (`/beranda`) — menampilkan daftar riwayat transaksi terbaru (`P0-9`, tetap prioritas P0).
   2. Pengguna membuka panel filter: rentang tanggal, kategori, pembayar, dan status (Lunas, Menunggu konfirmasi, Belum bayar).
   3. Daftar diperbarui sesuai filter. Filter aktif tampil sebagai chip yang bisa dihapus.
2. **Aturan Sistem**:
   - Rentang tanggal maksimal 12 bulan per pencarian.
   - Daftar dimuat per halaman (20 item) dengan cursor.
   - Tanggal awal tidak boleh setelah tanggal akhir.

**Kriteria Penerimaan**:
- MUST: setiap kombinasi filter menampilkan hasil yang sesuai.
- MUST: kondisi kosong menampilkan pesan dan ikon yang jelas.
- SHOULD: hasil filter tampil dalam waktu 2 detik (P95).

**Skenario Pengujian**:

| Jenis | Skenario | Hasil yang Diharapkan |
| :--- | :--- | :--- |
| Positif | Filter kategori Makanan | Hanya transaksi Makanan |
| Positif | Filter status Lunas | Hanya transaksi lunas |
| Negatif | Tanggal awal setelah tanggal akhir | Error validasi |
| Negatif | Filter tanpa hasil | Pesan "Tidak ada transaksi sesuai filter" |
| Offline | Buka riwayat offline | Data cache tampil dengan label "Data terakhir disinkron" |
| Kegagalan jaringan | Muat halaman berikutnya gagal | Tombol Muat Lagi dengan retry |

### J. REST API, DTO, dan Token JWT Firebase (P1-1)

**User Story**: Sebagai tim pengembang, saya ingin klien dan server berkomunikasi lewat REST API yang terstruktur dan terautentikasi agar logika bisnis terpusat.

1. **Cara Kerja**:
   1. Aplikasi mengirim permintaan HTTPS ke Cloud Functions dengan header `Authorization: Bearer <ID Token Firebase>`.
   2. Server memverifikasi token dengan Firebase Admin SDK, lalu memeriksa keanggotaan rumah.
   3. Server memvalidasi DTO request, menjalankan logika, dan mengembalikan DTO response.
2. **Aturan Sistem**:
   - Seluruh endpoint kecuali penanda kesehatan memerlukan token.
   - Token kedaluwarsa menghasilkan 401. Klien meminta token baru lalu mencoba ulang satu kali.
   - Body JSON dipetakan ke DTO Dart yang memiliki `fromJson` dan `toJson`.
   - Seluruh komunikasi wajib TLS (HTTPS).
   - Parsing JSON besar dilakukan di Isolate (lihat bagian K).

### K. Penanganan Offline, Timeout, Retry, dan Error (P1-2)

**User Story**: Sebagai Dinda, saya ingin aplikasi tetap bisa dipakai di pasar meskipun sinyal buruk.

1. **Cara Kerja**:
   - Firestore offline persistence aktif untuk baca data dan antre tulis. Status "Menunggu sinkron" ditampilkan pada data yang belum terkirim.
   - Untuk REST API, klien menerapkan retry exponential backoff: percobaan 1 setelah 1 detik, percobaan 2 setelah 2 detik, percobaan 3 setelah 4 detik, lalu gagal.
   - Timeout koneksi 8 detik (sesuai target respon P95 2 detik ditambah margin jaringan). [OPEN] nilai final timeout dari hasil uji.
   - Operasi POST yang dapat diulang dikirim dengan header `Idempotency-Key` agar tidak terjadi duplikasi.
2. **Pemetaan Error**:

| Kode | Arti | Perilaku Klien |
| :--- | :--- | :--- |
| 400 | Validasi input gagal | Tampilkan pesan validasi di form, tidak retry |
| 401 | Token tidak valid atau kedaluwarsa | Refresh token sekali, lalu arahkan ke login bila gagal |
| 403 | Bukan anggota atau tidak berhak | Pesan "Anda tidak memiliki akses" |
| 404 | Data atau kode tidak ditemukan | Pesan sopan sesuai konteks |
| 409 | Konflik (misal konfirmasi ganda) | Muat ulang data, beri tahu status terbaru |
| 429 | Terlalu banyak permintaan | Tunggu lalu retry |
| 500 | Kesalahan server | Retry dengan backoff, lalu pesan ramah |
| Timeout dan tidak ada jaringan | Koneksi terputus | Antre dan tampilkan status "Menunggu sinkron" |

- Tidak ada retry untuk 400, 401 (setelah refresh gagal), 403, dan 404.

**Kriteria Penerimaan**:
- MUST: setiap error menampilkan pesan ramah berbahasa Indonesia, tanpa kode teknis.
- MUST: data yang sudah diisi tidak hilang saat terjadi error.
- MUST: retry tidak melebihi 3 kali percobaan tambahan.

**Skenario Pengujian**:

| Jenis | Skenario | Hasil yang Diharapkan |
| :--- | :--- | :--- |
| Positif | Respons normal | Data tampil |
| Negatif | 401 saat token kedaluwarsa | Refresh lalu berhasil |
| Negatif | 404 | Pesan sopan, tidak retry |
| Negatif | 500 tiga kali berturut | Pesan ramah setelah retry habis |
| Offline | Mode pesawat saat simpan | Antrean dan status "Menunggu sinkron" |
| Kegagalan jaringan | Timeout 8 detik | Retry backoff, tidak ada duplikasi |

### L. Proses Asynchronous Anti-ANR dan Isolate (P1-3)

**User Story**: Sebagai pengguna, saya ingin aplikasi tetap responsif saat memproses foto atau data besar.

1. **Cara Kerja**:
   - Seluruh operasi I/O (jaringan, Firestore, Storage) menggunakan `async` dan `await`. Tidak ada I/O di thread UI.
   - Kompresi gambar dan parsing JSON berukuran besar (lebih dari 200 item) dijalankan dengan `Isolate.run` atau `compute`.
   - Indikator muat (skeleton atau progress) tampil selama proses berjalan.
2. **Aturan Sistem**:
   - Tidak boleh ada pekerjaan berat di `build()` widget.
   - Setiap Future yang berjalan di layar wajib dibatalkan saat layar ditutup (cek `mounted`).
   - Tujuan: tidak ada ANR (Application Not Responding) pada uji beban normal.

**Kriteria Penerimaan**:
- MUST: tidak ada ANR pada uji kompresi 10 foto berurutan.
- MUST: antarmuka tetap dapat digulir saat parsing 500 transaksi.

**Skenario Pengujian**:

| Jenis | Skenario | Hasil yang Diharapkan |
| :--- | :--- | :--- |
| Positif | Kompresi satu foto | Selesai di Isolate, UI responsif |
| Negatif | Parsing JSON rusak | Error tertangkap, aplikasi tidak crash |
| Offline | Pemrosesan saat offline | Proses lokal tetap berjalan |
| Kegagalan jaringan | Unggah dihentikan di tengah | Future dibatalkan, tidak ada kebocoran memori |

### M. Lokasi untuk Mengisi Nama Toko (P1-4, SHOULD)

**User Story**: Sebagai Bima, saya ingin nama toko terbantu terisi dari lokasi saya agar lebih cepat mencatat, tetap dengan opsi ketik manual.

1. **Cara Kerja**:
   1. Pengguna menekan "Isi dari Lokasi" di form split bill.
   2. Aplikasi meminta izin lokasi saat pertama kali digunakan (akurasi perkiraan, bukan presisi tinggi).
   3. Koordinat didapat dan dikonversi menjadi saran nama tempat/area terdekat (`DEC-008`).
   4. Pengguna dapat memilih saran atau tetap mengetik manual.
2. **Aturan Sistem**:
   - Lokasi hanya diambil saat pengguna menekan tombol, tidak dilacak di latar belakang.
   - Koordinat tidak disimpan. Hanya nama toko yang disimpan.
   - Lokasi perangkat hanya membantu pengisian; nama toko wajib tetap bisa diisi secara manual (`DEC-008`). Penyedia data nama toko: `[OPEN]` pilihan teknis.
   - Jika izin ditolak, isi manual tetap tersedia.

**Kriteria Penerimaan**:
- MUST: pengguna dapat mengisi nama toko secara manual tanpa izin lokasi.
- SHOULD: saran nama toko tampil dalam 3 detik.

**Skenario Pengujian**:

| Jenis | Skenario | Hasil yang Diharapkan |
| :--- | :--- | :--- |
| Positif | Izin lokasi diberikan | Saran nama toko tampil |
| Negatif | Izin ditolak | Pesan dan input manual tetap tersedia |
| Offline | Tanpa internet | Input manual, pesan saran tidak tersedia |
| Kegagalan jaringan | Layanan lokasi gagal | Pesan ramah dan fallback manual |

### N. Sensor Shake dan Sensor Cahaya (P1-5, SHOULD — `[OPEN]` PENDING_SPECIFICATION)

> **Catatan Status (`OPN-006`)**: Sensor shake dan sensor cahaya **BELUM DISETUJUI** untuk implementasi (`PENDING_SPECIFICATION` pada `DECISIONS.md`). Tidak boleh menetapkan nilai ambang (misal 2,7g atau 10.000 lux) atau mengimplementasikan fitur sebelum spesifikasi disetujui.

**User Story**: Sebagai Dinda, saya ingin mencatat cepat saat tangan penuh belanjaan, dan layar tetap terbaca di bawah terik matahari.

1. **Rancangan Awal (Menunggu Spesifikasi Final)**:
   - **Shake**: Saat aplikasi aktif dan pengaturan shake dinyalakan, mengguncang perangkat membuka form "Catat Cepat" (`[OPEN]` lihat K-01).
   - **Cahaya**: Sensor cahaya membaca intensitas. Saat cahaya sangat terang (pasar outdoor), aplikasi mengaktifkan mode kontras tinggi secara otomatis (`[OPEN]` lihat K-02).
2. **Aturan Sistem**:
   - Ambang guncangan dan nilai lux berstatus `PENDING_SPECIFICATION` (`[OPEN]` lihat K-01 dan K-02).
   - Pembacaan sensor dihentikan saat aplikasi di latar belakang untuk menghemat baterai.
   - Jika perangkat tidak memiliki sensor, fitur otomatis nonaktif tanpa error.

**Kriteria Penerimaan**:
- MUST: sensor tidak memicu aksi saat perangkat diletakkan di meja.
- MUST: fitur dapat dimatikan dari pengaturan.
- SHOULD: guncangan memicu form dalam 1 detik.

**Skenario Pengujian**:

| Jenis | Skenario | Hasil yang Diharapkan |
| :--- | :--- | :--- |
| Positif | Guncang perangkat | Form Catat Cepat terbuka |
| Negatif | Perangkat diam di meja | Tidak ada aksi |
| Negatif | Perangkat tanpa sensor | Fitur nonaktif tanpa error |
| Offline | Sensor saat offline | Tetap berfungsi (lokal) |
| Kegagalan jaringan | Tidak berlaku | Tidak bergantung jaringan |

### O. State Lifecycle Form (P1-7)

**User Story**: Sebagai Dinda, saya ingin catatan yang sedang saya isi tidak hilang jika aplikasi tertutup mendadak atau telepon berdering.

1. **Cara Kerja**:
   - Setiap perubahan isian form disimpan sebagai draf lokal (`shared_preferences`) dengan debounce 500 ms.
   - Saat aplikasi masuk latar belakang (`AppLifecycleState.paused`), draf disimpan segera.
   - Saat dibuka kembali, form menanyakan "Lanjutkan catatan yang belum selesai?" dengan pilihan Lanjutkan atau Buang.
   - Setiap controller dibuang (`dispose`) saat layar ditutup. Pemulihan keadaan dilakukan lewat `RestorationMixin` untuk rotasi layar.
2. **Aturan Sistem**:
   - Draf dihapus setelah transaksi berhasil disimpan.
   - Draf hanya menyimpan data form, bukan data sensitif lain.

**Kriteria Penerimaan**:
- MUST: draf tidak hilang setelah aplikasi dipaksa tutup lalu dibuka kembali.
- MUST: controller tidak bocor (diuji dengan pemeriksaan dispose).

**Skenario Pengujian**:

| Jenis | Skenario | Hasil yang Diharapkan |
| :--- | :--- | :--- |
| Positif | Tutup aplikasi lalu buka | Dialog pemulihan draf tampil |
| Positif | Rotasi layar | Isian tetap ada |
| Negatif | Buang draf | Form kosong |
| Offline | Draf saat offline | Tetap tersimpan lokal |
| Kegagalan jaringan | Tidak berlaku langsung | Draf lokal independen dari jaringan |

### P. Ekspor CSV dan PDF (P2-1, SHOULD)

**User Story**: Sebagai Bima, saya ingin mengunduh laporan agar bisa dibagikan atau diarsipkan.

1. **Cara Kerja**: Dari halaman **Laporan** atau **Profil** (bagian ekspor P2), pengguna memilih format CSV atau PDF dan rentang tanggal. Berkas dibuat oleh Cloud Function dan tautan unduhan berlaku 15 menit.
2. **Aturan Sistem**:
   - Dinda hanya dapat mengekspor data dirinya. Bima dapat mengekspor seluruh rumah.
   - CSV memakai pemisah koma dan pengkodean UTF-8. Nominal ditulis angka tanpa simbol.
   - PDF memuat judul rumah, rentang tanggal, dan tabel transaksi.

### Q. Grafik Pengeluaran Bulanan (P2-2, SHOULD)

**User Story**: Sebagai Bima, saya ingin melihat tren pengeluaran per bulan.

1. **Cara Kerja**: Grafik batang per bulan pada 6 bulan terakhir, dikelompokkan per kategori.
2. **Aturan Sistem**: Data dihitung dari transaksi yang sudah tersimpan. Bila tidak ada data, tampilkan pesan kosong.

### R. Nudge: Pengingat Manual Maksimal Sekali per 24 Jam (P2-3, SHOULD)

**User Story**: Sebagai Bima, saya ingin mengingatkan anggota yang belum bayar tanpa harus menagih langsung.

1. **Cara Kerja**: Koordinator menekan "Kirim Pengingat" pada anggota yang belum bayar. Cloud Function mengirim push sopan.
2. **Aturan Sistem**:
   - Nudge maksimal sekali per 24 jam untuk setiap pasangan (penagih, berutang). Waktu terakhir disimpan di `lastNudgeAt`.
   - Permintaan kedua dalam 24 jam ditolak dengan HTTP 429 dan pesan "Pengingat sudah dikirim hari ini, mohon tunggu sebentar."
   - Nudge tidak boleh mengirim lebih dari satu pesan dalam satu jam (pembatasan tambahan).

---

## 7. Alur Navigasi & Arsitektur Layout

### Arsitektur Layout (Persisten)

- **Layout Autentikasi**: Splash, Login. Tanpa bottom navigation.
- **Layout Setup Rumah**: Buat atau Gabung Rumah. Tanpa bottom navigation.
- **Layout Utama**: AppBar sederhana di atas, konten di tengah, bottom navigation 4 destinasi (`Beranda`, `Piket`, `Laporan`, `Profil`) dengan **FAB "Catat"** untuk Catat Pengeluaran (bukan tab kelima) sesuai `DEC-015`. Riwayat transaksi (`P0-9`) diakses melalui halaman **Laporan** dan/atau bagian transaksi pada **Beranda**.
- **Layout Form**: Layar penuh dengan tombol aksi di bagian bawah (zona ibu jari) dan tombol kembali di AppBar.

### Bagan Alur (Flowchart)

```mermaid
flowchart TD
    A[Splash] --> B{Sesi login?}
    B -- Tidak --> C[Login]
    C --> D{Login berhasil?}
    D -- Tidak --> C
    D -- Ya --> E{Punya rumah?}
    B -- Ya --> E
    E -- Tidak --> F[Buat atau Gabung Rumah]
    F --> G{Kode valid?}
    G -- Tidak --> F
    G -- Ya --> H[Beranda]
    E -- Ya --> H
    H -- FAB Catat --> I[Form Split Bill]
    I --> J{Nominal lebih dari nol?}
    J -- Tidak --> I
    J -- Ya --> K[Kamera Struk opsional]
    K --> L[Simpan Transaksi]
    L --> M[Detail Transaksi]
    M --> N{Peran}
    N -- Dinda --> O[Tandai Sudah Bayar]
    O --> P[Menunggu Konfirmasi]
    N -- Bima --> Q[Konfirmasi Diterima]
    P --> Q
    Q --> R[Saldo Diperbarui]
    H -- Tab Piket --> S[Papan Piket]
    S --> T[Tandai Selesai]
    H -- Tab Laporan / Lihat Semua --> U[Laporan & Riwayat Berfilter P0-9]
    H -- Tab Profil --> V[Profil & Rumah]
```

---

## 8. Kebutuhan Non-Fungsional (SEO, Keamanan, & Performa)

Aplikasi mobile tidak menggunakan SEO web. Bagian ini memuat kebutuhan keamanan dan performa untuk kesiapan rilis.

### Performa

- **Respon P95**: maksimal 2 detik untuk operasi baca dan tulis umum (diukur di sinyal 4G normal).
- **Kompresi foto**: maksimal 1 detik.
- **Cold start**: maksimal 3 detik dari ikon diketuk hingga layar pertama tampil.
- **Ukuran APK**: [OPEN] target ukuran belum ditentukan dan akan diukur di Tahap 3.
- **Tidak ANR** pada uji beban normal (lihat bagian L).

### Aksesibilitas

- **Kontras**: minimal 4.5:1 untuk teks normal, sesuai WCAG 2.1 AA.
- **Target sentuh**: minimal 48dp untuk semua elemen interaktif.
- **Status non-warna**: setiap status memakai ikon dan teks (lihat bagian 4).
- **Dukungan pembaca layar**: setiap ikon dan tombol memiliki label semantik.
- **Ukuran font**: mengikuti pengaturan ukuran font sistem hingga **200%** tanpa memotong teks dan wajib diuji (`DEC-009`).

### Keamanan

- **Transport**: seluruh komunikasi menggunakan TLS (HTTPS).
- **Autentikasi**: Firebase Auth dengan token ID dan verifikasi token di server.
- **Isolasi data rumah**: Firebase Security Rules membatasi akses hanya untuk anggota rumah.
- **Validasi input**: validasi di klien dan server. Server menjadi sumber kebenaran.
- **Penyimpanan lokal**: data sensitif tidak disimpan dalam bentuk teks biasa. Token dikelola oleh Firebase SDK.
- **Izin Android**: hanya meminta izin kamera, galeri, lokasi, dan internet yang benar-benar diperlukan.

### Keandalan dan Offline

- Antrean tulis dan status "Menunggu sinkron" (lihat bagian K).
- Retry exponential backoff maksimal 3 kali.
- Tidak ada kehilangan data saat error jaringan.

### Lokalisasi

- Seluruh antarmuka berbahasa Indonesia.
- Mata uang Rupiah dengan format `Rp 125.000`.
- Zona waktu WIB (Asia/Jakarta).

---

## 9. Panduan Bahasa, Copywriting, & Data Dummy

- **Gaya Bahasa**: Sopan, hangat, dan jelas. Gunakan "Anda" atau sapaan netral. Hindari kata yang menekan atau menyalahkan.
- **Aturan kata**:
  - Gunakan "Mohon dicek", "Terima kasih", "Sekadar mengingatkan".
  - Hindari "Anda belum bayar!", "Segera lunasi sekarang", atau ancaman.
- **Instruksi Data Dummy**: Dilarang menggunakan "Lorem Ipsum". Gunakan data dummy berbahasa Indonesia yang relevan.

### Contoh Data Dummy

- **Rumah**: "Kontrakan Melati 12", kode undangan `MLT8KQ`.
- **Anggota**:
  - Bima Prasetyo (Koordinator & Bendahara).
  - Dinda Lestari (Anggota).
  - Rizky Ramadhan (Anggota).
  - Ayu Wulandari (Anggota).
- **Transaksi**:
  - "Belanja Pasar Minggu" di Pasar Tradisional Kebayoran, Rp 186.500, kategori Makanan, dibayar Bima, bagi rata 4 orang.
  - "Token Listrik" Rp 100.000, kategori Listrik dan Air, dibayar Dinda, dipilih 3 anggota.
  - "Sabun dan Pembersih Lantai" di Indomaret Jalan Melati, Rp 54.000, kategori Kebersihan.
- **Jadwal piket**: Senin Dinda cuci piring, Selasa Rizky buang sampah, Rabu Ayu sapu dan pel, Kamis Bima bersihkan kamar mandi.

---

## 10. Fondasi Teknis (Untuk Tim Pengembang / Programmer & AI)

- **Bahasa & Framework**: Flutter (stabil terbaru), Dart, Material 3.
- **Target Platform**: Android 10 (`minSdkVersion 29`) ke atas. iOS tidak termasuk.
- **Arsitektur**: Clean Architecture dengan Modular Feature Structure, Repository Pattern, dan MVVM menggunakan **Riverpod (`AsyncNotifier`)** sesuai `AGENTS.md`.
- **Struktur folder**:

```text
lib/
  core/
    network/        (klien HTTP, interceptor token, retry backoff)
    error/          (kelas Failure dan pemetaan error)
    theme/          (token Material 3, font Inter)
    utils/          (format Rupiah, validasi)
  features/
    auth/
      data/         (datasource Firebase Auth, DTO)
      domain/       (entitas, repository abstrak, use case)
      presentation/ (layar, ViewModel)
    household/
    expense/        (split bill, struk, detail)
    settlement/     (konfirmasi dua langkah, saldo)
    chore/          (papan piket)
    history/        (riwayat, filter, P2 ekspor dan grafik)
    notification/   (FCM)
    settings/
    sensors/        (shake dan cahaya)
    lbs/            (lokasi toko)
    telephony/      (WhatsApp, SMS, telepon)
```

- **Autentikasi**: Firebase Authentication (email dan kata sandi, Google Sign-In).
- **Basis data**: Cloud Firestore (NoSQL).
- **Penyimpanan berkas**: Firebase Storage untuk foto struk.
- **Notifikasi**: Firebase Cloud Messaging.
- **Logika server dan REST API**: Cloud Functions for Firebase (Node.js/TypeScript) dengan HTTP function bergaya Express, region `asia-southeast2` (Jakarta).
- **Penjadwalan**: Cloud Scheduler dengan Cloud Functions untuk pengingat dan rotasi piket.
- **Paket Flutter utama**: `firebase_core`, `firebase_auth`, `google_sign_in`, `cloud_firestore`, `firebase_storage`, `firebase_messaging`, `dio` (REST), `go_router`, `image` atau `flutter_image_compress`, `geolocator`, `sensors_plus`, `url_launcher`, `shared_preferences`, `intl`, `google_fonts`.

### Struktur Skema Database Nyata (Cloud Firestore)

Dokumen Firestore dimodelkan sebagai entitas Dart dengan DTO terpisah.

| Koleksi / Subkoleksi | ID Dokumen | Field Utama | Tipe | Default / Aturan |
| :--- | :--- | :--- | :--- | :--- |
| `users/{uid}` | UID Firebase | `displayName` | string | wajib |
| | | `email` | string | wajib |
| | | `phone` | string | opsional, format 08 atau +62 |
| | | `fcmTokens` | array string | kosong |
| | | `createdAt` | timestamp | server timestamp |
| `households/{hid}` | auto | `name` | string | 3–40 karakter |
| | | `inviteCode` | string | 6 karakter, unik |
| | | `createdBy` | string | uid pembuat |
| | | `createdAt` | timestamp | server timestamp |
| `households/{hid}/members/{uid}` | uid | `role` | string | `koordinator` atau `anggota` |
| | | `displayName` | string | salinan dari user |
| | | `joinOrder` | number | urutan bergabung untuk rotasi |
| | | `joinedAt` | timestamp | server timestamp |
| `households/{hid}/transactions/{txId}` | auto | `amountTotal` | number (integer rupiah) | lebih dari 0 |
| | | `category` | string | Makanan, Kebersihan, Listrik dan Air, Lainnya |
| | | `storeName` | string | opsional, maks 60 karakter |
| | | `payerUid` | string | pembayar utama |
| | | `splitMode` | string | `rata` atau `pilih` |
| | | `participants` | array map | `{uid, share}` |
| | | `receiptPath` | string | opsional |
| | | `createdBy` | string | uid pencatat |
| | | `createdAt` | timestamp | server timestamp |
| | | `idempotencyKey` | string | mencegah duplikasi |
| `households/{hid}/debts/{debtId}` | auto | `txId` | string | referensi transaksi |
| | | `fromUid` | string | pihak berutang |
| | | `toUid` | string | penerima |
| | | `amount` | number | lebih dari 0 |
| | | `status` | string | `belum_bayar`, `menunggu_konfirmasi`, `lunas` |
| | | `paidMarkedAt` | timestamp | nullable |
| | | `confirmedAt` | timestamp | nullable |
| | | `lastNudgeAt` | timestamp | nullable (P2) |
| `households/{hid}/chores/{choreId}` | `{minggu}_{uid}` | `weekStart` | timestamp | Senin 00.00 WIB |
| | | `assigneeUid` | string | anggota bertugas |
| | | `task` | string | jenis tugas |
| | | `status` | string | `belum`, `selesai` |
| | | `doneAt` | timestamp | nullable |
| `households/{hid}/activity/{id}` | auto | `actorUid` | string | pelaku |
| | | `action` | string | misal `konfirmasi_lunas` |
| | | `refId` | string | id terkait |
| | | `at` | timestamp | server timestamp |
| `invites/{code}` | kode 6 karakter | `hid` | string | rujukan rumah |

Catatan: `amountTotal` dan `amount` disimpan sebagai integer rupiah untuk menghindari kesalahan pembulatan. Sesuai **`DEC-019`**, pencatatan transaksi induk (`transactions/{txId}`) dan dokumen utang (`debts/{debtId}`) dilakukan secara atomik melalui **Client Atomic Write** (`WriteBatch`) dengan ID dokumen utang deterministik `{txId}_{fromUid}` untuk mencegah duplikasi. Sesuai **`DEC-020`** (resolusi `OPN-019`), peserta yang memiliki share Rp 0 pada custom split tidak dibuatkan dokumen debt. Koleksi `invites` hanya dapat dibaca langsung untuk verifikasi kode unik atau dikelola oleh backend.

#### Contoh Model Dart (Entitas dan DTO)

```dart
// lib/features/expense/domain/entities/expense.dart
class Expense {
  final String id;
  final String householdId;
  final int amountTotal; // rupiah, integer, wajib > 0
  final String category;
  final String? storeName;
  final String payerUid;
  final SplitMode splitMode;
  final List<Participant> participants;
  final String? receiptPath;
  final DateTime createdAt;

  const Expense({
    required this.id,
    required this.householdId,
    required this.amountTotal,
    required this.category,
    this.storeName,
    required this.payerUid,
    required this.splitMode,
    required this.participants,
    this.receiptPath,
    required this.createdAt,
  });
}

enum SplitMode { rata, pilih }

class Participant {
  final String uid;
  final int share; // rupiah
  const Participant({required this.uid, required this.share});
}
```

```dart
// lib/features/expense/data/dto/expense_dto.dart
class ExpenseDto {
  final String amountTotal; // dikirim sebagai angka
  final String category;
  final String? storeName;
  final String payerUid;
  final String splitMode;

  ExpenseDto({
    required this.amountTotal,
    required this.category,
    this.storeName,
    required this.payerUid,
    required this.splitMode,
  });

  factory ExpenseDto.fromJson(Map<String, dynamic> json) => ExpenseDto(
        amountTotal: json['amountTotal'].toString(),
        category: json['category'] as String,
        storeName: json['storeName'] as String?,
        payerUid: json['payerUid'] as String,
        splitMode: json['splitMode'] as String,
      );

  Map<String, dynamic> toJson() => {
        'amountTotal': int.parse(amountTotal),
        'category': category,
        'storeName': storeName,
        'payerUid': payerUid,
        'splitMode': splitMode,
      };
}
```

Catatan: contoh di atas adalah kerangka. Tipe DTO nominal dapat disederhanakan menjadi `int` pada implementasi final.

#### Logika Pembagian Rata (Pseudo-kode)

```text
fungsi bagiRata(total, daftarPeserta, pembayar):
  jika total <= 0 maka tolak("Nominal harus lebih dari Rp 0")
  n = jumlah daftarPeserta
  dasar = total ~/ n            // dibulatkan ke bawah
  selisih = total - (dasar * n)
  untuk setiap peserta p:
    bagian[p] = dasar
  bagian[pembayar] = bagian[pembayar] + selisih
  kembalikan bagian
```

#### Aturan Keamanan Firebase Security Rules (Isolasi Rumah)

```text
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {

    function isMember(hid) {
      return request.auth != null &&
        exists(/databases/$(database)/documents/households/$(hid)/members/$(request.auth.uid));
    }

    function isCoordinator(hid) {
      return isMember(hid) &&
        get(/databases/$(database)/documents/households/$(hid)/members/$(request.auth.uid)).data.role == 'koordinator';
    }

    match /users/{uid} {
      allow read, write: if request.auth != null && request.auth.uid == uid;
    }

    match /households/{hid} {
      allow read: if isMember(hid);
      allow create: if request.auth != null;
      allow update, delete: if isCoordinator(hid);

      match /members/{uid} {
        allow read: if isMember(hid);
        allow write: if false; // dikelola Cloud Functions
      }

      match /transactions/{txId} {
        allow read: if isMember(hid);
        // MVP: Client Atomic Write (DEC-019); Pasca-MVP: Cloud Functions
      }

      match /debts/{debtId} {
        allow read: if isMember(hid);
        // MVP: Client Atomic Write & Settlement 2-langkah (DEC-007, DEC-019); Pasca-MVP: Cloud Functions
      }

      match /chores/{choreId} {
        allow read: if isMember(hid);
        allow write: if false;
      }

      match /activity/{id} {
        allow read: if isMember(hid);
        allow write: if false;
      }
    }

    match /invites/{code} {
      allow read, write: if false; // hanya Cloud Functions
    }
  }
}
```

Catatan: Penulisan melalui Cloud Functions memastikan validasi nominal, pembulatan, dan aturan dua langkah dijalankan di server. Aturan dapat diperketat lagi saat implementasi.

### Endpoint REST API (Cloud Functions)

Base URL: `https://asia-southeast2-{project-id}.cloudfunctions.net/api/v1`. Seluruh endpoint wajib HTTPS. Header utama: `Authorization: Bearer <ID Token Firebase>`, `Content-Type: application/json`, dan `Idempotency-Key` untuk POST yang dapat diulang.

| Method | Endpoint | DTO Request | DTO Response | Token | Error |
| :--- | :--- | :--- | :--- | :---: | :--- |
| POST | `/households` | `{name}` | `{hid, name, inviteCode}` | ✅ | 400, 401, 500 |
| POST | `/households/join` | `{inviteCode}` | `{hid, name}` | ✅ | 400, 401, 404, 409, 500 |
| GET | `/households/{hid}` | — | `{hid, name, role, members[]}` | ✅ | 401, 403, 404, 500 |
| GET | `/households/{hid}/transactions` | Query: `from, to, category, payerUid, status, cursor` | `{items[], nextCursor}` | ✅ | 400, 401, 403, 500 |
| POST | `/households/{hid}/transactions` | `{amountTotal, category, storeName?, payerUid, splitMode, participantUids?, receiptPath?}` | `{txId, shares[]}` | ✅ | 400, 401, 403, 409, 500 |
| GET | `/transactions/{txId}` | — | `{txId, amountTotal, shares[], receiptUrl?}` | ✅ | 401, 403, 404, 500 |
| POST | `/debts/{debtId}/mark-paid` | `{proofPath?}` | `{debtId, status}` | ✅ | 401, 403, 404, 409, 500 |
| POST | `/debts/{debtId}/confirm` | `{}` | `{debtId, status}` | ✅ | 401, 403, 404, 409, 500 |
| POST | `/debts/{debtId}/reject` | `{reason}` | `{debtId, status}` | ✅ | 400, 401, 403, 404, 500 |
| GET | `/households/{hid}/balances/me` | — | `{owed[], receivable[], totalOwed, totalReceivable}` | ✅ | 401, 403, 500 |
| GET | `/households/{hid}/chores` | Query: `weekStart` | `{items[]}` | ✅ | 401, 403, 500 |
| POST | `/chores/{choreId}/complete` | `{}` | `{choreId, status, doneAt}` | ✅ | 401, 403, 404, 409, 500 |
| POST | `/households/{hid}/chores/rotate` | `{}` | `{weekStart, items[]}` | ✅ | 401, 403, 500 |
| POST | `/debts/{debtId}/nudge` (P2) | `{}` | `{sentAt}` | ✅ | 401, 403, 404, 429, 500 |
| POST | `/households/{hid}/exports` (P2) | `{format: "csv"\|"pdf", from, to}` | `{url, expiresAt}` | ✅ | 400, 401, 403, 500 |
| PUT | `/users/me/fcm-token` | `{token}` | `{ok}` | ✅ | 400, 401, 500 |
| GET | `/users/me` | — | `{uid, displayName, email, phone}` | ✅ | 401, 500 |
| GET | `/health` | — | `{status}` | ❌ | 500 |

Catatan: Endpoint `/debts/{debtId}/reject` ditambahkan karena alur dua langkah memerlukan penolakan oleh penerima. Ini bagian dari alur yang disepakati, bukan fitur baru.

### Strategi Offline, Retry, dan Async

- **Baca**: Firestore cache lokal. Data terakhir ditampilkan dengan label "Data terakhir disinkron".
- **Tulis**: antrean lokal. Status item "Menunggu sinkron".
- **REST**: retry exponential backoff (1 s, 2 s, 4 s), maksimal 3 percobaan tambahan. Timeout 8 detik [OPEN] nilai final.
- **Idempotensi**: `Idempotency-Key` pada POST. Server menyimpan kunci selama 24 jam.
- **Async**: `async/await` untuk I/O. `Isolate.run` untuk kompresi gambar dan parsing besar.
- **Token**: Jika 401, klien meminta token baru satu kali, lalu mengulang permintaan.

### Variabel Lingkungan (`.env.example`)

Flutter membaca konfigurasi publik melalui `--dart-define` atau file `.env` yang dimuat paket `flutter_dotenv` (pilihan [OPEN]). Konfigurasi rahasia hanya berada di sisi server.

```env
# Klien Flutter (publik, tidak berisi rahasia)
APP_NAME=UrunanAja
APP_ENV=development
API_BASE_URL=https://asia-southeast2-urunanaja-dev.cloudfunctions.net/api/v1
FIREBASE_PROJECT_ID=urunanaja-dev
API_TIMEOUT_SECONDS=8
API_MAX_RETRY=3
RECEIPT_MAX_BYTES=512000
RECEIPT_MAX_DIMENSION=1280
# Catatan [OPEN] OPN-006 (PENDING_SPECIFICATION): nilai sensor di bawah hanya placeholder, belum disetujui
SHAKE_ENABLED_DEFAULT=false
LIGHT_HIGH_CONTRAST_LUX_THRESHOLD=0

# Cloud Functions (rahasia, disimpan di Secret Manager atau functions config)
FUNCTIONS_REGION=asia-southeast2
REMINDER_DAY_FIRST=3
REMINDER_DAY_SECOND=7
NUDGE_COOLDOWN_HOURS=24
TIMEZONE=Asia/Jakarta
CURRENCY=IDR
DEFAULT_COUNTRY_CODE=62
EXPORT_LINK_TTL_MINUTES=15
```

Catatan: File konfigurasi Firebase (`google-services.json`) tidak dimasukkan ke repositori publik dan dikelola per lingkungan.

---

## 11. Tahapan Pengerjaan & Task Breakdown (Actionable Work Breakdown Structure)

Target penyelesaian seluruh tugas: **21 November 2026**. Setiap task bersifat atomik dan dikerjakan satu per satu. Status awal seluruh task adalah belum dikerjakan. Sebuah task hanya boleh ditandai selesai setelah ada bukti pengujian (hasil uji, tangkapan layar, atau log).

### Tahap 1: Fondasi, Desain Sistem, & Seluruh Layar (Data Dummy)

*Tujuan: Proyek berjalan, tema Material 3 siap, dan 10 layar lengkap dengan data dummy tanpa backend.*

- [ ] **Task 1.1 (Setup & Arsitektur Proyek)**: Buat proyek Flutter dengan `applicationId` `com.urunanaja.app` dan `minSdkVersion 29`. Susun struktur folder Clean Architecture dan Modular Feature (`core/`, `features/auth`, `features/household`, `features/expense`, `features/settlement`, `features/chore`, `features/history`, `features/notification`, `features/settings`, `features/sensors`, `features/lbs`, `features/telephony`). Hubungkan proyek Firebase dev (`urunanaja-dev`) dengan Firebase Local Emulator Suite (`DEC-010`) dan siapkan Auth, Firestore, Storage, FCM. Target: **9 Oktober 2026**.
- [ ] **Task 1.2 (Design System Material 3 & Komponen Dasar)**: Buat `ThemeData` Material 3 dengan token warna Figma v4 *Clean Flat Crisp Slate* (`DEC-012` / `DESIGN.md`: Primary Teal `#0D9488`, Primary Dark `#0F766E`, Slate 900 `#0F172A`, Slate 500 `#64748B`, App Background `#F8FAFC`, Card Surface `#FFFFFF`, Border `#E2E8F0`, Success `#10B981`, Warning `#F59E0B`, Error `#EF4444`), font Inter melalui `google_fonts` (`DEC-001`), dan komponen dasar: tombol minimal 48dp (primary/secondary radius 16dp), kartu flat border 1px `#E2E8F0` (radius 20dp/16dp), input 14dp, widget status (ikon Material + teks), format Rupiah (`Rp 125.000`), dan widget kosong (empty state). Verifikasi kontras teks minimal 4.5:1 dan skala teks hingga 200% (`DEC-009`). Target: **14 Oktober 2026**.
- [ ] **Task 1.3 (Seluruh 10 Layar dengan Data Dummy)**: Bangun seluruh layar lengkap berisi data dummy, tanpa halaman placeholder: `/splash` (Layar 1), `/login` (Layar 2), `/rumah/setup` (Layar 3), `/beranda` (Layar 4, termasuk ringkasan & tautan transaksi terkini), `/transaksi/baru` (Layar 5, dibuka via FAB "Catat", dengan pratinjau pembagian dan dummy "Belanja Pasar Minggu" Rp 186.500), `/struk/kamera` (Layar 6, alur kamera dan galeri dengan UI lengkap), `/transaksi/:id` (Layar 7, status per anggota dan tombol WhatsApp, SMS, telepon, Konfirmasi), `/piket` (Layar 8, papan rotasi dummy dan Tandai Selesai), `/laporan` (Layar 9, menampilkan daftar Riwayat Transaksi Berfilter P0-9 lengkap dengan chip serta placeholder label P2 untuk ekspor dan grafik), `/profil` (Layar 10, profil, info rumah, kode undangan, pengaturan notifikasi, toggle shake & kontras tinggi `OPEN`, logout). Navigasi bawah 4 destinasi (`Beranda`, `Piket`, `Laporan`, `Profil`) dan FAB "Catat" (bukan tab kelima) berfungsi sesuai `DEC-015`. Target: **23 Oktober 2026**.

### Tahap 2: Backend, Autentikasi, Data Dinamis, & REST API

*Tujuan: Data nyata tersimpan di Firestore, pengguna dapat masuk, dan REST API berjalan dengan token JWT Firebase.*

- [ ] **Task 2.1 (Firebase Auth, Profil, & Sesi)**: Implementasikan `features/auth` dengan Firebase Auth (email dan kata sandi serta Google Sign-In), koleksi `users/{uid}`, validasi email dan kata sandi minimal 8 karakter, serta pemeriksaan sesi di `/splash` (cold start di bawah 3 detik). Tangani error kredensial tanpa membocorkan informasi akun. Target: **30 Oktober 2026**.
- [ ] **Task 2.2 (Rumah, Kode Undangan, & Split Bill Dinamis)**: Implementasikan `/rumah/setup` dengan Cloud Function `POST /households` dan `POST /households/join`. Koleksi `households`, `households/{hid}/members`, `invites`. Implementasikan form `/transaksi/baru` dengan `POST /households/{hid}/transactions`, validasi nominal lebih dari nol, pembagian rata dengan pembulatan ke pembayar utama, dan koleksi `transactions` serta `debts`. Unggah foto struk ke Storage `households/{hid}/receipts/{txId}.jpg` dengan kompresi maksimal 500 KB di Isolate (`/struk/kamera`). Target: **6 November 2026**.
- [ ] **Task 2.3 (Konfirmasi Dua Langkah, Saldo, Piket, Riwayat, & Notifikasi)**: Implementasikan `POST /debts/{debtId}/mark-paid`, `/confirm`, `/reject`, dan `GET /households/{hid}/balances/me`. Saldo berubah hanya setelah konfirmasi (dalam transaksi Firestore). Buat jadwal piket rotasi mingguan di Cloud Function dengan `POST /chores/{choreId}/complete`. Riwayat dengan filter (`GET /households/{hid}/transactions`). Pasang FCM untuk tagihan baru dan Cloud Scheduler untuk pengingat hari ke-3 dan ke-7 (teks sopan). Terapkan Firebase Security Rules isolasi rumah. Target: **12 November 2026**.
- [ ] **Task 2.4 (REST API Lengkap, DTO, JWT, & Penanganan Error)**: Bangun seluruh endpoint pada bagian 10 di Cloud Functions (region `asia-southeast2`) dengan verifikasi `Authorization: Bearer` menggunakan Firebase Admin SDK. Buat klien HTTP (`core/network`) dengan interceptor token, pemetaan error 400, 401, 403, 404, 409, 429, dan 500 ke `Failure`, retry exponential backoff (1 s, 2 s, 4 s, maksimal 3 kali), timeout 8 detik, dan header `Idempotency-Key`. Target: **14 November 2026**.

### Tahap 3: Fitur Lanjutan, Pengujian, & Rilis

*Tujuan: Fitur P1 dan P2 selesai, diuji, dan siap dirilis ke APK atau AAB Android.*

- [ ] **Task 3.1 (Offline, Anti-ANR, LBS, Sensor, Telephony, & Lifecycle Form)**: Aktifkan Firestore offline persistence dan status "Menunggu sinkron". Pindahkan kompresi dan parsing besar ke `Isolate.run`. Implementasikan LBS untuk "Isi dari Lokasi" (sesuai keputusan R-02), sensor shake dan cahaya dengan `sensors_plus` (nilai ambang sesuai K-01 dan K-02), penagihan via `url_launcher` untuk WhatsApp, SMS, dan telepon, serta pemulihan draf form dengan `shared_preferences` dan `RestorationMixin`. Target: **17 November 2026**.
- [ ] **Task 3.2 (P2: Ekspor CSV/PDF, Grafik Bulanan, Nudge, & Uji Usability)**: Implementasikan `POST /households/{hid}/exports` (CSV dan PDF, tautan berlaku 15 menit), grafik batang pengeluaran bulanan enam bulan terakhir, dan `POST /debts/{debtId}/nudge` dengan batas 24 jam (HTTP 429). Lakukan uji usability dengan minimal 5 peserta pada skenario pencatatan di bawah 60 detik, dan ukur task success dan SUS. Target: **19 November 2026**.
- [ ] **Task 3.3 (Pengujian Akhir, Bukti Uji, & Rilis Android)**: Jalankan seluruh skenario uji pada bagian 6 (positif, negatif, offline, kegagalan jaringan) dan catat hasilnya sebagai bukti. Ukur respon P95 (maksimal 2 detik), kompresi (maksimal 1 detik), dan cold start (maksimal 3 detik). Verifikasi WCAG AA dan target sentuh 48dp. Pasang Firebase Security Rules ke proyek produksi, buat build `flutter build appbundle --release`, dan siapkan catatan rilis. Target: **21 November 2026**.

---

## 12. Master Starter Prompt (Siap Coding untuk AI Agent)

*Salin prompt di bawah ini ke AI Coding Assistant (Google Antigravity, Cursor, Claude Code, GitHub Copilot, Roo Code, atau sejenisnya) untuk memulai pengerjaan. Mode eksekusi: atomic.*

```markdown
Halo! Kamu berperan sebagai Senior Flutter Architect dan Lead Developer.
Saya ingin membangun aplikasi mobile Android "UrunanAja" berdasarkan dokumen PRD ini.

Silakan baca file @PRD.md

TECH STACK WAJIB (TIDAK BOLEH DIUBAH):
- Flutter dan Dart, Material 3, Android 10+ (minSdkVersion 29).
- Firebase Auth, Cloud Firestore, Firebase Storage, Firebase Cloud Messaging, Cloud Functions.
- Arsitektur: Clean Architecture, Modular Feature Structure, Repository Pattern, MVVM.
- REST API melalui Cloud Functions dengan DTO dan verifikasi token JWT Firebase.
- DILARANG menggunakan Next.js, React, Supabase, atau teknologi web sebagai pengganti Flutter.
- DILARANG mengimplementasikan payment gateway, iOS, anggaran kategori, transaksi berulang, atau OCR struk.

ATURAN EKSEKUSI (WAJIB DIPATUHI):
1. Kerjakan secara ATOMIK, satu task per satu task, mulai dari Task 1.1 pada Bab 11. JANGAN mengerjakan lebih dari satu task dalam satu putaran.
2. Setelah menyelesaikan satu task, laporkan:
   - File apa saja yang dibuat atau diubah.
   - Bukti pengujian (hasil uji, log, atau tangkapan layar yang relevan). Jangan menyatakan task selesai tanpa bukti.
   - Daftar keputusan yang masih [OPEN].
3. WAJIB berhenti dan MEMINTA KONFIRMASI atau persetujuan saya sebelum melanjutkan ke task berikutnya.
4. JANGAN mengarang spesifikasi. Jika ada hal yang belum jelas atau bertanda [OPEN], tanyakan kepada saya.
5. JANGAN membuat halaman placeholder atau bertuliskan "sedang dalam pengembangan". Setiap layar wajib lengkap dengan data dummy berbahasa Indonesia.
6. Patuhi seluruh aturan bisnis: nominal lebih dari nol, pembulatan selisih dibebankan kepada pembayar utama, saldo hanya berubah setelah konfirmasi penerima, isolasi data rumah lewat Firebase Security Rules.
7. Patuhi Pedoman UI/UX (`DESIGN.md` & `DEC-012` — Figma v4 *Clean Flat Crisp Slate*): Material 3 Flutter, Primary Teal `#0D9488`, Background `#F8FAFC`, Card `#FFFFFF` border `#E2E8F0`, font Inter, target sentuh minimal 48dp, status memakai ikon Material dan teks, hindari glassmorphism, gradien dekoratif, dan desain generik. Referensi Jetpack Compose pada spesifikasi Figma harus diterjemahkan ke Flutter M3 (`DEC-013`).
8. Patuhi kebutuhan non-fungsional (Bab 8): respon P95 maksimal 2 detik, kompresi maksimal 1 detik, cold start maksimal 3 detik, kontras WCAG AA 4.5:1, TLS.
9. Setiap fitur wajib memiliki skenario uji positif, negatif, offline, dan kegagalan jaringan.
10. Gunakan bahasa Indonesia untuk seluruh teks antarmuka, pesan error, dan pengingat yang sopan.

Mulai sekarang, baca PRD secara menyeluruh, berikan ringkasan pemahamanmu, lalu tanyakan kesiapan saya untuk memulai dari Task 1.1!
```
