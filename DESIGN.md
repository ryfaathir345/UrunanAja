# URUNANAJA — DESIGN SYSTEM & UI/UX GUIDELINES

**Dokumen:** DESIGN.md
**Proyek:** UrunanAja
**Versi:** 1.2.0
**Status:** Disinkronkan dengan Figma v4 — Clean Flat Crisp Slate (Task 0.2 & Resolusi OPN-011 pada Task 0.3.1)
**Platform:** Android 10+ (API 29+)
**Framework:** Flutter / Dart
**UI Framework:** Material Design 3
**Visual Source of Truth:** Figma `UrunanAja — Tahap 2` (`bZAYN7KKggkvVjd4H4eLim`), Page `UrunanAja v4 - Redesign` (`1:3`), Flow Start `SCR-01 Splash` (`1:56`)
**Bahasa Antarmuka:** Bahasa Indonesia

---

# 1. TUJUAN DOKUMEN

Dokumen ini menjadi pedoman utama desain antarmuka dan pengalaman pengguna (UI/UX) aplikasi UrunanAja.

Seluruh implementasi UI wajib mengikuti panduan ini agar desain konsisten pada seluruh layar aplikasi, mudah digunakan, aksesibel, dan sesuai karakteristik pengguna mahasiswa perantau.

DESIGN.md mengatur:
- Arah visual dan identitas desain.
- Design tokens dan color system.
- Tipografi dan spacing.
- Komponen UI.
- Struktur dan tata letak 10 layar aplikasi.
- Navigasi dan interaksi.
- State dan feedback pengguna.
- Aksesibilitas dan performa.

## 1.1 Hierarki Dokumen

1. `DECISIONS.md`: sumber kebenaran tertinggi keputusan resmi pemilik proyek.
2. `PRD.md`: sumber kebenaran kebutuhan dan perilaku produk.
3. `DESIGN.md`: sumber kebenaran tampilan dan pengalaman pengguna.
4. `AGENTS.md`: aturan kerja AI coding agent.
5. `docs/SRS_UrunanAja.pdf` & `docs/PROPOSAL PROYEK.pdf`: referensi spesifikasi perangkat lunak dan latar belakang proyek.

Jika terjadi konflik antardokumen, ikuti hierarki di atas. Jangan mengambil keputusan sendiri untuk hal yang belum disetujui; laporkan dan catat di `DECISIONS.md`.

---

# 2. DESIGN DIRECTION

## 2.1 Gaya Visual

**Primary Design Style: Clean Flat Crisp Slate (Material Design 3 Flutter)**

Disinkronkan dengan Figma v4 (`UrunanAja v4 - Redesign`, `1:3`) sebagai sumber kebenaran visual dan interaksi UI (`DEC-012`), dengan implementasi penuh pada **Flutter Material Design 3** (`DEC-013`).

Karakteristik visual:
- Clean, modern, minimal, dan profesional.
- Light mode sebagai tema utama dengan bright surfaces (`#F8FAFC`) dan kartu putih bersih (`#FFFFFF`) berkontras jelas.
- Aksen utama Emerald Teal (`#0D9488`) dipadukan teks dan blok hero kontras tinggi Slate 900 (`#0F172A`).
- Flat design dengan hairline border `1px` (`#E2E8F0`), tanpa glassmorphism.
- Tidak menggunakan decorative gradients, glow borders, atau layered shadows berlebihan.
- Mengutamakan keterbacaan, hierarki informasi kuat, dan kemudahan penggunaan satu tangan (*thumb-friendly*).
- Konsisten pada seluruh layar aplikasi dan menerjemahkan seluruh pola visual Figma v4 ke widget Material 3 Flutter (bukan Kotlin/Jetpack Compose).

## 2.2 Identitas Produk

UrunanAja merupakan aplikasi pengelolaan pengeluaran bersama dan jadwal piket rumah/kos.

Karena itu, desain harus memberikan kesan:
- Terpercaya ketika menampilkan informasi keuangan.
- Transparan ketika menampilkan hutang dan piutang.
- Praktis ketika mencatat pengeluaran.
- Bersahabat ketika menampilkan jadwal piket.
- Tidak mengintimidasi ketika mengingatkan pembayaran.

## 2.3 Prinsip Desain

1. Clarity First: informasi harus mudah dipahami.
2. Consistency: komponen dan pola interaksi harus konsisten.
3. Thumb-Friendly: tindakan utama mudah dijangkau satu tangan.
4. Financial Transparency: nominal, pembayar, dan status harus jelas.
5. Accessible by Default: aksesibilitas diterapkan sejak awal.
6. Performance First: hindari elemen visual yang membebani aplikasi.

## 2.4 Larangan Visual

JANGAN menggunakan:
- Glassmorphism.
- Neumorphism berlebihan.
- Gradient dekoratif pada hampir semua komponen.
- Shadow tebal dan berlapis.
- Kartu bertumpuk tanpa hierarki informasi.
- Warna neon yang tidak diperlukan.
- Terlalu banyak warna aksen.
- Ikon dekoratif tanpa fungsi.
- Animasi berlebihan.
- Ilustrasi stok yang tidak memiliki tujuan.
- Komponen yang terlihat seperti hasil template AI generik.

Pengganti:
- Surface Material 3 yang bersih.
- Border tipis dan elevation seperlunya.
- Warna berdasarkan semantic roles.
- Ikon Material yang konsisten.
- Tipografi dengan hierarki jelas.
- Whitespace yang terukur.
- Komponen native Material 3.

---

# 3. DESIGN TOKENS

Nilai token desain di bawah ini disinkronkan dengan **Figma v4 (`Design System Foundations v4`, `1:4`)** sesuai **`DEC-012`** (menggantikan nilai warna lama `DEC-002`). Seluruh pasangan warna wajib diuji rasio kontrasnya agar memenuhi minimal **4.5:1** untuk teks normal dan **3:1** untuk teks besar/elemen UI (WCAG 2.1 Level AA).

## 3.1 Color Palette

### Core & Neutral Palette

| Token | Nilai Hex | RGB (0–1) Figma | Penggunaan |
|---|---|---|---|
| Primary Teal | `#0D9488` | `0.051, 0.580, 0.533` | Tombol utama, CTA, tab aktif, chip terpilih, bingkai viewfinder |
| Primary Dark | `#0F766E` | `0.059, 0.463, 0.431` | Variasi aksen teal gelap / pressed state |
| On Primary | `#FFFFFF` | `1.000, 1.000, 1.000` | Teks dan ikon di atas Primary Teal |
| Primary Container | `#CCF2ED` | `0.800, 0.950, 0.930` | Pill brand (`URUNANAJA`), highlight halus |
| Slate 900 (`On Surface`) | `#0F172A` | `0.059, 0.090, 0.165` | Teks utama, blok Hero Saldo gelap, canvas gelap Splash & Kamera |
| Slate 500 (`On Surface Variant`) | `#64748B` | `0.392, 0.455, 0.545` | Teks sekunder, metadata transaksi, label non-aktif |
| App Background | `#F8FAFC` | `0.973, 0.980, 0.988` | Latar belakang utama seluruh layar terang |
| Card Surface | `#FFFFFF` | `1.000, 1.000, 1.000` | Kartu konten, input field, bottom navigation, dialog, tombol sekunder |
| Border (`Outline`) | `#E2E8F0` | `0.886, 0.910, 0.941` | Garis tepi `1px`–`1.5px` kartu, input, divider |

### Semantic Colors

| Status | Base Hex | Background (`Container`) | Border (`Stroke`) | Text Hex | Penggunaan |
|---|---|---|---|---|---|
| **Success** (Lunas / Selesai) | `#10B981` | `#ECFDF5` | `#A7F3D0` (`1px`) | `#047857` (chip) / `#10B981` (inline) | Status lunas & tugas piket selesai |
| **Warning** (Menunggu) | `#F59E0B` | `#FFFBEB` | `#FDE68A` (`1px`) | `#B45309` (chip) / `#F59E0B` (inline) | Status menunggu konfirmasi & giliran piket |
| **Error** (Belum Bayar / Destruktif) | `#EF4444` | `#FEF2F2` | `#FECACA` (`1px`) | `#B91C1C` (chip) / `#EF4444` (inline) | Status belum dibayar, validasi gagal, tombol keluar |
| **Info** | `#245B9A` | — | — | `#245B9A` | Informasi pendukung tambahan |

### Dark-Surface, Quick-Action Tints & Avatar Accents (Figma v4)

| Kategori | Token / Elemen | Nilai Warna | Penggunaan di Figma v4 |
|---|---|---|---|
| **Dark Surface** | Highlight Teal | `#2BD4BF` (`0.17, 0.83, 0.75`) | Teks eyebrow hero saldo, badge tugas hari ini, garis laser scanner |
| **Dark Surface** | Subtitle on Dark | `#B3BFD9` (`0.70, 0.75, 0.85`) | Teks sekunder pada Hero Card (`SCR-04`) dan Hero Piket (`SCR-08`) |
| **Dark Surface** | Muted Icon / Caption | `#99A6B8` (`0.60, 0.65, 0.72`) | Subteks Splash (`SCR-01`) dan label tab non-aktif |
| **Dark Surface** | Glass-free Translucent Pill | `#FFFFFF` @ `8%` / `12%` / `15%` opacity | Pill versi Splash, tombol sekunder di Hero Card, kontrol kamera |
| **Quick Actions** | Catat / Scan / Piket / Laporan | `#0D9488`, `#3380E6`, `#F59E0B`, `#8C59D9` | Lingkaran `48dp` dengan fill `15%` opacity + ikon warna penuh |
| **Avatar Dummy** | Kamu / Ahmad / Habibi / Axell | `#FFD94D` (Profil `#F59E0B`), `#BFE3D1`, `#CCD6F5`, `#F5C9D6` | Kartu ringkas saldo anggota (`SCR-04`) & profil (`SCR-10`) |

