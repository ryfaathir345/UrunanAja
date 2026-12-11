# LAPORAN TASK 2.2-R — FIGMA DESIGN FIDELITY AUDIT & SCREEN MAPPING

**Proyek:** UrunanAja  
**Direktori Proyek:** `D:\Tugas Kuliah\Mobile\UruranAja`  
**Referensi Desain:** `design-reference/` (Figma v4 Clean Flat Crisp Slate)  
**Mode Eksekusi:** READ-ONLY AUDIT (Tanpa Perubahan Kode Aplikasi)  
**Status Evaluasi:** **`PASS`**  
**Tanggal Audit:** 13 November 2026  

---

## 1. EXECUTIVE SUMMARY

Audit visual dan pemetaan fidelitas desain telah dilakukan secara komprehensif terhadap **23 frame Figma** yang diekspor pada folder `design-reference/` dibandingkan dengan implementasi Flutter aktual pada `lib/` (Task 2.1 & Task 2.2). 

Temuan utama:
1. **Inventarisasi Lengkap:** Tepat 23 berkas PNG ditemukan dalam resolusi standar Android Compact (**412 × 917 dp**).
2. **Kesesuaian Arsitektur Inti (DEC-015):** Shell navigasi utama Flutter telah mengimplementasikan 4 destinasi Bottom Navigation (`Beranda`, `Piket`, `Laporan`, `Profil`) dengan Floating Action Button (FAB) `Catat` di tengah, selaras dengan keputusan pemilik proyek.
3. **Status Implementasi:**
   - **Implemented (5 Screen):** `SCR-04 Beranda`, `SCR-08 Papan Jadwal Piket`, `SCR-09 Riwayat & Laporan`, `SCR-10 Pengaturan Profil & Rumah`, dan form `SCR-05 Tambah Pengeluaran` (diakses via FAB).
   - **Partial / Minimal Placeholder (3 Screen):** `SCR-01 Splash`, `SCR-02 Login`, dan `SCR-03 Buat/Gabung Rumah`.
   - **Missing / Alternate States / Modal (15 Frame):** Onboarding 1–3, variasi status Snackbar/Selesai/Kosong, Kamera Viewfinder, Pratinjau Struk, OCR, Custom Split, dan Detail Transaksi.
4. **Ruang Lingkup MVP:** Desain Figma memuat beberapa fitur yang secara resmi berstatus **`OUT_OF_SCOPE_MVP`** atau **`PENDING_OWNER_APPROVAL`** (misal: Scanning OCR pada `SCR-06b`, kartu rekening bank di `SCR-10`, dan tombol keluar kontrakan), yang dijaga agar tidak masuk ke implementasi MVP.
5. **Kesiapan Verifikasi:** Screenshot aktual 5 halaman utama telah diambil dari Android Emulator (`Medium_Phone_API_37.0`) ke `build/verification/task-2.2-r/`.

---

## 2. INVENTARIS 23 FRAME FIGMA

Seluruh berkas berada pada folder `design-reference/` dengan dimensi seragam **412 × 917 px**:

| No | Nama Berkas | Kategori Domain | Ukuran Berkas | Dimensi |
|:---:|---|---|:---:|:---:|
| 1 | `SCR-01 Splash.png` | Onboarding & Auth | 16.268 B | 412 × 917 |
| 2 | `SCR-01 Onboarding 1.png` | Onboarding & Auth | 29.430 B | 412 × 917 |
| 3 | `SCR-01 Onboarding 2.png` | Onboarding & Auth | 28.925 B | 412 × 917 |
| 4 | `SCR-01 Onboarding 3.png` | Onboarding & Auth | 25.462 B | 412 × 917 |
| 5 | `SCR-02 Login.png` | Onboarding & Auth | 30.514 B | 412 × 917 |
| 6 | `SCR-02 Login - Daftar.png` | Onboarding & Auth | 29.970 B | 412 × 917 |
| 7 | `SCR-03 Buat Rumah.png` | Household Management | 38.361 B | 412 × 917 |
| 8 | `SCR-03 Gabung Rumah.png` | Household Management | 37.032 B | 412 × 917 |
| 9 | `SCR-04 Beranda.png` | Core Navigation & Expense | 61.391 B | 412 × 917 |
| 10 | `SCR-04 Beranda Snackbar.png` | Core Navigation & Expense | 64.188 B | 412 × 917 |
| 11 | `SCR-05 Tambah Pengeluaran.png` | Split Bill | 45.692 B | 412 × 917 |
| 12 | `SCR-05b Tambah Pengeluaran - Custom Split.png` | Split Bill | 40.705 B | 412 × 917 |
| 13 | `SCR-06 Kamera Viewfinder.png` | Struk & Kamera | 17.683 B | 412 × 917 |
| 14 | `SCR-06 Pratinjau Struk.png` | Struk & Kamera | 28.481 B | 412 × 917 |
| 15 | `SCR-06b Kamera - Scanning OCR.png` | Struk & Kamera | 18.296 B | 412 × 917 |
| 16 | `SCR-07 Detail Transaksi.png` | Transaksi & Pelunasan | 50.411 B | 412 × 917 |
| 17 | `SCR-07b Pengingat Tunggakan.png` | Transaksi & Pelunasan | 46.057 B | 412 × 917 |
| 18 | `SCR-08 Papan Jadwal Piket.png` | Chores | 47.555 B | 412 × 917 |
| 19 | `SCR-08 Papan Jadwal Piket - Selesai.png` | Chores | 47.908 B | 412 × 917 |
| 20 | `SCR-09 Riwayat & Laporan.png` | Riwayat & Laporan | 33.065 B | 412 × 917 |
| 21 | `SCR-09 Riwayat & Laporan - Kosong.png` | Riwayat & Laporan | 28.075 B | 412 × 917 |
| 22 | `SCR-10 Pengaturan Profil & Rumah.png` | Profil & Pengaturan | 38.398 B | 412 × 917 |
| 23 | `SCR-10 Dialog Konfirmasi Keluar.png` | Profil & Pengaturan | 43.558 B | 412 × 917 |

---

## 3. KLASIFIKASI MAIN SCREEN DAN ALTERNATE STATE

Dari 23 frame tersebut, dilakukan dekomposisi hierarki UX:

| Klasifikasi | Daftar Frame Figma | Keterangan |
|---|---|---|
| **Main Screens (Layar Utama)** | `SCR-01 Splash`, `SCR-02 Login`, `SCR-03 Buat Rumah`, `SCR-04 Beranda`, `SCR-05 Tambah Pengeluaran`, `SCR-06 Kamera Viewfinder`, `SCR-07 Detail Transaksi`, `SCR-08 Papan Jadwal Piket`, `SCR-09 Riwayat & Laporan`, `SCR-10 Pengaturan Profil & Rumah` | 10 layar utama dasar yang membentuk alur navigasi inti aplikasi |
| **Alternate States (Kondisi Alternatif)** | - `SCR-02 Login - Daftar`: Tab aktif registrasi akun baru<br>- `SCR-03 Gabung Rumah`: Mode input kode undangan 6 karakter<br>- `SCR-04 Beranda Snackbar`: Umpan balik notifikasi transaksi tersimpan<br>- `SCR-05b Custom Split`: Mode pemilihan anggota selektif<br>- `SCR-06 Pratinjau Struk`: Tampilan hasil tangkapan kamera<br>- `SCR-08 Papan Piket - Selesai`: State tugas hari ini telah diverifikasi selesai<br>- `SCR-09 Riwayat - Kosong`: Empty state saat belum ada transaksi pada bulan berjalan | Kondisi dinamis yang terjadi pada layar yang sama berdasarkan state data |
| **Modals & Dialogs** | `SCR-07b Pengingat Tunggakan` (Action Modal), `SCR-10 Dialog Konfirmasi Keluar` (`AlertDialog`) | Komponen pop-up konfirmasi atau penagihan di atas layar utama |
| **Onboarding & Auth Flow** | `SCR-01 Onboarding 1`, `SCR-01 Onboarding 2`, `SCR-01 Onboarding 3` | Alur edukasi awal (berstatus `OPN-012` berkonflik dengan `DEC-003`) |
| **Out-of-Scope / Future Features** | `SCR-06b Kamera - Scanning OCR` | Fitur pembacaan struk otomatis dilarang di MVP (`OPN-013`, PRD Bab 2) |

---

## 4. PEMETAAN FIGMA KE FLUTTER