Aturan:
- Jangan mengandalkan warna saja untuk membedakan status.
- Setiap status harus disertai ikon Material (bukan emoji) dan teks eksplisit.
- Pastikan kontras teks normal minimal 4.5:1 (termasuk verifikasi pasangan teks hijau `#10B981` / amber `#F59E0B` / merah `#EF4444` vs teks chip gelap `#047857` / `#B45309` / `#B91C1C` pada latar terang).
- Jangan menggunakan warna semantic untuk dekorasi tanpa alasan.

## 3.2 Typography

Gunakan font **Inter** (`google_fonts`) dengan bobot `Regular` (400), `Medium` (500), `SemiBold` (600), dan `Bold` (700) sesuai `DEC-001`.

Gunakan `FontFeature.tabularFigures()` pada angka nominal uang agar angka ribuan sejajar rapi dan mudah dipindai secara visual.

| Role (Figma v4) | Ukuran (px/sp) | Weight | Padanan Material 3 Flutter | Penggunaan |
|---|---:|---|---|---|
| Brand Glyph | `44` | Bold (700) | Custom Display | Ikon huruf `U` pada `SCR-01 Splash` |
| Nominal Display | `32–36` | Bold (700) | `displaySmall` / `headlineLarge` | Input nominal `SCR-05` (`36`), Hero saldo `SCR-04` (`34`), Total `SCR-07` & `SCR-09` (`32`) |
| Headline | `24–32` | Bold (700) | `headlineMedium` / `headlineSmall` | Wordmark Splash (`32`), Onboarding title (`26`), Login heading (`24`) |
| Section Heading | `18–20` | Bold (700) | `titleLarge` | Greeting `SCR-04` (`18`), Duty hero `SCR-08` (`20`), Dialog title `SCR-10` (`18`) |
| Top Bar | `17` | SemiBold (600) | `titleMedium` | Judul top bar halaman (`SCR-05`–`SCR-10`) |
| Card Title & CTA | `15–16` | SemiBold / Bold | `titleMedium` / `labelLarge` | Judul card (`15–16`), label tombol primary & secondary `54dp` (`15`) |
| Body & Input | `13–14` | Regular / Medium / SemiBold | `bodyLarge` / `bodyMedium` | Deskripsi (`14`), isi input (`14`), item transaksi, sub-label (`13`) |
| Label, Status, Metadata | `11–12` | Regular / Medium / SemiBold | `bodySmall` / `labelMedium` | Status bar (`12`), bottom nav label (`11`), metadata item (`11`), chip status (`11`) |
| Compact Badge | `10` | SemiBold (600) | `labelSmall` *(Perlu verifikasi A11y)* | Badge status ringkas pada list transaksi (`SCR-04`) dan jadwal (`SCR-08`) |

**Guardrail Aksesibilitas & Font Scaling (`DEC-009` & `OPN-010`):**
- **Jangan menganggap ukuran kecil pada mock Figma (`10–12 px`) otomatis aman untuk seluruh skala font dan pembacaan mobile.**
- Status `OPN-010` masih `OPEN` terkait batas minimal font keterangan (`14sp` di `PRD.md` vs `12sp` Body Small di `DESIGN.md`). Pada kode produksi Flutter, ukuran teks metadata wajib mematuhi keputusan final `OPN-010` dan memastikan badge `10–11 px` dinaikkan bila tidak memenuhi keterbacaan.
- Seluruh layar wajib mendukung pembesaran teks sistem (`MediaQuery.textScaler`) hingga **200%** tanpa pemotongan teks (*no text clipping* / *overflow*) dengan menghindari container ber-tinggi tetap (`height` statis) pada teks yang dapat membungkus baris.

## 3.3 Layout & Spacing System

Acuan kanvas Figma v4 menggunakan perangkat **Android Compact (`412 × 917 dp`)** dengan grid kelipatan `4 dp` / `8 dp` serta micro-spacing `2–6 dp`:

| Parameter Layout | Nilai Figma v4 | Padanan Implementasi Flutter |
|---|---:|---|
| Target Frame Reference | `412 × 917 dp` | Responsif via `LayoutBuilder` / `MediaQuery` + `SafeArea` |
| Horizontal Page Margin | `20 dp` | `EdgeInsets.symmetric(horizontal: 20)` |
| Effective Content Width | `372 dp` | `double.infinity` di dalam padding horizontal `20 dp` |
| Top Header Bar | `48 dp` | `AppBar` / header `48 dp` + `statusBarsPadding` (`SafeArea`) |
| Bottom Navigation Bar | `72 dp` | `NavigationBar(height: 72)` + `navigationBarsPadding` |
| Gesture Navigation Pill | `108 × 4 dp` | Dikelola oleh system insets Android (`enableEdgeToEdge`) |
| Spacing Scale | `2, 4, 6, 8, 10, 12, 14, 16, 18, 20, 24 dp` | Jarak antarsection `16 dp`, padding internal card `14–20 dp`, dialog `24 dp` |

## 3.4 Shape dan Radius

| Komponen | Radius Figma v4 | Penggunaan |
|---|---:|---|
| Progress Bar & Gesture Pill | `2–5 dp` | Track scanner OCR, bar grafik, indicator |
| Tab Aktif & Tombol Mini | `8–12 dp` | Segmented tab inner, tombol salin/bagikan, row item dalam card |
| Text Field (`Input`) | `14 dp` | Field form login & input pengeluaran |
| Status Chip | `14 dp` | Pill status Lunas, Belum Bayar, Menunggu |
| Primary & Secondary Button | `16 dp` | Tombol utama/sekunder penuh (`372 × 54 dp`) |
| Row Transaksi | `16 dp` | Kartu ringkas item pengeluaran di Beranda |
| Card Besar, Hero & Dialog | `20–24 dp` | Card konten utama (`20 dp`), Hero Saldo, Hero Piket, AlertDialog (`24 dp`) |
| Brand Glyph & Avatar Besar | `28–38 dp` | Ikon aplikasi Splash (`28 dp`), avatar profil (`28 dp`), shutter kamera (`38 dp`) |

## 3.5 Elevation & Border

- Gaya visual **Clean Flat Crisp Slate** menggunakan **elevasi datar (`0 dp`)** untuk seluruh kartu dan panel standar.
- Pemisahan hierarki antarpermukaan dilakukan dengan **hairline border `1px` `#E2E8F0`** (`1.5px` pada `Secondary Button` dan kotak highlight aktif) serta perbedaan warna antara latar `#F8FAFC` dan kartu `#FFFFFF`.
- Tidak menggunakan shadow tebal/berlapis maupun efek glassmorphism (`BackdropFilter` blur). Dialog modal menggunakan overlay gelap (`#000000` @ `60%` opacity) sesuai standar Material 3.

---

# 4. COMPONENT GUIDELINES

Gunakan komponen Material 3 bawaan Flutter yang dipetakan dari master component Figma v4 (`Design System Foundations v4`, `1:4`). **Catatan aksesibilitas:** seluruh tombol atau chip interaktif di Flutter wajib memiliki area sentuh minimal **48 × 48 dp** meskipun ukuran visual pada mock Figma lebih ringkas.

## 4.1 Buttons

Komponen Figma v4 & padanan Flutter Material 3:
- **`v4 / Button / Primary`** (`372 × 54 dp`, radius `16 dp`, fill `#0D9488`, text `#FFFFFF` `15px` SemiBold) → Flutter **`FilledButton`** (`minimumSize: Size.fromHeight(54)`).
- **`v4 / Button / Secondary`** (`372 × 54 dp`, radius `16 dp`, fill `#FFFFFF`, border `1.5px #E2E8F0`, text `#0F172A` `15px` SemiBold) → Flutter **`OutlinedButton`**.
- **TextButton & IconButton** (`48 × 48 dp`, mis. tombol Back, Notifikasi, Tutup Kamera, Flash) → Flutter `TextButton` / `IconButton` dengan constraint minimal `48 × 48 dp`.
- **Tombol Mini pada Mock** (mis. `Salin` `54 × 32 dp`, `Bagikan` `68 × 32 dp`, `Bayar Sekarang` / `Rincian Utang` `160 × 42 dp`) → Di Flutter wajib dibungkus `ConstrainedBox(minWidth: 48, minHeight: 48)` atau `MaterialTapTargetSize.padded` agar tidak melanggar target sentuh `48 dp`.
- **FloatingActionButton (FAB) "Catat" (`DEC-015`):** Aksi utama untuk membuka Form Catat Pengeluaran (`SCR-05`), **bukan** tab kelima di Bottom Navigation. Menggunakan Primary Teal `#0D9488`, foreground `#FFFFFF`, ikon vektor Material (`Icons.add`), ukuran standar Material 3 `56 × 56 dp` (memenuhi touch target minimal `48 × 48 dp`), sudut membulat `16 dp` sesuai bahasa bentuk M3/v4 tanpa glow atau glassmorphism, serta dilengkapi `tooltip` / `Semantics` (`"Catat Pengeluaran"`).

Ketentuan:
- Target sentuh minimal 48 × 48 dp.
- Jarak antartarget minimal 8 dp.
- Label tombol harus jelas dan menggunakan kata kerja.
- Hindari terlalu banyak tombol utama dalam satu layar.
- Tampilkan loading ketika proses sedang berjalan.
- Nonaktifkan tombol ketika aksi tidak valid atau sedang diproses.

## 4.2 Cards

Padanan Flutter Material 3 untuk Card Figma v4: **`Card` / `OutlinedCard`** dengan `elevation: 0`, warna `#FFFFFF` (atau `#0F172A` untuk Hero Saldo/Hero Piket), radius `20 dp` (row list `16 dp`), dan `BorderSide(width: 1, color: Color(0xFFE2E8F0))`.

Aturan:
- Satu card harus memiliki tujuan informasi yang jelas.
- Jangan memasukkan terlalu banyak informasi dalam satu card.
- Jangan membuat setiap elemen menjadi card.
- Gunakan hierarki judul, isi, dan metadata.

## 4.3 Text Fields

Gunakan `TextField` atau `TextFormField` dengan `InputDecorationTheme` Material 3 (`fillColor: #FFFFFF` atau `#F1F5F9`, radius `14 dp`, border `#E2E8F0`, focused border `#0D9488`).

Ketentuan:
- Label harus selalu jelas di atas field (tidak mengandalkan placeholder saja).
- Placeholder hanya sebagai contoh input.
- Pesan kesalahan tampil dekat di bawah field dengan ikon + teks.
- Tampilkan format Rupiah untuk nominal dengan `tabularFigures()`.
- Validasi tidak hanya dilakukan melalui warna.
- Pertahankan nilai input ketika form mengalami rebuild atau lifecycle change (`RestorationMixin` / draft).

## 4.4 Status Chips

Master Figma v4 mendefinisikan 3 chip (`radius: 14 dp`, tinggi visual `28 dp`, atau `22–24 dp` di list):
- **`v4 / Chip / Lunas`** (`#ECFDF5` bg, `#A7F3D0` stroke `1px`, `#047857` text) → Flutter: ikon `Icons.check_circle_outline` + teks `"Lunas"`.
- **`v4 / Chip / Menunggu`** (`#FFFBEB` bg, `#FDE68A` stroke `1px`, `#B45309` text) → Flutter: ikon `Icons.schedule` + teks `"Menunggu konfirmasi"`.
- **`v4 / Chip / Belum Bayar`** (`#FEF2F2` bg, `#FECACA` stroke `1px`, `#B91C1C` text) → Flutter: ikon `Icons.warning_amber_rounded` + teks `"Belum bayar"`.
- **Status Offline PRD** → Ikon `Icons.cloud_off` + teks `"Menunggu sinkron"`.

**Larangan Emoji:** Mock Figma v4 memakai karakter emoji/simbol teks (`✓`, `⏳`, `✕`, `👋`, `🔔`, `📷`, `🧹`, `📊`, `📥`). Pada implementasi kode Flutter **dilarang memakai emoji** — ganti seluruhnya dengan ikon vektor Material Icons / Material Symbols (`AGENTS.md`). Bila chip bersifat interaktif (seperti filter kategori), wajib memiliki target sentuh `48 dp`.

## 4.5 Dialog dan Bottom Sheet

Gunakan:
- AlertDialog untuk konfirmasi tindakan penting.
- ModalBottomSheet untuk pilihan atau tindakan tambahan.
- SnackBar untuk feedback singkat.
- Tooltip untuk ikon yang kurang jelas.

Jangan menggunakan dialog untuk informasi sederhana yang dapat ditampilkan langsung pada halaman.

## 4.6 Loading, Error, dan Empty State

Setiap halaman yang mengambil data harus memiliki:
- Loading state.
- Success state.
- Empty state.
- Error state.
- Offline state jika relevan.

Contoh:
- Loading: indikator progress yang tidak menghalangi seluruh aplikasi jika tidak diperlukan.
- Empty: "Belum ada transaksi."
- Error: "Data belum berhasil dimuat. Coba lagi."
- Offline: "Kamu sedang offline. Perubahan akan disinkronkan saat koneksi tersedia."

---

# 5. NAVIGATION GUIDELINES

## 5.1 Navigation Principles

- Navigasi utama harus mudah dijangkau ibu jari.
- Gunakan pola navigasi Material 3.
- Hindari menu yang terlalu dalam.
- Pertahankan konsistensi posisi tombol kembali.
- Jangan menghilangkan data form tanpa konfirmasi.

## 5.2 Bottom Navigation & FAB "Catat" (`DEC-015` — Resolusi `OPN-011`)

Berdasarkan persetujuan resmi pemilik proyek (`DEC-015`, menyelesaikan konflik `OPN-011`), arsitektur navigasi utama menggunakan **Material Design 3 `NavigationBar` dengan 4 destinasi** dan **1 FloatingActionButton (FAB) "Catat"** untuk aksi pencatatan pengeluaran:

### Susunan 4 Destinasi Resmi
1. **Beranda** (`/beranda`): Ringkasan saldo utang-piutang, tagihan aktif, tugas piket hari ini, daftar transaksi terbaru beserta tautan cepat (`"Lihat Semua"`) menuju daftar riwayat transaksi di **Laporan**.
2. **Piket** (`/piket`): Papan jadwal piket mingguan rotasi round-robin dan aksi Tandai Selesai.
3. **Laporan** (`/laporan`): Halaman utama untuk **Riwayat Transaksi Berfilter (`P0-9`, wajib MVP)** serta placeholder/menu **P2** untuk grafik dan ekspor laporan (`DEF-001` — tetap ditunda hingga Tahap 3.2).
4. **Profil** (`/profil`): Profil pengguna, informasi rumah, kode undangan 6 karakter, pengaturan notifikasi, dan logout.

### Aksi Utama: FAB "Catat"
- **FAB "Catat"** (`FloatingActionButton` pada `Scaffold`) memicu alur **Catat Pengeluaran** (`/transaksi/baru` / `SCR-05`).
- **FAB "Catat" bukan merupakan tab kelima** di `NavigationBar`.

### Spesifikasi Visual & Aksesibilitas (*Clean Flat Crisp Slate* — Figma v4)
- **Container `NavigationBar`:** Tinggi `72 dp` ditambah system inset bawah (`SafeArea` / `navigationBarsPadding`), latar `#FFFFFF`, hairline top border `1px #E2E8F0` (`elevation: 0`), tanpa glassmorphism, tanpa glow, dan tanpa decorative gradient.
- **Active State:** Ikon Material + label teks `#0D9488` (`Primary Teal`), indikator aktif `#CCF2ED` (`Primary Container`) berbentuk pill datar tanpa efek cahaya.
- **Inactive State:** Ikon Material + label teks `#64748B` (`Slate 500`).
- **Ikon & Label:** Wajib menggunakan satu set ikon vektor Material Icons yang konsisten (bukan emoji) **selalu disertai label teks** (`NavigationDestinationLabelBehavior.alwaysShow`).
- **Touch Target & Spacing:** Distribusi 4 destinasi simetris dengan area sentuh minimal **`48 × 48 dp`** per destinasi dan jarak antar-target memadai; mendukung pembesaran font sistem hingga **`200%`** (`DEC-009`) tanpa pemotongan teks label (bungkus dengan layout adaptif/elipsis aman atau pembatasan baris terukur bila perlu).
- **Akses Riwayat Transaksi (`P0-9`):** Tetap menjadi requirement **P0** dan dapat diakses secara langsung melalui tab **Laporan** (tab ke-3) maupun dari bagian transaksi terkini (`"Lihat Semua"`) pada **Beranda** (tab ke-1).

*Catatan Historis & Sinkronisasi Figma:* Keputusan lama `DEC-005` (`Beranda, Riwayat, Piket, Pengaturan`) telah ditandai `SUPERSEDED` oleh `DEC-015`. Susunan 4 destinasi pada layar Figma v4 (`SCR-04/08/09/10`) sudah menggunakan `Beranda, Piket, Laporan, Profil`, sementara master component `v4 / Bottom Nav / 4 Tabs` (`1:4`) masih mencantumkan label `Catat` pada tab ke-2 dan akan diselaraskan pada pembaruan Figma berikutnya tanpa mengubah prioritas P0. Jangan menambah destinasi kelima.

## 5.3 Thumb Zone

Prioritaskan:
- Tombol utama pada area bawah yang mudah dijangkau.
- Navigasi utama di bagian bawah.
- Kontrol sekunder tidak mendominasi area atas.
- Form panjang dapat di-scroll.
- Hindari aksi penting yang hanya dapat diakses melalui ikon kecil di pojok atas.

---

# 6. SCREEN DESIGN SPECIFICATIONS & PROTOTYPE AUDIT

Inventarisasi layar disinkronkan antara **Figma v4 (`UrunanAja v4 - Redesign`, Page `1:3`, frame `412 × 917 dp`)** dan **`PRD.md`**. Keberadaan layar atau komponen pada prototipe Figma v4 **tidak otomatis mengubah status cakupan PRD (`DEC-014`)**.

## 6.1 Daftar Layar & Rekonsiliasi Cakupan (Task 0.2.2)

### SCR-01 — Splash (`SCR-01 Splash`, Frame `1:56`)
- **Tujuan layar:** Identitas brand awal serta pemeriksaan sesi login Firebase Auth dan keanggotaan rumah (target *cold start* $\le 3$ detik).
- **Informasi utama:** Ikon glyph `U`, wordmark `UrunanAja`, tagline `"Kelola Patungan & Piket Kost Tanpa Ribet"`, dan badge status.
- **Komponen UI:** Canvas gelap `#0F172A`, badge ikon `96 × 96 dp` (`#0D9488`, radius `28`), wordmark `32px` Bold, pill status transparan (`8%` white). *(Pada implementasi Flutter, pastikan badge status memakai teks alami seperti `"Memeriksa sesi..."` dan hindari copy `"Klik untuk Mulai"` yang hanya untuk demo prototype).*
- **Aksi pengguna:** Menunggu pengecekan sesi otomatis (pada prototype Figma: klik layar untuk lanjut).
- **Navigasi masuk & keluar:** Entry point aplikasi (`/` / `/splash`) $\rightarrow$ keluar ke `/beranda` (sudah login + punya rumah), `/rumah/setup` (sudah login belum punya rumah), atau `/login` (belum login; atau `SCR-02 Onboarding` bila `OPN-012` disetujui).
- **Status/kondisi penting:** Loading inisialisasi; fallback bila koneksi lambat/offline (cek cache sesi).
- **Keterkaitan PRD:** `P0-1`, `DEC-003` (*Splash saja* masih berlaku).
- **Status cakupan:** **`P0`**.