| No | Figma Frame | File Implementasi Flutter | Status | Keterangan |
|:---:|---|---|:---:|---|
| 1 | `SCR-01 Splash` | `lib/features/auth/presentation/screens/splash_screen.dart` | **Partial** | Sederhana (hanya teks UrunanAja di tengah; belum ada logo glyph & tagline v4) |
| 2 | `SCR-01 Onboarding 1-3` | *(Belum diimplementasikan)* | **Missing / Scope Open** | Menunggu ketetapan `OPN-012` (`DEC-003` menetapkan Splash saja tanpa onboarding) |
| 3 | `SCR-02 Login` | `lib/app/router/app_router.dart` (inline placeholder) | **Partial** | Route terdaftar di GoRouter, UI form lengkap dijadwalkan pada Task 2.4 / Task 3 |
| 4 | `SCR-02 Login - Daftar` | *(Belum diimplementasikan)* | **Missing** | State tab daftar pada layar Login |
| 5 | `SCR-03 Buat Rumah` | `lib/app/router/app_router.dart` (inline placeholder) | **Partial** | Route terdaftar di `/rumah/setup`, form lengkap belum dibuat |
| 6 | `SCR-03 Gabung Rumah` | *(Belum diimplementasikan)* | **Missing** | Tab gabung rumah pada setup rumah |
| 7 | `SCR-04 Beranda` | `lib/features/expenses/presentation/screens/home_screen.dart` | **Implemented** | Hero Saldo Slate 900, tagihan belum lunas, aktivitas terbaru, Bottom Nav |
| 8 | `SCR-04 Beranda Snackbar`| *(Dynamic State)* | **Implemented** | Menggunakan `ScaffoldMessenger.showSnackBar` bawaan |
| 9 | `SCR-05 Tambah Pengeluaran` | `lib/features/expenses/presentation/screens/new_expense_screen.dart` | **Implemented** | Input nominal, keperluan belanja, chip kategori, dropdown pembayar, tombol simpan |
| 10| `SCR-05b Custom Split` | *(Belum diimplementasikan)* | **Missing** | Checklist selektif peserta pembagian |
| 11| `SCR-06 Kamera Viewfinder` | *(Belum diimplementasikan)* | **Missing** | Dijadwalkan pada Task integrasi struk |
| 12| `SCR-06 Pratinjau Struk` | *(Belum diimplementasikan)* | **Missing** | Pratinjau hasil kamera tanpa crop/rotate (`DEC-011`) |
| 13| `SCR-06b Scanning OCR` | *(Out of Scope)* | **Out of Scope** | Dilarang di MVP (`DEC-014`, `OPN-013`) |
| 14| `SCR-07 Detail Transaksi` | *(Belum diimplementasikan)* | **Missing** | Dijadwalkan pada alur pelunasan transaksi |
| 15| `SCR-07b Pengingat Tunggakan`| *(Belum diimplementasikan)* | **Missing** | Modal penagihan (WhatsApp/SMS/Telepon) |
| 16| `SCR-08 Papan Jadwal Piket` | `lib/features/chores/presentation/screens/chores_screen.dart` | **Implemented** | Hero tugas hari ini, jadwal mingguan round-robin, chip status |
| 17| `SCR-08 Piket - Selesai` | *(Dynamic State)* | **Implemented** | State chip `Selesai` via `AppStatusChip` |
| 18| `SCR-09 Riwayat & Laporan` | `lib/features/reports/presentation/screens/reports_screen.dart` | **Implemented** | Ringkasan pengeluaran bulanan, filter chips, riwayat transaksi P0-9 |
| 19| `SCR-09 Laporan - Kosong` | `lib/shared/widgets/app_empty_state.dart` | **Implemented** | Komponen empty state tersedia di shared widgets |
| 20| `SCR-10 Profil & Rumah` | `lib/features/profile/presentation/screens/profile_screen.dart` | **Implemented** | Profil Bima, info rumah & kode undangan `MLT8KQ`, tombol salin, menu, logout |
| 21| `SCR-10 Dialog Konfirmasi` | `lib/shared/widgets/app_confirmation_dialog.dart` | **Implemented** | Dialog konfirmasi modal M3 aktif di tombol keluar |

---

## 5. DAFTAR SCREENSHOT FLUTTER AKTUAL

Tangkapan layar aktual diambil langsung dari Android Emulator `Medium_Phone_API_37.0` (`1080 × 2400 px`, 420 dpi, ekuivalen `412 × 917 dp`) dan tersimpan pada `build/verification/task-2.2-r/`:

| No | Screen Flutter | File Screenshot Aktual | Ukuran | Status Akses |
|:---:|---|---|:---:|:---:|
| 1 | **Beranda** (`/beranda`) | `build/verification/task-2.2-r/flutter-beranda.png` | 256.088 B | **Accessible (PASS)** |
| 2 | **Piket** (`/piket`) | `build/verification/task-2.2-r/flutter-piket.png` | 213.789 B | **Accessible (PASS)** |
| 3 | **Laporan** (`/laporan`) | `build/verification/task-2.2-r/flutter-laporan.png` | 255.556 B | **Accessible (PASS)** |
| 4 | **Profil** (`/profil`) | `build/verification/task-2.2-r/flutter-profil.png` | 166.099 B | **Accessible (PASS)** |
| 5 | **Catat Pengeluaran** (`/transaksi/baru`) | `build/verification/task-2.2-r/flutter-catat-pengeluaran.png` | 118.484 B | **Accessible (PASS)** |

*Screen Belum Terakses Runtime (Placeholder Inline / Belum Ada):*
- `/` (Splash screen hanya placeholder teks 1 frame saat transisi awal).
- `/login` dan `/rumah/setup` (rute terdaftar di GoRouter, tampilan form lengkap dijadwalkan pada modul autentikasi & household).

---

## 6. PERBANDINGAN VISUAL PER SCREEN

### A. SCR-04 Beranda (`SCR-04 Beranda.png` vs `flutter-beranda.png`)
- **Proporsi & Layout:** Sangat selaras. Keduanya menggunakan frame ekuivalen 412 × 917 dp dengan padding horizontal 20 dp.
- **Header:** Nama kontrakan `Kost Gracia 2` dan sapaan `Halo, Bima Prasetyo • Kamar 2` dengan icon button notifikasi di pojok kanan atas.
- **Hero Card Saldo:** Menggunakan warna gelap Slate 900 (`#0F172A`) dengan teks eyebrow teal `#2BD4BF` dan badge pill transparan. Nominal `Rp 45.000` tampil tegas dengan font Inter bold.
- **Perbedaan Visual:**
  - *Figma:* Menampilkan 4 tombol aksi cepat melingkar (*Quick Actions: Catat, Scan, Piket, Laporan*) dan deretan kartu avatar saldo individual anggota.
  - *Flutter:* Menyajikan langsung daftar kewajiban tagihan belum lunas dengan status chip (`Belum Bayar` & `Menunggu`) dan ringkasan aktivitas terbaru. Quick action Catat dialihkan ke FAB utama sesuai `DEC-015`.
- **Bottom Navigation & FAB:** Di Flutter, NavigationBar M3 tampil konsisten (latar putih, border `#E2E8F0`, active `#0D9488`, inactive `#64748B`) dengan FAB Catat di tengah, sesuai keputusan resmi pemilik proyek.

### B. SCR-08 Papan Jadwal Piket (`SCR-08 Papan Jadwal Piket.png` vs `flutter-piket.png`)
- **Header & Hero Duty:** Keduanya menampilkan judul *"Jadwal Piket"* dan Hero Card tugas hari ini dengan latar Slate 900 (`#0F172A`), badge *"Giliran Saya"*, nama tugas *"Sapu & Pel Dapur Bersama"*, dan tombol *"Tandai Selesai"*.
- **Perbedaan Visual:**
  - *Figma:* Memiliki strip horizontal 7 hari (`Sen` s.d. `Min`) di bawah AppBar.
  - *Flutter:* Menampilkan kartu periode sepekan dan daftar kartu jadwal mingguan round-robin vertikal yang lebih mudah di-scroll dan bebas dari risiko teks terpotong (*text clipping*).