### SCR-02 — Onboarding (`SCR-02 Onboarding`)
- **Tujuan layar:** Edukasi ringkas nilai utama aplikasi sebelum masuk/daftar (patungan transparan, piket, pengingat).
- **Informasi utama:** Indikator langkah (`1 dari 3`), ilustrasi struk `"Patungan 4 Orang ✓"`, judul `"Patungan Transparan, Tanpa Canggung"`, deskripsi singkat.
- **Komponen UI:** Top bar dengan tombol `"Lewati"` (`60 × 48 dp`), Hero Illustration Card (`#FFFFFF`, stroke `#E2E8F0`, radius `24`), pagination dots, Primary Button `"Mulai Sekarang"` (`372 × 54 dp`, `#0D9488`). *(Figma v4 baru menyediakan slide 1 dari 3).*
- **Aksi pengguna:** Tap `"Lewati"`, tap `"Mulai Sekarang"`.
- **Navigasi masuk & keluar:** Dari `SCR-01 Splash` (hanya pada prototype) $\rightarrow$ ke `SCR-03 Login & Daftar`.
- **Status/kondisi penting:** Berkonflik dengan `DEC-003` (*Splash saja*).
- **Keterkaitan PRD:** Tidak termasuk `PRD.md` v1.0 (`DEC-003`).
- **Status cakupan:** **`PENDING_OWNER_APPROVAL`** (`OPN-012` — jangan diimplementasikan sebelum pemilik proyek menyetujui).

### SCR-03 — Login & Daftar (`SCR-03 Login & Daftar`)
- **Tujuan layar:** Autentikasi akun pengguna melalui Email/Kata Sandi atau Google Sign-In serta akses ke pendaftaran akun baru.
- **Informasi utama:** Badge `"URUNANAJA"`, judul `"Masuk ke Rumah Kost"`, tab Masuk / Daftar Akun, field Email dan Kata Sandi.
- **Komponen UI:** Segmented Tab Auth (`48 dp`), Input field (`50 dp`, radius `14`, label di atas field), tombol `"Lihat"` untuk toggle password (perluas target sentuh ke `48 dp`), `FilledButton` `"Masuk Sekarang"` (`54 dp`), `OutlinedButton` `"Masuk dengan Google"` (`52 dp`).
- **Aksi pengguna:** Isi email & kata sandi, toggle visibilitas sandi, tap `"Masuk Sekarang"`, tap `"Masuk dengan Google"`, pindah tab `"Daftar Akun"`.
- **Navigasi masuk & keluar:** Dari `SCR-01`/`SCR-02` atau logout dari `SCR-10 Dialog` $\rightarrow$ ke `/rumah/setup` (belum punya rumah) atau `/beranda` (sudah punya rumah). *Catatan: `Tab Daftar` belum memiliki target layar di prototype v4.*
- **Status/kondisi penting:** Validasi format email, panjang sandi min 8 karakter, error kredensial umum (tanpa membocorkan akun terdaftar), offline & retry backoff, serta `OPN-002` (kebijakan verifikasi email).
- **Keterkaitan PRD:** `P0-1`.
- **Status cakupan:** **`P0`** (State tab `"Daftar Akun"` dan layar lanjutan `/rumah/setup` wajib dilengkapi pada implementasi Flutter).

### SCR-03b — Buat / Gabung Rumah *(Wajib di PRD, Belum Ada di Halaman Figma v4)*
- **Tujuan layar:** Menghubungkan pengguna yang baru login dengan rumah kontrakan/kos (membuat grup baru atau bergabung lewat kode undangan 6 karakter).
- **Informasi utama:** Pilihan `"Buat Rumah Baru"` (hanya input **Nama Rumah** 3–40 karakter sesuai `DEC-004`) atau `"Gabung Rumah"` (kode undangan 6 karakter tanpa 0, O, 1, I).
- **Komponen UI:** Mengikuti token `Clean Flat Crisp Slate`: option tile card `#FFFFFF` border `#E2E8F0` / `#0D9488`, input field radius `14 dp`, `FilledButton` `54 dp`.
- **Aksi pengguna:** Pilih buat atau gabung, isi nama rumah atau kode 6 karakter, submit.
- **Navigasi masuk & keluar:** Dari `SCR-03 Login` (bila belum punya rumah) $\rightarrow$ ke `SCR-04 Beranda`.
- **Status/kondisi penting:** Kode tidak valid menampilkan error sopan (HTTP 404) tanpa menghapus input; tombol nonaktif saat offline.
- **Keterkaitan PRD:** `P0-2`, `DEC-004`.
- **Status cakupan:** **`P0`** *(Gap desain pada Figma v4 dicatat di `OPN-016` — wajib diimplementasikan di Flutter mengikuti gaya v4)*.

### SCR-04 — Beranda (`SCR-04 Beranda`)
- **Tujuan layar:** Dashboard utama menampilkan posisi utang-piutang pribadi, akses aksi cepat, saldo tiap anggota, dan transaksi terbaru.
- **Informasi utama:** Sapaan & nama rumah (`Halo, Ryfaathir` / `Kost Gracia 2 • Kamar 2`), total utang/piutang di Hero Card (`Rp 45.000`, 2 tagihan menunggu), 4 Quick Actions (`Catat`, `Scan Struk`, `Piket`, `Laporan`), saldo 4 anggota, dan 3 transaksi terakhir.
- **Komponen UI:** Header sapaan + icon button notifikasi (`48 × 48 dp`), Hero Card gelap (`#0F172A`, radius `24`), 4 Quick Action circular buttons (`48 dp` icon container + label), horizontal row kartu saldo anggota (`85 × 78 dp` — perlu adaptasi lebar agar aman pada text scaling 200%), list row transaksi (`68 dp`, radius `16`) + status chip, Bottom Navigation (`72 dp`).
- **Aksi pengguna:** Tap Quick Actions (`Catat`, `Scan Struk`, `Piket`, `Laporan`), tap item transaksi, tap tab Bottom Nav; tombol Hero `Bayar Sekarang`, `Rincian Utang`, `Notifikasi`, dan `Lihat Semua` belum terhubung di prototype v4.
- **Navigasi masuk & keluar:** Dari Login / tab `Beranda` $\rightarrow$ ke `SCR-05` (via **FAB "Catat"** atau Quick Action `Catat`), `SCR-06`, `SCR-07` (klik transaksi), `SCR-08` (Tab `Piket`), `SCR-09` (Tab `Laporan` atau tautan `"Lihat Semua"` riwayat transaksi), `SCR-10` (Tab `Profil`).
- **Status/kondisi penting:** Format ringkas `-Rp45rb` pada mock Figma wajib diganti menjadi format Rupiah utuh (`Rp 45.000`, `tabularFigures()`); empty state bila belum ada transaksi; label offline `"Data terakhir disinkron"`; emoji pada mock (`👋`, `🔔`, `📷`, `🧹`, `📊`) diganti Material Icons.
- **Keterkaitan PRD:** `P0-6`, `P0-3`, `P0-8`, `P0-9`.
- **Status cakupan:** **`P0`** *(Tombol `Bayar Sekarang` tidak boleh langsung melunaskan tanpa alur 2-langkah `P0-5`)*.

### SCR-05 — Tambah Pengeluaran (`SCR-05 Tambah Pengeluaran`)
- **Tujuan layar:** Form pencatatan pengeluaran bersama (nominal, keperluan, kategori, pembagian peserta, dan lampiran struk opsional).
- **Informasi utama:** Nominal besar (`Rp 120.000`), keperluan belanja, chip kategori, pembagian rata 4 anggota (`Rp 30.000/orang`), kotak aksi foto struk.
- **Komponen UI:** Top Header Bar `48 dp` dengan tombol kembali, Card Display Nominal (`radius 20`), Card Detail Keperluan + category filter chips (wajib target sentuh `48 dp` di Flutter), Card Model Pembagian + chip peserta, slot attachment struk (`68 dp`, border `#0D9488`), `FilledButton` `"Simpan Pengeluaran"` (`54 dp`).
- **Aksi pengguna:** Input nominal (`> 0`), isi keperluan, pilih kategori, pilih mode pembagian (`Bagi Rata` / `Pilih Anggota` sesuai `P0-3`), isi nama toko opsional + saran LBS (`DEC-008`), pilih pembayar utama, lampirkan foto struk opsional, tap `"Simpan Pengeluaran"`.
- **Navigasi masuk & keluar:** Dari **FAB "Catat"** (utama, sesuai `DEC-015`) atau Quick Action `Catat` pada `SCR-04 Beranda` $\rightarrow$ ke `SCR-06 Kamera` (opsional) atau `SCR-07 Detail Transaksi` setelah simpan.
- **Status/kondisi penting:** (1) Label `"Pindai Struk Otomatis (OCR)"` pada Figma v4 berstatus **`PROTOTYPE_ONLY` / OUT OF SCOPE** (`OPN-013`) — di Flutter diganti `"Lampirkan Foto Struk"` (`P0-4`); (2) Wajib melengkapi mode `"Pilih Anggota"`, field `"Nama Toko"` + tombol `"Isi dari Lokasi"` (`P1-4`), pemilih pembayar utama, serta pratinjau selisih pembulatan ke pembayar utama; (3) Pemulihan draf lokal `shared_preferences` (`P1-7`) & antrean `"Menunggu sinkron"` saat offline.
- **Keterkaitan PRD:** `P0-3`, `P0-4`, `P1-4`, `P1-7`.
- **Status cakupan:** **`P0`** (untuk Split Bill & lampiran foto manual), **`P1`** (LBS & pemulihan draf), **`PROTOTYPE_ONLY`** (label OCR).