### C. SCR-09 Riwayat & Laporan (`SCR-09 Riwayat & Laporan.png` vs `flutter-laporan.png`)
- **Header & Ringkasan Keuangan:** Keduanya menampilkan total pengeluaran bulan berjalan `Rp 168.000` dengan pembagian lunas dan sisa tagihan.
- **Perbedaan Visual Kritis (Resolusi PRD):**
  - *Figma:* Menampilkan progress bar kategori dan tombol ekspor Excel (fitur P2), namun **belum memuat daftar transaksi riwayat sama sekali** (gap desain Figma v4 yang dicatat pada `OPN-016`).
  - *Flutter:* Mengutamakan kebutuhan inti **P0-9 (Riwayat Transaksi dengan Filter)** dengan menyajikan deretan filter chip (`Semua`, `Makanan`, `Kebersihan`, `Listrik dan Air`) dan daftar mutasi transaksi lengkap dengan status chip, sementara fitur ekspor P2 ditunda sesuai `DEF-001`.

### D. SCR-10 Pengaturan Profil & Rumah (`SCR-10 Profil & Rumah.png` vs `flutter-profil.png`)
- **Header Profil:** Avatar inisial lingkaran `B`, nama `Bima Prasetyo`, email, dan badge peran koordinator.
- **Grup Rumah & Kode Undangan:** Menampilkan nama kontrakan `Kost Gracia 2`, 4 anggota, kode unik `MLT8KQ` dengan tombol *"Salin"* yang memunculkan SnackBar konfirmasi.
- **Perbedaan Scope:**
  - *Figma:* Menampilkan kartu rekening pembayaran bank BCA (`BCA • 0148291039`) dan tombol *"Keluar dari Kontrakan Ini"*.
  - *Flutter:* Menghilangkan kartu rekening bank sesuai keputusan `DEC-006` (`OPN-014` - Out of Scope MVP). Tombol keluar diubah menjadi *"Keluar Akun (Logout)"* dengan integrasi `AppConfirmationDialog` modal.

### E. SCR-05 Tambah Pengeluaran (`SCR-05 Tambah Pengeluaran.png` vs `flutter-catat-pengeluaran.png`)
- **Struktur Form:** Form vertikal dengan AppBar tombol kembali, input nominal uang, input keperluan belanja, chip pilihan kategori belanja, dan tombol simpan 54 dp.
- **Perbedaan Scope & Perilaku:**
  - *Figma:* Memuat label *"Pindai Struk Otomatis (OCR)"* dan laser scanning yang berada di luar cakupan MVP (`DEC-014`, `OPN-013`).
  - *Flutter:* Menyediakan dropdown pemilih pembayar utama (`P0-3`) dan input manual yang bersih, siap diintegrasikan dengan lampiran kamera manual tanpa OCR.

---

## 7. TEMUAN KETIDAKSESUAIAN BERDASARKAN PRIORITAS

| Prioritas | Temuan Ketidaksesuaian | Lokasi Terkait | Rekomendasi Tindakan |
|:---:|---|---|---|
| **Critical** | Gap Desain: Layar `SCR-03 Buat/Gabung Rumah` (`P0-2`) belum digambar pada halaman Figma v4, dan mock `SCR-09` Figma v4 tidak memuat daftar transaksi `P0-9`. | `SCR-03`, `SCR-09` | Implementasi Flutter tetap wajib memprioritaskan fitur P0 (Buat/Gabung Rumah & Daftar Riwayat Berfilter) mengacu ke `PRD.md`. |
| **High** | Out-of-Scope Fitur di Figma: Label OCR (`SCR-05`/`06b`), kartu rekening bank (`SCR-10`), dan tombol keluar kontrakan (`SCR-10 Dialog`). | `SCR-05`, `SCR-06b`, `SCR-10` | Tetap pertahankan keputusan `DEC-006` dan `DEC-014` (fitur tersebut tidak dimasukkan ke dalam kode MVP). |
| **Medium** | Tampilan Splash Screen (`SCR-01`): Implementasi saat ini baru berupa teks UrunanAja di tengah, belum menampilkan badge glyph `U` 96dp dan canvas gelap `#0F172A` seperti Figma v4. | `lib/features/auth/.../splash_screen.dart` | Poles tampilan `SplashScreen` agar mengadopsi canvas Slate 900 `#0F172A` dan glyph `U` teal `#0D9488` pada Task 2.4/Task 3. |
| **Medium** | Layar Login & Daftar (`SCR-02`): Belum diimplementasikan sebagai form visual lengkap (masih placeholder route). | `lib/app/router/app_router.dart` | Bangun form `LoginScreen` lengkap pada modul autentikasi (Task 3). |
| **Low** | Quick Actions di Beranda: 4 tombol circular di bawah hero card Figma (`Catat`, `Scan`, `Piket`, `Laporan`) belum diadopsi di `HomeScreen` Flutter. | `home_screen.dart` | Tambahkan baris Quick Actions circular pada iterasi pemolesan UI mendatang sebagai alternatif navigasi cepat. |
| **Low** | Weekly Day Strip di Piket: Strip horizontal 7 hari (`Sen` s.d. `Min`) pada Figma v4 digantikan oleh kartu ringkasan mingguan di Flutter. | `chores_screen.dart` | Pertahankan kartu saat ini untuk mencegah teks terpotong pada font scaling 200%, atau tambahkan scrollable day strip adaptif. |

---

## 8. AUDIT DESIGN TOKENS DAN REUSABLE WIDGETS

| Token / Komponen | Nilai di `DESIGN.md` / Figma v4 | Nilai di Kode Flutter | Evaluasi Keselarasan |
|---|---|---|:---:|
| **Primary Color** | `#0D9488` (Teal) | `Color(0xFF0D9488)` di `AppColors.primary` | **100% Cocok** |
| **Background Color**| `#F8FAFC` (Slate 50) | `Color(0xFFF8FAFC)` di `AppColors.background` | **100% Cocok** |
| **Card Surface** | `#FFFFFF` | `Color(0xFFFFFFFF)` di `AppColors.surface` | **100% Cocok** |
| **Border Outline** | `#E2E8F0` (1px / 1.5px) | `Color(0xFFE2E8F0)` di `AppColors.border` | **100% Cocok** |
| **Text Primary** | `#0F172A` (Slate 900) | `Color(0xFF0F172A)` di `AppColors.onSurface` | **100% Cocok** |
| **Text Secondary** | `#64748B` (Slate 500) | `Color(0xFF64748B)` di `AppColors.onSurfaceVariant` | **100% Cocok** |
| **Semantic Success**| `#10B981` (bg: `#ECFDF5`, stroke: `#A7F3D0`) | Didefinisikan lengkap di `AppColors` | **100% Cocok** |
| **Semantic Warning**| `#F59E0B` (bg: `#FFFBEB`, stroke: `#FDE68A`) | Didefinisikan lengkap di `AppColors` | **100% Cocok** |
| **Semantic Error** | `#EF4444` (bg: `#FEF2F2`, stroke: `#FECACA`) | Didefinisikan lengkap di `AppColors` | **100% Cocok** |
| **Font Family** | Inter (`google_fonts`) | `GoogleFonts.inter()` di `AppTypography` | **100% Cocok** |
| **Button Radius** | `16 dp` | `AppRadius.button = 16.0` | **100% Cocok** |
| **Input Radius** | `14 dp` | `AppRadius.input = 14.0` | **100% Cocok** |
| **Card Radius** | `20 dp` | `AppRadius.card = 20.0` | **100% Cocok** |
| **Dialog Radius** | `24 dp` | `AppRadius.dialog = 24.0` | **100% Cocok** |
| **Touch Target** | Minimal `48 × 48 dp` | Tombol `54 dp`, icons & chips $\ge 48$ dp | **100% Cocok** |

---

## 9. SCREEN YANG BELUM DIIMPLEMENTASIKAN

Screen yang belum dibuat dan dijadwalkan pada fase implementasi fitur bertahap:
1. **`SCR-01b Onboarding (1–3)`:** Edukasi 3 slide sebelum login (menunggu keputusan `OPN-012`).
2. **`SCR-02 Login & Registrasi`:** Form autentikasi Email/Password & tombol Google Sign-In (Task Autentikasi).
3. **`SCR-03 Buat & Gabung Rumah`:** Form inisiasi rumah atau memasukkan kode undangan 6 karakter (Task Household).
4. **`SCR-05b Custom Split`:** Alur checklist pemilihan anggota tertentu saat split bill (Task Expense).
5. **`SCR-06 Kamera Viewfinder & Pratinjau Struk`:** Modul kamera dan galeri kompresi $\le 500$ KB di Isolate tanpa crop/rotate per `DEC-011` (Task Struk).
6. **`SCR-07 Detail Transaksi & Pelunasan`:** Halaman rincian transaksi dengan tombol pelunasan 2-langkah (`Saya Sudah Bayar` $\rightarrow$ `Konfirmasi Diterima`/`Tolak`) dan penagihan via WhatsApp/SMS/Telepon (Task Settlement).