### SCR-06 — Kamera Viewfinder (`SCR-06 Kamera Viewfinder`)
- **Tujuan layar:** Mengambil foto struk belanja dari kamera perangkat atau memilih dari galeri untuk dikompresi (`<= 500 KB` di `Isolate.run`).
- **Informasi utama:** Area viewfinder panduan struk, kontrol flash & tutup, kontrol bawah (Galeri, Shutter, Input Manual).
- **Komponen UI:** Canvas gelap `#0F172A`, Top Bar kamera (`Tutup 48dp`, judul, `Flash 48dp`), viewfinder (`320 × 500 dp`, border `#0D9488`), tombol Galeri (`52dp`), tombol Shutter (`76dp`), tombol Input Manual (`52dp`).
- **Aksi pengguna:** Ambil foto (shutter), toggle flash, buka galeri, tutup kamera / kembali ke input manual.
- **Navigasi masuk & keluar:** Dari `SCR-04` (`Scan Struk`) atau `SCR-05` $\rightarrow$ ke `SCR-05` (dengan lampiran terkompresi) atau `SCR-07` pada demo prototype.
- **Status/kondisi penting:** (1) Garis laser scanner & konsep OCR pada mock berstatus **`PROTOTYPE_ONLY` / OUT OF SCOPE** (`OPN-013`); (2) Sesuai `DEC-011`, pratinjau foto struk tidak menyediakan editor crop/rotate — cukup tampilkan hasil foto + `"Ambil Ulang"` / `"Gunakan Foto"`; (3) Wajib tangani penolakan izin kamera/galeri dengan penjelasan dan arahkan ke Pengaturan sistem; (4) Pada prototype v4, `Button Shutter` langsung melompat ke `SCR-07` tanpa melewati pratinjau/`SCR-05` — alur produksi wajib melewati pratinjau & kompresi Isolate kembali ke form transaksi.
- **Keterkaitan PRD:** `P0-4`, `P1-3`, `DEC-011`.
- **Status cakupan:** **`P0`** (Kamera/galeri + pratinjau + kompresi), **`PROTOTYPE_ONLY`** (laser OCR).

### SCR-07 — Detail Transaksi (`SCR-07 Detail Transaksi`)
- **Tujuan layar:** Menampilkan rincian transaksi, foto struk, pembagian tagihan tiap anggota, serta menjalankan alur pelunasan dua tahap dan penagihan sopan.
- **Informasi utama:** Judul transaksi (`Token Listrik 100rb`), status chip transaksi, nominal total (`Rp 100.000`), pembayar & tanggal, daftar pembagian per anggota (`Rp 25.000/orang`) beserta statusnya.
- **Komponen UI:** Top Header Bar `48 dp`, Card Header Transaksi (`radius 20`), Card Status Anggota (`radius 20` berisi row `56 dp` + badge status), `FilledButton` `"Ingatkan Teman yang Belum Bayar"` (`54 dp`).
- **Aksi pengguna:** Melihat rincian & zoom foto struk (`P0-4`), pihak berutang menekan `"Saya Sudah Bayar"` (`P0-5` Langkah 1), penerima menekan `"Konfirmasi Diterima"` atau `"Tolak"` (`P0-5` Langkah 2), menagih sopan via WhatsApp/SMS/Telepon (`P1-6`) atau Nudge (`P2-3`).
- **Navigasi masuk & keluar:** Dari `SCR-04 Beranda` (klik transaksi), `SCR-05` (setelah simpan), atau notifikasi FCM $\rightarrow$ kembali ke `SCR-04` / `SCR-09`.
- **Status/kondisi penting:** (1) **Inkonsistensi data mock:** Header `SCR-07` di Figma v4 menampilkan `"✓ Lunas"` sementara rincian anggotanya masih berisi `"⏳ Menunggu"` dan `"✕ Belum Bayar"` — implementasi wajib menghitung status agregat secara akurat; (2) Figma v4 belum menampilkan tombol 2-langkah (`Saya Sudah Bayar`, `Konfirmasi Diterima`, `Tolak`), foto struk, dan tombol SMS/Telepon (`OPN-016`) — wajib dilengkapi di implementasi Flutter mengacu `DEC-007` & `P0-5`; (3) Saldo baru berubah setelah Langkah 2; (4) Tombol `"Ingatkan Teman"` harus mematuhi batas **maks 1x per 24 jam** untuk Nudge (`P2-3`), bahasa Indonesia sopan, dan menunggu ketetapan peran `OPN-007`.
- **Keterkaitan PRD:** `P0-4`, `P0-5`, `P0-6`, `P1-6`, `P2-3`.
- **Status cakupan:** **`P0`** (Detail, foto struk, pelunasan 2 tahap), **`P1`** (WhatsApp/SMS/Telepon), **`P2`** (Nudge 24 jam — `DEF-001`).

### SCR-08 — Papan Jadwal Piket (`SCR-08 Papan Jadwal Piket`)
- **Tujuan layar:** Menampilkan jadwal piket mingguan hasil rotasi round-robin serta menandai penyelesaian tugas piket.
- **Informasi utama:** Strip hari mingguan (`Sen 2`–`Min 8`, hari aktif tersorot `#0D9488`), Hero Card tugas hari ini (`"Buang Sampah & Sapu Teras Luar"`, batas waktu, anggota bertugas), daftar jadwal sepekan beserta status (`Selesai` / `Giliran`).
- **Komponen UI:** Top Header Bar `48 dp`, Weekly Day Strip (`7 × 46 × 56 dp` — perlu dipastikan tinggi/lebar adaptif saat skala font 200%), Card Tugas Hari Ini gelap (`#0F172A`, radius `24`) dengan tombol `#0D9488` `"Tandai Sudah Selesai"` (`44 dp` di mock $\rightarrow$ wajib `>= 48 dp` di Flutter), Card Jadwal Sepekan (`radius 20`), Bottom Nav (`72 dp`).
- **Aksi pengguna:** Pilih hari/lihat jadwal sepekan, tekan `"Tandai Sudah Selesai"` (dengan dialog konfirmasi sesuai `Bab 7.2`).
- **Navigasi masuk & keluar:** Dari Quick Action `Piket` atau Tab `Piket` $\rightarrow$ tetap di papan piket / pindah tab Bottom Nav.
- **Status/kondisi penting:** Hanya anggota bertugas atau koordinator yang dapat menandai selesai; otorisasi dijaga Cloud Functions (HTTP 403 bila tidak berhak); antrean `"Menunggu sinkron"` saat offline; catatan tugas harian berpasangan di mock perlu diselaraskan dengan model data `chores/{choreId}` mingguan round-robin (`P0-8`) dan `OPN-003` (daftar tugas statis vs dinamis).
- **Keterkaitan PRD:** `P0-8`, `OPN-003`, `OPN-004`.
- **Status cakupan:** **`P0`**.

### SCR-09 — Riwayat & Laporan (`SCR-09 Riwayat & Laporan`)
- **Tujuan layar:** Menampilkan daftar riwayat transaksi berfilter (`P0-9`) serta ringkasan/ekspor laporan keuangan rumah (`P2-1`, `P2-2`).
- **Informasi utama:** Selector bulan (`November 2026`), total pengeluaran bulanan (`Rp 156.500`, `4 transaksi`), distribusi kategori (`Utilitas 64%`, `Dapur 26%`, `Kebersihan 10%`), tombol unduh laporan.
- **Komponen UI:** Top Header Bar, pill selector bulan (`160 × 36 dp` $\rightarrow$ wajib `48 dp` area sentuh di Flutter), Card Total Pengeluaran (`radius 20`), Card Distribusi Kategori dengan progress bar (`8 dp`), `OutlinedButton` `"Unduh Laporan Bulanan (PDF/Excel)"` (`52 dp`), Bottom Nav (`72 dp`).
- **Aksi pengguna:** Pilih filter rentang tanggal/bulan, kategori, pembayar, status; buka detail transaksi; unduh ekspor (P2).
- **Navigasi masuk & keluar:** Dari **Tab Laporan** (tab ke-3) atau tautan `"Lihat Semua"` pada bagian transaksi terkini di `SCR-04 Beranda` $\rightarrow$ klik item transaksi ke `SCR-07 Detail Transaksi`.
- **Status/kondisi penting:** (1) **Gap Kritis (`OPN-016`):** Mock `SCR-09` Figma v4 belum menampilkan daftar transaksi kronologis berfilter (`P0-9`) dan chip filter aktif serta pagination 20 item — komponen **Riwayat Transaksi Berfilter wajib menjadi inti P0** pada layar ini; (2) Visual grafik distribusi & tombol ekspor berstatus **`P2 / DEFERRED` (`DEF-001`)** dan dilarang ditampilkan sebagai fitur aktif sebelum Tahap 3.2; (3) Penyebutan format **`Excel`** berstatus **`PENDING_OWNER_APPROVAL` (`OPN-015`)** karena PRD `P2-1` hanya menyetujui CSV & PDF; (4) Wajib memiliki *empty state* (`"Belum ada transaksi."`) dan *loading state*.
- **Keterkaitan PRD:** `P0-9` (Riwayat berfilter), `P2-1` (Ekspor CSV/PDF), `P2-2` (Grafik bulanan).
- **Status cakupan:** **`P0`** (Daftar riwayat & filter), **`P2`** (Grafik & Ekspor CSV/PDF — `DEF-001`), **`PENDING_OWNER_APPROVAL`** (Format Excel — `OPN-015`).