---

## 10. FITUR YANG BERADA DI LUAR RUANG LINGKUP MVP

Berdasarkan `PRD.md`, `AGENTS.md`, dan `DECISIONS.md` (`DEC-014`), fitur-fitur berikut yang muncul pada mock visual Figma v4 **secara tegas dikecualikan dari rilis MVP**:
- **OCR Struk Otomatis (`SCR-05`, `SCR-06b` / `OPN-013`):** Fitur pemindaian otomatis teks struk dilarang pada MVP. Input nominal dilakukan secara manual; kamera hanya untuk melampirkan foto bukti fisik (`P0-4`).
- **Penyimpanan Rekening Bank / E-Wallet di Profil (`SCR-10` / `DEC-006` / `OPN-014`):** Kartu rekening BCA pada `SCR-10` tidak diimplementasikan demi menjaga kesederhanaan skema pengguna.
- **Ekspor Format Excel (`SCR-09` / `OPN-015`):** Format ekspor laporan dibatasi pada CSV dan PDF (`P2-1` / `DEF-001`).
- **Keluar / Hapus Anggota Kontrakan (`SCR-10 Dialog` / `OPN-009`):** Fitur mengeluarkan anggota belum masuk MVP karena membutuhkan rekonsiliasi saldo nol sebelum keluar.

---

## 11. REKOMENDASI URUTAN PERBAIKAN & IMPLEMENTASI (ROADMAP)

1. **Prioritas 1 (Visual Polish Screen Eksisting — Task 2.4):**
   - Menyelaraskan tampilan `SplashScreen` (`SCR-01`) dengan canvas gelap Slate 900 `#0F172A` dan glyph brand `U`.
   - Menambahkan baris circular Quick Actions (`Catat`, `Scan`, `Piket`, `Laporan`) pada `HomeScreen`.
2. **Prioritas 2 (Modul Autentikasi & Setup Rumah):**
   - Mengimplementasikan `LoginScreen` (`SCR-02`) lengkap dengan tab Masuk / Daftar Akun.
   - Mengimplementasikan `HouseholdSetupScreen` (`SCR-03`) untuk membuat rumah baru (nama saja per `DEC-004`) atau bergabung via kode 6 karakter.
3. **Prioritas 3 (Modul Struk & Kamera — P0-4):**
   - Membangun antarmuka kamera viewfinder sederhana (`SCR-06`) dan pratinjau foto struk dengan kompresi $\le 500$ KB di Isolate (`DEC-011` tanpa crop/rotate).
4. **Prioritas 4 (Modul Detail Transaksi & Pelunasan 2 Tahap — P0-5):**
   - Membangun `ExpenseDetailScreen` (`SCR-07`) dengan tombol aksi 2-langkah (`Saya Sudah Bayar` dan `Konfirmasi Diterima`) serta penagihan via WhatsApp/SMS/Telepon.

---

## 12. HASIL VALIDASI DAN KENDALA

- **Kepatuhan Read-Only:** Seluruh kode aplikasi pada `lib/` dan `android/` tidak mengalami modifikasi selama task ini.
- **Validasi File:** 23 frame PNG Figma v4 terbaca utuh dan tidak diubah.
- **Validasi Runtime & Screenshot:** Android Emulator `Medium_Phone_API_37.0` berhasil merender kelima layar utama dan screenshot tersimpan pada `build/verification/task-2.2-r/`.
- **Git Status:** Bersih tanpa ada staging (`git add`) maupun commit otomatis.

---

## 13. KESIMPULAN

**Status Akhir Audit:** **`PASS`**

Audit fidelitas desain Task 2.2-R telah berhasil diselesaikan dengan bukti perbandingan visual yang terukur, pemetaan 23 frame Figma ke arsitektur Flutter, serta identifikasi batasan scope MVP yang jelas. Seluruh artefak pengujian dan laporan telah siap untuk ditinjau oleh pemilik proyek.

---

### INSTRUKSI BERHENTI
*Sesuai batasan otorisasi Task 2.2-R (READ-ONLY AUDIT), pekerjaan dihentikan sepenuhnya di sini. Tidak ada perubahan kode yang dilakukan. Menunggu evaluasi dan persetujuan pemilik proyek terhadap laporan audit ini sebelum melangkah ke tahapan berikutnya.*