### SCR-10 — Pengaturan Profil & Rumah (`SCR-10 Profil & Rumah`)
- **Tujuan layar:** Menampilkan profil pengguna, informasi rumah beserta kode undangan 6 karakter, pengaturan notifikasi/sensor, dan aksi keluar akun.
- **Informasi utama:** Profil (`Ryfaathir`, email, `Kamar 2 • Koordinator Rumah`), kartu rekening BCA (`BCA • 0148291039` + `Salin`), info rumah & kode undangan (`KOS123` + `Bagikan`), tombol destruktif `"Keluar dari Kontrakan Ini"`.
- **Komponen UI:** Top Header Bar, Card Header Profil (`avatar 56dp`), Card Rekening Pembayaran (perlu ditandai non-MVP), Card Info Kontrakan + tombol `Bagikan` (`68 × 32 dp` $\rightarrow$ perbaiki area sentuh ke `48 dp`), tombol destruktif (`#FEF2F2`, stroke `#FECACA`, text `#EF4444`, `52 dp`), Bottom Nav (`72 dp`).
- **Aksi pengguna:** Salin/bagikan kode undangan rumah, ubah pengaturan notifikasi, tap keluar akun / (usulan) keluar rumah.
- **Navigasi masuk & keluar:** Dari **Tab Profil** (tab ke-4) $\rightarrow$ ke `SCR-10 Dialog Konfirmasi Keluar`.
- **Status/kondisi penting:** (1) Kartu **"Rekening Pembayaran Teman" (`BCA • 0148291039`)** berstatus **`PROTOTYPE_ONLY` / OUT OF SCOPE** untuk MVP sesuai `DEC-006` & `OPN-014`; (2) Tombol **"Keluar dari Kontrakan Ini"** berstatus **`PENDING_OWNER_APPROVAL`** sesuai `OPN-009` / `K-05` (berbeda dengan aksi *Logout akun* yang merupakan P0); (3) Kode undangan dummy `KOS123` melanggar aturan kode PRD (memakai huruf `O` dan `1` tidak dianjurkan; PRD melarang karakter ambigu `0, O, 1, I`); (4) Pengaturan sensor shake/cahaya tetap `OPEN` (`OPN-006` `PENDING_SPECIFICATION`).
- **Keterkaitan PRD:** `P0-2`, `DEC-006`, `OPN-006`, `OPN-009`.
- **Status cakupan:** **`P0`** (Profil, kode undangan 6 karakter, notifikasi, logout), **`PROTOTYPE_ONLY`** (Rekening BCA), **`PENDING_OWNER_APPROVAL`** (Keluar dari rumah/kontrakan).

### SCR-10 Dialog — Dialog Konfirmasi Keluar (`SCR-10 Dialog Konfirmasi Keluar`)
- **Tujuan layar:** Mencegah aksi destruktif tanpa konfirmasi eksplisit saat pengguna menekan tombol keluar.
- **Informasi utama:** Judul `"Keluar dari Kost Gracia 2?"`, pesan syarat penyelesaian saldo `Rp0`, dua aksi: `"Batal"` dan `"Ya, Keluar"`.
- **Komponen UI:** Dim overlay `#000000` (`60%` opacity), `AlertDialog` container `340 × 220 dp` radius `24 dp`, tombol `Batal` (`138 × 48 dp` `#F0F2F7`) dan `Ya, Keluar` (`138 × 48 dp` `#EF4444`).
- **Aksi pengguna:** Tap `"Batal"` (tutup dialog) atau `"Ya, Keluar"`.
- **Navigasi masuk & keluar:** Dari `SCR-10` $\rightarrow$ `"Batal"` kembali ke `SCR-10`, `"Ya, Keluar"` kembali ke `SCR-03 Login & Daftar`.
- **Status/kondisi penting:** Pola UI `AlertDialog` konfirmasi destruktif sesuai pedoman Material 3 untuk **Logout akun (`P0`)**, namun alur bisnis **keluar dari keanggotaan rumah (`K-05`)** belum masuk MVP (`OPN-009`).
- **Keterkaitan PRD:** `K-05` / `OPN-009` (keluar rumah), Bab 7.2 (pola konfirmasi aksi penting/logout).
- **Status cakupan:** **`PENDING_OWNER_APPROVAL`** (untuk fitur keluar dari rumah; pola dialog konfirmasi `AlertDialog` berlaku untuk `Logout`).

---

## 6.2 Audit Alur Prototype Figma v4 (Task 0.2.6)

Audit berdasarkan spesifikasi prototype `UrunanAja v4 - Redesign` (`1:3`) dengan total **34 interaksi `ON_CLICK`** dari Flow Start `SCR-01 Splash` (`1:56`). **Audit bersifat read-only — tidak ada modifikasi langsung pada file Figma.**

### A. Interaksi yang Sudah Memiliki Target (34 Koneksi)
1. **Onboarding & Auth (5 koneksi):** `SCR-01 Splash` $\rightarrow$ `SCR-02 Onboarding` (`Dissolve`); `Button Lanjut` & `Button Lewati` $\rightarrow$ `SCR-03` (`Slide In`); `Button Masuk` & `Button Google` $\rightarrow$ `SCR-04 Beranda` (`Slide In`).
2. **Beranda Quick Actions & List (5 koneksi):** `Button Catat` $\rightarrow$ `SCR-05`; `Button Scan` $\rightarrow$ `SCR-06`; `Button Piket` $\rightarrow$ `SCR-08`; `Button Laporan` $\rightarrow$ `SCR-09`; `Item Token Listrik` $\rightarrow$ `SCR-07` (`Slide In`).
3. **Form & Kamera (5 koneksi):** `SCR-05 Button Back` $\rightarrow$ `SCR-04`; `Button Buka Kamera` $\rightarrow$ `SCR-06`; `Button Simpan Pengeluaran` $\rightarrow$ `SCR-07`; `SCR-06 Button Tutup` $\rightarrow$ `SCR-05`; `SCR-06 Button Shutter` $\rightarrow$ `SCR-07` (`Smart Animate`).
4. **Detail Transaksi (1 koneksi):** `SCR-07 Button Back` $\rightarrow$ `SCR-04`.
5. **Navigasi Bottom Nav & Back Antar-Tab (15 koneksi):** Perpindahan `Dissolve` antar-tab `Beranda`, `Piket`, `Laporan`, `Profil` pada `SCR-04`, `SCR-08`, `SCR-09`, `SCR-10`, serta `Button Back` (`Slide Out`) dari `SCR-08`/`SCR-09`/`SCR-10` kembali ke `SCR-04`.
6. **Profil & Dialog Keluar (3 koneksi):** `Button Keluar Kost` $\rightarrow$ `SCR-10 Dialog` (`Dissolve`); `Button Batal Keluar` $\rightarrow$ `SCR-10`; `Button Ya Keluar` $\rightarrow$ `SCR-03` (`Slide Out`).

### B. Interaksi yang Belum Memiliki Target (Dead-End / Unwired Controls)
- `SCR-03`: **`Tab Daftar`** (tidak berpindah ke form registrasi nama/email/sandi).
- `SCR-04`: **`Button Bayar Sekarang`**, **`Button Rincian Utang`**, **`Button Notifikasi`**, dan **`Lihat Semua`** (belum terhubung ke detail utang/riwayat).
- `SCR-05`: Chip kategori (`Dapur`, `Utilitas`, `Kebersihan`), card peserta pembagian, dan tombol input manual kamera (`SCR-06`).
- `SCR-06`: Tombol `Flash` & `Galeri`.
- `SCR-07`: **`Button Ingatkan Teman yang Belum Bayar`** (belum ada feedback snackbar/bottom sheet).
- `SCR-08`: **`Weekly Day Strip`** (`Sen`–`Min`) dan **`Button Tandai Sudah Selesai`** (belum ada dialog konfirmasi / state selesai).
- `SCR-09`: Pill filter bulan **`November 2026 ▾`** dan **`Button Unduh Laporan Bulanan`**.
- `SCR-10`: **`Button Salin`** rekening, **`Button Bagikan`** kode undangan.

### C. Interaksi yang Tidak Sesuai Aturan Bisnis PRD
1. **`SCR-06 Button Shutter` $\rightarrow$ `SCR-07 Detail Transaksi`:** Di prototype langsung melompat ke detail transaksi seolah-olah OCR otomatis membuat transaksi. Bertentangan dengan `PRD.md` (OCR out of scope; foto hanya pratinjau + kompresi $\le 500$ KB lalu kembali mengisi form `SCR-05`, tanpa crop/rotate per `DEC-011`).
2. **`SCR-03 Login` $\rightarrow$ `SCR-04 Beranda` (melewati Setup Rumah):** Prototype tidak menyertakan cabang ke `SCR-03b Buat/Gabung Rumah` (`P0-2`) bagi pengguna baru yang belum memiliki rumah.
3. **`SCR-04 Button Bayar Sekarang` & `SCR-07` tanpa Pelunasan 2 Langkah:** Prototype tidak memodelkan aksi `"Saya Sudah Bayar"` $\rightarrow$ `"Menunggu Konfirmasi"` $\rightarrow$ `"Konfirmasi Diterima"` / `"Tolak"` (`P0-5`, `DEC-007`).
4. **`SCR-07 Button Ingatkan Teman`:** Tidak menampilkan mekanisme batas **1x per 24 jam** (`P2-3`) maupun opsi SMS/Telepon/WhatsApp (`P1-6`).
5. **`SCR-08`, `SCR-09`, `SCR-10` memiliki `Button Back` ke `SCR-04` di Top Bar:** Pada Android Material 3, tab utama di Bottom Navigation bersifat *top-level destinations* dan umumnya tidak memakai tombol Back menuju tab Beranda.

### D. Interaksi yang Membutuhkan Keputusan Pemilik Proyek
- **Bottom Nav `Beranda, Piket, Laporan, Profil` + FAB `Catat` (`DEC-015`):** `OPN-011` telah **`RESOLVED`** — implementasi resmi memakai 4 tab (`Beranda, Piket, Laporan, Profil`) dengan FAB `"Catat"`. Master component Figma `v4 / Bottom Nav / 4 Tabs` (`Catat`) perlu diselaraskan pada pembaruan Figma berikutnya (tanpa mengedit file Figma sekarang).
- **Alur `SCR-01 Splash` $\rightarrow$ `SCR-02 Onboarding` vs langsung ke Login** (`OPN-012`).
- **Aksi `Bayar Sekarang` & `Rincian Utang` di Hero Card `SCR-04`** (`OPN-016`): apakah diarahkan ke daftar utang/tagihan (`SCR-07` / bottom sheet rincian)?
- **Aksi `Keluar dari Kontrakan Ini` (`SCR-10` & `Dialog`)** (`OPN-009`) serta **Unduh Excel (`SCR-09`)** (`OPN-015`).

---

# 7. INTERACTION & FEEDBACK

## 7.1 Form Interaction

- Gunakan keyboard yang sesuai tipe input.
- Pertahankan nilai form ketika berpindah fokus.
- Tampilkan validasi di dekat field.
- Jangan menghapus seluruh form ketika request gagal.
- Berikan indikator ketika form sedang dikirim.
- Cegah double submission.

## 7.2 Confirmation

Gunakan dialog untuk tindakan penting:
- Menyimpan transaksi.
- Mengajukan pelunasan.
- Mengonfirmasi pelunasan.
- Menandai tugas selesai.
- Logout jika diperlukan.

Teks konfirmasi harus menjelaskan konsekuensi tindakan.

## 7.3 Feedback

Gunakan:
- SnackBar untuk feedback singkat.
- Dialog untuk konfirmasi penting.
- Inline error untuk validasi.
- Progress indicator untuk proses.
- Status chip untuk kondisi transaksi.

Jangan mengandalkan getaran atau animasi sebagai satu-satunya feedback.

---

# 8. ACCESSIBILITY GUIDELINES

Target desain: WCAG 2.1 Level AA dan prinsip aksesibilitas Android.

## 8.1 Touch Target

- Target sentuh minimal 48 × 48 dp.
- Jarak antartarget minimal 8 dp.
- Tombol utama harus mudah dijangkau.
- Jangan menggunakan ikon kecil sebagai satu-satunya kontrol penting.

## 8.2 Contrast

- Teks normal minimal 4.5:1.
- Teks besar minimal 3:1.
- Komponen visual penting harus memiliki kontras yang memadai.
- Periksa warna semantic dalam semua kondisi.

## 8.3 Screen Reader

- Gunakan Flutter Semantics.
- Setiap ikon interaktif harus memiliki label.
- Gambar penting harus memiliki deskripsi.
- Urutan fokus harus logis.
- Hindari elemen interaktif yang tidak memiliki nama aksesibel.

## 8.4 Dynamic Text

- Dukung pembesaran teks hingga 200%.
- Hindari fixed height pada konten teks yang berpotensi terpotong.
- Gunakan layout adaptif.
- Pastikan informasi penting tetap terbaca.

## 8.5 Status

Setiap status wajib memiliki:
- Ikon.
- Label teks.
- Warna yang sesuai.

---

# 9. RESPONSIVE LAYOUT

Walaupun target utama adalah Android, layout harus menyesuaikan ukuran perangkat.

Ketentuan:
- Gunakan SafeArea.
- Hindari ukuran lebar dan tinggi yang terlalu kaku.
- Gunakan scroll untuk konten panjang.
- Pastikan keyboard tidak menutupi tombol utama.
- Gunakan layout adaptif untuk layar kecil dan besar.
- Hormati system insets.
- Uji orientasi dan ukuran layar yang relevan.

Jangan membuat layout desktop atau tablet khusus kecuali ada kebutuhan yang disetujui.

---

# 10. PERFORMANCE GUIDELINES

- Hindari rebuild widget yang tidak diperlukan.
- Gunakan ListView.builder untuk daftar panjang.
- Gunakan gambar yang telah dikompresi.
- Hindari animasi berat.
- Jangan menjalankan pemrosesan gambar berat pada main isolate.
- Gunakan asynchronous processing sesuai kebutuhan.
- Tampilkan placeholder saat gambar dimuat.
- Hindari mengambil data yang tidak dibutuhkan layar.
- Gunakan pagination jika jumlah data memang membutuhkan.

Target performa mengikuti PRD dan SRS yang telah disetujui.

---

# 11. FLUTTER MATERIAL 3 IMPLEMENTATION GUIDELINES

> **Aturan Stack (`DEC-013`):** Implementasi aplikasi menggunakan **Flutter + Dart** dengan **Material Design 3**. Segala referensi Kotlin/Jetpack Compose dari catatan spesifikasi Figma v4 (`MaterialTheme`, `OutlinedCard`, `enableEdgeToEdge()`, `Modifier.defaultMinSize`, `auth_graph`/`main_graph`) wajib diterjemahkan ke padanan Flutter di bawah ini — **dilarang mengganti stack ke Kotlin/Compose**.

## 11.1 Material 3 & Theme Translation (Figma v4 → Flutter)

Gunakan `MaterialApp.router` dengan `ThemeData(useMaterial3: true)` yang dikelola terpusat di `lib/core/theme/`:

| Elemen / Referensi Figma v4 | Padanan Implementasi Flutter Material 3 |
|---|---|
| `Primary Teal #0D9488`, `Slate 900 #0F172A`, `Bg #F8FAFC`, `Surface #FFFFFF`, `Border #E2E8F0` | `ColorScheme.light(primary: Color(0xFF0D9488), onPrimary: Colors.white, surface: Colors.white, onSurface: Color(0xFF0F172A), onSurfaceVariant: Color(0xFF64748B), outline: Color(0xFFE2E8F0), error: Color(0xFFEF4444))` + `scaffoldBackgroundColor: Color(0xFFF8FAFC)` |
| `Inter` Regular/Medium/SemiBold/Bold | `GoogleFonts.interTextTheme(...)` + `FontFeature.tabularFigures()` untuk nominal uang (`DEC-001`) |
| Flat Card (`elevation: 0`, stroke `1px #E2E8F0`, radius `20dp`) | `CardThemeData(color: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: Color(0xFFE2E8F0))))` |
| `v4 / Button / Primary` (`372 × 54 dp`, radius `16dp`) | `FilledButtonThemeData` dengan `minimumSize: Size.fromHeight(54)`, `shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))` |
| `v4 / Button / Secondary` (`#FFFFFF`, stroke `1.5px #E2E8F0`, radius `16dp`) | `OutlinedButtonThemeData` dengan `minimumSize: Size.fromHeight(54)`, `side: BorderSide(color: Color(0xFFE2E8F0), width: 1.5)` |
| `enableEdgeToEdge()` + status/gesture bar insets | `SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge)` + `SafeArea` & `MediaQuery.viewPadding` pada `Scaffold` |
| `Modifier.defaultMinSize(minWidth = 48.dp, minHeight = 48.dp)` | `ConstrainedBox(constraints: BoxConstraints(minWidth: 48, minHeight: 48))` / `IconButton` / `MaterialTapTargetSize.padded` |
| `auth_graph` / `main_graph` | `GoRouter` (`go_router`) dengan `StatefulShellRoute` untuk **4 destinasi utama (`Beranda`, `Piket`, `Laporan`, `Profil`)** (`NavigationBar` `#FFFFFF`, active `#0D9488`, inactive `#64748B`, top border `#E2E8F0`) + **FAB `"Catat"`** menuju `/transaksi/baru` (`DEC-015`) |
| Modal Dialog Konfirmasi Keluar (`SCR-10`) | `showDialog` dengan `AlertDialog` Material 3 dan `BarrierColor` hitam `60%` opacity |

## 11.2 Theme Management

Pisahkan konfigurasi di `lib/core/theme/`:
- `AppColors` (`abstract final class` untuk core, neutral, semantic, dan dark-surface tokens).
- `AppTypography` (`TextTheme` Inter + helper `tabularFigures`).
- `AppSpacing` & `AppRadius` (konstanta jarak `2–24 dp` dan radius `14–24 dp`).
- `AppTheme` (merakit `ThemeData(useMaterial3: true)`, `InputDecorationTheme`, `FilledButtonThemeData`, `OutlinedButtonThemeData`, `CardThemeData`, `DialogThemeData`, `NavigationBarThemeData`).

## 11.3 Component Reusability

Komponen yang digunakan berulang harus dibuat reusable:

Contoh:
- `PrimaryButton` (wrapper `FilledButton` `54dp`).
- `SecondaryButton` (wrapper `OutlinedButton` `54dp`).
- `AppTextField`.
- `CurrencyTextField`.
- `TransactionStatusChip` (kombinasi Material `Icon` + teks, tanpa emoji).
- `BalanceSummaryCard`.
- `EmptyStateWidget`.
- `ErrorStateWidget`.
- `LoadingWidget`.

Jangan membuat komponen reusable hanya untuk satu elemen sederhana yang tidak memiliki kebutuhan penggunaan ulang.

## 11.4 Architecture

Ikuti pemisahan layer:
- Presentation: halaman, widget, state management (**Riverpod `AsyncNotifier`**).
- Domain: entity, use case, repository contract.
- Data: model, DTO, data source, repository implementation.

Desain visual tidak boleh menyebabkan business logic ditempatkan langsung di dalam widget.

---

# 12. DESIGN QUALITY CHECKLIST

Sebelum menyatakan satu layar selesai, periksa:

### Visual
- [ ] Menggunakan Material Design 3 Flutter (*Clean Flat Crisp Slate*).
- [ ] Menggunakan color tokens (`DEC-012`), tanpa hex hardcode.
- [ ] Tipografi Inter konsisten dengan `tabularFigures()` untuk nominal.
- [ ] Spacing konsisten (margin `20dp`, jarak antarsection `16dp`).
- [ ] Flat design (tanpa glassmorphism, decorative gradient, glow border, atau shadow berlapis).
- [ ] Tidak menggunakan emoji pada UI produksi (seluruh ikon memakai Material Icons).

### Usability
- [ ] Aksi utama mudah ditemukan.
- [ ] Navigasi sesuai keputusan resmi `DEC-015` (4 destinasi `Beranda, Piket, Laporan, Profil` + FAB `"Catat"` bukan tab ke-5; Riwayat `P0-9` diakses via `Laporan` dan/atau `Beranda`).
- [ ] Penggunaan satu tangan diprioritaskan.
- [ ] Form memiliki label jelas di atas field.
- [ ] Tidak ada interaksi atau fitur out-of-scope (`DEC-014`).

### Accessibility
- [ ] Target sentuh minimal 48 × 48 dp (termasuk tombol mini).
- [ ] Kontras diperiksa ($\ge 4.5:1$ teks normal, $\ge 3:1$ teks besar).
- [ ] Status memiliki ikon Material dan teks.
- [ ] Screen reader dapat membaca komponen (`Semantics`).
- [ ] Teks dapat diperbesar hingga **200%** tanpa terpotong/overflow (`DEC-009`).
- [ ] Urutan fokus logis.

### States
- [ ] Loading state.
- [ ] Success state.
- [ ] Empty state.
- [ ] Error state.
- [ ] Offline state (`Menunggu sinkron`) jika relevan.

### Performance
- [ ] Tidak ada rebuild berlebihan.
- [ ] Gambar dioptimalkan ($\le 500$ KB di `Isolate.run`).
- [ ] Tidak ada animasi yang tidak diperlukan.
- [ ] Tidak ada proses berat yang memblokir UI.

---

# 13. STATUS KEPUTUSAN DESAIN

Seluruh AI coding agent wajib mematuhi status keputusan di `DECISIONS.md`.

| ID | Keputusan | Status | Keterangan & Rujukan |
|---|---|:---:|---|
| DESIGN-DEC-01 | Android saja atau Android dan iOS | `APPROVED` | Android 10+ (API 29+) saja (`DEC-013`, `PRD.md`, `AGENTS.md`). |
| DESIGN-DEC-02 | Onboarding tiga slide atau splash saja | `APPROVED` *(Konflik `OPN-012`)* | Splash saja (`DEC-003`) tetap aktif sampai `SCR-02 Onboarding` di Figma v4 disetujui (`OPN-012`). |
| DESIGN-DEC-03 | Alamat rumah pada pembuatan rumah | `APPROVED` | Hanya Nama Rumah (3–40 karakter), tanpa alamat (`DEC-004`). |
| DESIGN-DEC-04 | Susunan bottom navigation (Task 0.1) | `SUPERSEDED` *(oleh `DESIGN-DEC-10`)* | Susunan lama `DEC-005` (`Beranda, Riwayat, Piket, Pengaturan + FAB Catat`) digantikan oleh `DESIGN-DEC-10` / `DEC-015`. |
| DESIGN-DEC-10 | Susunan bottom navigation resmi & FAB Catat | `APPROVED` | Resolusi `OPN-011` (`DEC-015`): 4 destinasi **`Beranda, Piket, Laporan, Profil`** (`#0D9488` aktif / `#64748B` non-aktif) + **FAB `"Catat"`** (bukan tab ke-5); Riwayat `P0-9` diakses melalui **Laporan** dan/atau **Beranda**. |
| DESIGN-DEC-05 | Fitur rekening/e-wallet pada profil | `APPROVED` *(Konflik `OPN-014`)* | Tidak menyimpan rekening/e-wallet dalam MVP (`DEC-006`). Kartu rekening di `SCR-10` berstatus `PROTOTYPE_ONLY` / out of scope. |
| DESIGN-DEC-06 | Bukti transfer & pelunasan 2 tahap | `APPROVED` | Bukti transfer tidak wajib dalam MVP (`DEC-007`), saldo berubah hanya setelah konfirmasi penerima (`P0-5`). |
| DESIGN-DEC-07 | Pengisian nama toko dari lokasi (LBS) | `APPROVED` | Lokasi membantu saran nama toko; nama toko tetap dapat diisi manual (`DEC-008`). |
| DESIGN-DEC-08 | Editor crop/rotate pada struk | `APPROVED` | Tidak menyediakan editor crop/rotate pada MVP (`DEC-011`). |
| DESIGN-DEC-09 | Visual Source of Truth & Font | `APPROVED` | Figma v4 *Clean Flat Crisp Slate* (`DEC-012`, menggantikan palet lama `DEC-002`), Font Inter (`DEC-001`), Skala teks 200% (`DEC-009`), Tetap Flutter Material 3 (`DEC-013`). |
| DESIGN-OPEN-01 | Manajemen dan penghapusan anggota rumah | `OPEN` | Belum termasuk ruang lingkup MVP (`K-05` / `OPN-009`). `SCR-10 Dialog Keluar` berstatus `PENDING_OWNER_APPROVAL`. |
| DESIGN-OPEN-02 | Hak kirim Nudge manual pada detail transaksi | `OPEN` | Fitur P2 (`OPN-007` / `DEF-001`). Maks 1x/24 jam; Koordinator (PRD) vs Pembayar Utama (SRS). |
| DESIGN-OPEN-03 | Spesifikasi sensor shake dan cahaya | `OPEN` | Status `PENDING_SPECIFICATION` (`OPN-006`). Belum disetujui untuk implementasi. |
| DESIGN-OPEN-04 | Ukuran minimal teks keterangan | `OPEN` | `OPN-010`. `14sp` (PRD) vs `12sp` (`DESIGN.md`) vs badge `10–11px` (Figma v4 — perlu verifikasi A11y). |
| DESIGN-OPEN-05 | Konflik Navigasi Bottom Bar Figma v4 (`OPN-011`) | `RESOLVED` *(oleh `DESIGN-DEC-10`)* | Ditutup via `DEC-015` (4 destinasi `Beranda, Piket, Laporan, Profil` + FAB `"Catat"`); master Figma `v4 / Bottom Nav / 4 Tabs` perlu penyesuaian label di fase desain berikutnya. |
| DESIGN-OPEN-06 | `SCR-02 Onboarding` Figma v4 | `OPEN` | `OPN-012`: tetap ikuti `DEC-003` (*Splash saja*) sampai disetujui. |
| DESIGN-OPEN-07 | OCR Struk & Format Ekspor Excel | `OPEN` | `OPN-013` (OCR tetap out of scope), `OPN-015` (format Excel di `SCR-09` menunggu persetujuan; ekspor tetap P2 `DEF-001`). |
| DESIGN-OPEN-08 | Kelengkapan layar/aksi MVP yang hilang di Figma v4 | `OPEN` | `OPN-016`: `SCR-03b Buat/Gabung Rumah`, aksi 2-langkah di `SCR-07`, filter transaksi di `SCR-09`, tombol tanpa target. |

AI wajib mematuhi keputusan `APPROVED` dan tidak boleh mengimplementasikan hal yang masih `OPEN` atau `OUT OF SCOPE`.

---

# 14. FINAL DESIGN PRINCIPLES

1. Material Design 3 Flutter adalah fondasi implementasi komponen UI (`DEC-013`).
2. Gaya **Clean Flat Crisp Slate** (`#F8FAFC` / `#FFFFFF` border `#E2E8F0` / `#0D9488`) dan Light mode merupakan tema utama (`DEC-012`).
3. Informasi keuangan harus jelas, menggunakan format Rupiah utuh dengan `tabularFigures()`, dan transparan.
4. Seluruh layar aplikasi mengikuti hierarki keputusan `DECISIONS.md` → `PRD.md` → `DESIGN.md`.
5. Navigasi mengutamakan penggunaan satu tangan (*thumb zone*).
6. Aksesibilitas (target sentuh 48dp, kontras 4.5:1, skala font 200%, tanpa emoji) bukan fitur tambahan, melainkan standar wajib.
7. Performa dan anti-ANR (`Isolate.run`, gambar terkompresi $\le 500$ KB) harus diprioritaskan.
8. Tidak boleh ada desain generik AI, glassmorphism, glow border, atau shadow berlapis.
9. Jangan mengimplementasikan fitur `OPEN` atau `OUT OF SCOPE` dari Figma v4 sebelum disetujui pemilik proyek (`DEC-014`).
10. Setiap perubahan desain di Figma atau kode wajib disertai pembaruan dokumentasi.

**Dokumen ini menjadi acuan desain UI/UX UrunanAja. Setiap perubahan terhadap design system harus konsisten, memiliki alasan yang jelas, dan mendapat persetujuan pemilik proyek apabila mengubah keputusan yang telah ditetapkan.**
