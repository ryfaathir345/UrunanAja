# AGENTS.md: UrunanAja

Aplikasi Android (Flutter) untuk mahasiswa perantau 18-25 tahun dalam mencatat patungan, membagi tagihan, dan mengatur jadwal piket rumah atau kos bersama.

## Ringkasan Proyek

- Tujuan: transparansi pengeluaran bersama, pelacakan utang-piutang, dan jadwal piket yang tidak tumpang tindih.
- Pengguna utama: koordinator/bendahara (mengelola rumah dan mengonfirmasi pelunasan) dan anggota (membayar, menandai pelunasan, menyelesaikan piket).
- Fitur inti P0: login Google atau email, buat dan gabung rumah dengan kode undangan 6 karakter, split bill, foto struk (maks 500 KB), pelunasan dua langkah, saldo utang-piutang, notifikasi, piket rotasi mingguan, riwayat dengan filter.
- Di luar lingkup: payment gateway, iOS, web, anggaran per kategori, transaksi berulang, OCR struk, dan rekening/e-wallet di profil MVP (`DEC-006`, `OPN-013`, `OPN-014`).
- Target: Android 10+ (API 29+). Hierarki sumber acuan: `DECISIONS.md` → `PRD.md` → `DESIGN.md` → `AGENTS.md` → `docs/SRS_UrunanAja.pdf` & `docs/PROPOSAL PROYEK.pdf`. Jika ada perbedaan, dokumen yang lebih tinggi dalam hierarki yang berlaku.
- Sumber kebenaran visual dan interaksi UI: **`DESIGN.md`** yang disinkronkan dengan **Figma v4** (`UrunanAja — Tahap 2`, file key `bZAYN7KKggkvVjd4H4eLim`, page `UrunanAja v4 - Redesign` ID `1:3`, flow start `SCR-01 Splash` `1:56`). Referensi Kotlin / Jetpack Compose dalam spesifikasi Figma v4 hanya acuan struktur desain yang wajib diterjemahkan ke padanan **Flutter Material Design 3**, bukan alasan mengganti stack (`DEC-013`).

## Tech Stack

- Flutter (Dart 3), Material Design 3
- State management: Riverpod
- Navigasi: go_router
- Firebase: Authentication, Cloud Firestore, Firebase Storage, Cloud Messaging (FCM), Cloud Functions
- Font: Inter (Google Fonts)
- Arsitektur: Clean Architecture, feature-first, Repository Pattern, pemisahan presentation (MVVM) dan domain

## Perintah

```bash
flutter pub get          # install dependency
flutter run              # jalankan di emulator/perangkat Android
dart format .            # format kode, wajib sebelum selesai
flutter analyze          # lint dan typecheck, wajib tanpa error
flutter test             # unit dan widget test
flutter build apk --debug  # cek build Android # sesuaikan
```

## Struktur Proyek

Struktur berikut adalah usulan dasar. Sesuaikan dengan kode yang sudah ada sebelum membuat folder baru.

```
lib/
  core/            # theme (token), error, network, utilitas bersama
  features/
    auth/
    rumah/
    transaksi/
    piket/
    riwayat/
    pengaturan/
      data/          # datasource, DTO, implementasi repository
      domain/        # entity, usecase, kontrak repository
      presentation/  # screen, widget, provider/viewmodel
```

- Kode UI hanya di `presentation`. Akses Firebase hanya di `data`.
- Logika bisnis (perhitungan split, saldo, validasi nominal) hanya di `domain`, tanpa import Flutter atau Firebase.
- Widget yang dipakai lintas fitur masuk ke `core/widgets` atau `core/ui`, bukan disalin.
- Kode perhitungan berat (kompresi foto) dijalankan di Isolate.

## Konvensi Kode

- Nama file `snake_case`, kelas `UpperCamelCase`, variabel dan fungsi `lowerCamelCase`.
- Provider Riverpod didefinisikan per fitur. Gunakan `AsyncNotifier` untuk data asinkron, dan jangan memanggil Firestore langsung dari widget.
- Model data dari Firestore dan Cloud Functions memakai DTO terpisah dari entity domain, dengan parsing JSON yang eksplisit.
- Nominal disimpan sebagai integer (rupiah utuh). Dilarang memakai `double` untuk uang.
- Error ditangkap di repository dan dikonversi ke tipe `Failure` domain. Widget hanya menampilkan pesan dari `Failure`.
- Timeout, retry exponential backoff, dan penanganan HTTP 401, 404, 500 mengikuti pola yang sudah ada di `core/network`.
- Perbaikan timer dan stream wajib dibatalkan di `dispose` atau melalui lifecycle provider.
- Batas kasar: satu widget maksimal sekitar 200 baris, pecah bila lebih.
- Import pakai path package (`package:urunanaja/...`), bukan relative lintas fitur.

## Aturan UI/UX

Gaya: **Clean Flat Crisp Slate** (`DEC-012` / `DESIGN.md`) — clean, modern, minimal, light mode dominan, bright surfaces dengan kontras jelas, Material Design 3, flat design tanpa glassmorphism, tanpa decorative gradients, tanpa glow borders, dan tanpa layered shadows berlebihan.

- Warna, spacing, dan radius hanya lewat token di `ThemeData` atau kelas token (`DESIGN.md`). Dilarang hex atau angka hardcode di widget.
- Token warna utama (`DEC-012` / Figma v4 / `DESIGN.md`): Primary Teal `#0D9488`, Primary Dark `#0F766E`, Slate 900 `#0F172A` (on-surface/dark hero), Slate 500 `#64748B` (on-surface-variant), App Background `#F8FAFC`, Card Surface `#FFFFFF`, Border/Outline `#E2E8F0` (`1px` flat), Success `#10B981` (bg `#ECFDF5`, border `#A7F3D0`, text `#047857`), Warning `#F59E0B` (bg `#FFFBEB`, border `#FDE68A`, text `#B45309`), Error `#EF4444` (bg `#FEF2F2`, border `#FECACA`, text `#B91C1C`), Info `#245B9A`.
- Radius & Layout (acuan frame 412 × 917 dp, margin horizontal 20 dp, content width 372 dp, header 48 dp, bottom nav 72 dp): Primary/Secondary button radius `16dp` (tinggi 54dp), Input `14dp`, Chip `14dp`, Row transaksi `16dp`, Card besar / Hero / Dialog `20–24dp`. Gunakan elevasi `0` dengan border `1px #E2E8F0` sebagai pemisah default.
- Tipografi (`DEC-001` & `DESIGN.md`): Font **Inter** (`google_fonts`) dengan `FontFeature.tabularFigures()` untuk nominal Rupiah. Skala Figma v4: nominal display 32–36px, headline 24–32px, section heading 18–20px, top bar 17px, card title/CTA 15–16px, body/input 13–14px, label/status/metadata 11–12px, compact badge 10px. Catatan `OPN-010` & `DEC-009`: jangan menganggap ukuran kecil (10–12px) otomatis aman; wajib diuji dengan font scaling hingga **200%** tanpa clipping.
- Format nominal `Rp 125.000` (hindari singkatan ambigu seperti `-Rp45rb` pada kode produksi). Tanggal dan waktu format Indonesia.
- Target sentuh minimal **48dp × 48dp** untuk semua tombol, chip interaktif, ikon aksi, dan item daftar (perluas area sentuh di Flutter apabila visual tombol mock Figma v4 lebih kecil dari 48dp, mis. tombol `Salin` 32dp atau CTA hero 42dp).
- Navigasi bawah wajib mengikuti keputusan resmi terbaru di `DECISIONS.md` (**`DEC-015`**, resolusi `OPN-011`) dan `DESIGN.md`: **4 destinasi Bottom Navigation (`Beranda`, `Piket`, `Laporan`, `Profil`)** pada Material 3 `NavigationBar` (`#FFFFFF`, border `#E2E8F0`, active icon `#0D9488`, inactive icon `#64748B`, ikon konsisten disertai label teks, touch target $\ge 48 \times 48$ dp, mendukung font scaling hingga 200%) dengan **FloatingActionButton (FAB) "Catat"** untuk Catat Pengeluaran (bukan tab kelima). Dilarang mempertahankan susunan bottom navigation lama (`DEC-005`). Riwayat transaksi (`P0-9`) diakses melalui halaman **Laporan** dan/atau bagian transaksi pada **Beranda**.
- Status wajib ikon (Material Symbols/Icons, bukan emoji) dan teks, tidak hanya warna: Lunas (centang), Menunggu konfirmasi (jam), Belum bayar (peringatan), Menunggu sinkron (awan dengan garis).
- Label input selalu terlihat di atas field. Error muncul di bawah field dengan ikon dan teks.
- Tombol bahaya (keluar rumah, hapus data) wajib dialog konfirmasi.
- Animasi 150 sampai 250 ms, hanya untuk umpan balik (contoh: Tandai Selesai). Hormati pengaturan aksesibilitas "Hapus animasi" dengan menampilkan perubahan secara instan.
- Kontras teks dan latar minimal 4.5:1 (WCAG 2.1 AA). Setiap elemen interaktif punya state normal, pressed, disabled, loading, empty, dan error.
- Sediakan `Semantics` atau `semanticLabel` untuk ikon dan gambar. Foto struk wajib punya label deskriptif.

### Aturan anti-slop UI

#### Warna
- Jangan pakai gradien ungu-biru, gradien teks (ShaderMask), atau glow neon sebagai gaya default. Ganti dengan: isi solid dari warna primary; gradien hanya bila memang bagian identitas brand.
- Jangan menambah warna aksen kedua atau warna berbeda di tiap layar. Ganti dengan: satu warna primary beserta skala turunannya (50 sampai 900); warna lain hanya untuk status nyata (sukses, peringatan, error).
- Jangan pakai abu murni atau `#000000`/`#FFFFFF` untuk latar luas. Ganti dengan: netral yang sedikit di-tint ke hue primary, dipakai lewat token semantik (background, surface, onSurface, onSurfaceVariant).
- Jangan membuat dark mode hitam pekat dengan aksen neon, atau layar yang tetap terang di mode gelap. Ganti dengan: token yang sama: latar gelap ber-tint brand, permukaan bertingkat sedikit lebih terang, kontras teks minimal 4.5:1.

#### Tipografi
- Jangan membiarkan font bawaan tanpa keputusan atau memakai serif dekoratif sebagai default. Ganti dengan: Inter untuk judul dan body, dipakai konsisten lewat `TextTheme`.
- Jangan pakai ukuran judul dan body yang nyaris sama atau terlalu banyak ukuran. Ganti dengan: lompatan ukuran tegas, body 16sp, line-height sekitar 1.5 sampai 1.6, dan maksimal sekitar 70 karakter per baris.
- Jangan pakai font monospace untuk label, harga, atau statistik demi kesan teknis. Ganti dengan: font sans Inter dengan `tabularFigures` untuk angka.
- Jangan memberi satu kata di headline warna berbeda, italic, atau gradien. Ganti dengan: headline satu warna; penekanan lewat ukuran dan pemenggalan baris.
- Jangan menaruh label kecil kapital atau bernomor di atas setiap judul (mis. "01 · FITUR", "BUILT FOR TEAMS"). Ganti dengan: label sans dengan kapitalisasi normal, maksimal satu per beberapa layar, atau hapus.

#### Layout
- Jangan menyusun fitur sebagai 3 kartu identik (ikon dalam kotak, judul, 2 baris teks) berukuran sama. Ganti dengan: daftar tanpa kartu, atau kartu berisi data nyata (nominal, status, foto struk).
- Jangan membuat header hero rata tengah dengan dekorasi latar, badge kecil, dan dua tombol setara. Ganti dengan: judul singkat rata kiri, satu CTA utama yang terlihat tanpa scroll, dan data nyata aplikasi.
- Jangan membuat semua judul section rata tengah. Ganti dengan: rata kiri sebagai default; rata tengah hanya untuk CTA penutup atau empty state.
- Jangan mengulang pola "judul + grid kartu" atau langkah bernomor berturut-turut di setiap layar. Ganti dengan: selingi dengan daftar dan section lebar penuh; langkah bernomor hanya untuk proses yang memang berurutan (misal alur pelunasan dua langkah).
- Jangan membungkus semua konten dengan kartu atau menaruh kartu di dalam kartu. Ganti dengan: kartu hanya untuk item yang bisa diklik atau ditindaklanjuti; konten lain dikelompokkan dengan jarak.

#### Komponen & Ikon
- Jangan pakai emoji sebagai ikon fitur atau penanda status. Ganti dengan: satu set ikon konsisten (Material Symbols) dengan makna yang sesuai.
- Jangan menaburkan badge, titik status, atau label NEW/BETA sebagai dekorasi. Ganti dengan: badge hanya untuk status nyata (Lunas, Belum bayar, Menunggu sinkron) dan rilis yang memang baru.
- Jangan pakai efek kaca, glow, atau shadow tebal di semua elemen. Ganti dengan: permukaan solid, border 1px tipis, dan elevasi halus hanya untuk elemen yang melayang (dialog, bottom sheet, menu).
- Jangan menaruh dua tombol berbobot sama berdampingan. Ganti dengan: satu `FilledButton` sebagai aksi utama; aksi kedua sebagai `OutlinedButton` atau `TextButton`.
- Jangan membuat ilustrasi dashboard atau grafik palsu dari widget kosong. Ganti dengan: data nyata dari repository, widget yang benar-benar berfungsi, atau placeholder netral yang jelas terlihat sebagai placeholder.

#### Copy & Konten
- Jangan pakai kata pengisi seperti "Revolusioner", "Seamless", "Unlock", "Elevate", "Tingkatkan produktivitasmu". Ganti dengan: kata kerja konkret dan hasil spesifik (mis. "Catat tagihan dalam 1 menit").
- Jangan pakai em-dash atau en-dash di teks UI (judul, tombol, label, body). Ganti dengan: tanda hubung biasa, koma, titik dua, kurung, atau pecah jadi dua kalimat.
- Jangan pakai Lorem Ipsum, nama generik (John Doe), avatar inisial, atau angka palsu yang terlalu presisi. Ganti dengan: data dummy realistis dan beragam (mis. Bima, Dinda, kos Mawar Blok C); angka hanya dari data asli.
- Jangan membuat testimoni, logo "Dipercaya oleh", atau statistik pengguna fiktif. Ganti dengan: bukti nyata atau hilangkan section itu sampai datanya ada.

#### Animasi
- Jangan menambah animasi fade atau slide di setiap layar atau item daftar. Ganti dengan: konten tampil langsung; maksimal satu momen animasi per layar yang menjelaskan hierarki atau memberi umpan balik.
- Jangan memaksakan animasi ke semua pengguna. Ganti dengan: setiap animasi memeriksa `MediaQuery.disableAnimations` dan tampil instan bila aktif.
- Jangan pakai `AnimatedAlign` atau animasi properti layout berulang, efek bounce/elastic, atau animasi ukuran di daftar panjang. Ganti dengan: animasikan `opacity` dan `Transform` (misal `AnimatedOpacity`, `AnimatedScale` kecil), 150 sampai 250 ms, satu kurva (`Curves.easeOut`) yang konsisten.
- Jangan memberi efek hover, naik, atau membesar pada elemen yang tidak bisa ditekan. Ganti dengan: umpan balik pressed (`InkWell`) hanya pada elemen interaktif.

#### State & Interaksi
- Jangan hanya mendesain kondisi ideal saat data lengkap. Ganti dengan: setiap komponen interaktif punya state normal, pressed, focus, disabled, loading, empty, dan error.
- Jangan menampilkan "Tidak ada data" atau ilustrasi kosong saja. Ganti dengan: judul, satu kalimat konteks, dan satu tombol untuk langkah berikutnya.
- Jangan pakai spinner layar penuh atau shimmer untuk konten statis. Ganti dengan: render konten statis langsung; skeleton hanya untuk data yang dimuat, ukurannya sama dengan konten akhir agar tidak ada layout shift.

## Aturan Kerja Agent

- **Workflow Wajib:** Ikuti alur **Analyze → Plan → Approval → Implement → Validate → Document → Stop**. Jangan melompat ke implementasi sebelum rencana disetujui.
- Wajib membaca `DECISIONS.md` (keputusan pemilik proyek), `PRD.md` (kebutuhan produk), dan `DESIGN.md` (referensi visual utama & Figma v4) sebelum memulai pekerjaan, serta mengikuti hierarki dokumentasi (`DECISIONS.md` → `PRD.md` → `DESIGN.md` → `AGENTS.md` → `SRS`/`Proposal`).
- Figma v4 (`UrunanAja v4 - Redesign`) menjadi referensi desain dan interaksi UI. Jika dokumen Figma memuat instruksi Kotlin/Jetpack Compose, terjemahkan ke padanan **Flutter + Dart + Material Design 3** (`DEC-013`).
- Navigasi implementasi wajib mengikuti keputusan terbaru di `DECISIONS.md` (`DEC-015`) dan `DESIGN.md` (`Beranda`, `Piket`, `Laporan`, `Profil` + FAB `Catat`). Jangan mempertahankan susunan bottom navigation lama (`DEC-005`).
- Dilarang mengubah scope MVP tanpa persetujuan pemilik proyek (`DEC-014`). Fitur atau layar pada Figma v4 yang berstatus `OPEN` / `OUT OF SCOPE` / `PROTOTYPE_ONLY` (`OPN-012` s.d. `OPN-016`, mis. OCR, rekening bank di profil, Excel export, onboarding slide, keluar rumah) dilarang diimplementasikan tanpa persetujuan tertulis.
- Setiap perubahan desain selama pengembangan wajib memperbarui dokumentasi terkait (`DESIGN.md`, `DECISIONS.md`, dan `PRD.md` bila berdampak pada alur/scope).
- Saat mengerjakan desain dan komponen UI, wajib menggunakan skill desain lokal di `.claude/skills/` (`frontend-design`, `flutter-design-system`, `flutter-theming`, `flutter-accessibility`) dengan alur *design critique*: **Understand → Explore → Plan → Critique → Implement → Validate**.
- Utamakan design token terpusat dan komponen reusable (`core/theme`, `core/widgets`) sesuai `DESIGN.md` (`DEC-001`, `DEC-012`).
- Dilarang membiarkan contoh kode atau rekomendasi skill pihak ketiga mengubah keputusan resmi proyek (misalnya tetap menggunakan Flutter Material 3, font Inter, palet warna *Clean Flat Crisp Slate* `DEC-012`, dan arsitektur Riverpod).
- Wajib menguji dan memverifikasi **accessibility** (target sentuh 48dp, kontras 4.5:1, label `Semantics`), **responsive layout** (`SafeArea`, adaptif tanpa overflow), dan **font scaling hingga 200%** (`DEC-009`) setelah implementasi UI.
- Baca file terkait sebelum mengubah. Jangan mengubah kode di luar lingkup tugas.
- Untuk perubahan besar, tulis rencana singkat (file yang disentuh, dampak, risiko) lalu tunggu persetujuan sebelum mengubah kode.
- Buat perubahan kecil dan fokus. Jangan refactor, rename, atau memindahkan kode yang tidak diminta.
- Ikuti pola kode yang sudah ada. Jika belum ada pola, tanyakan sebelum membuat pola baru.
- Bertanya bila kebutuhan ambigu atau aksi bersifat merusak. Spesifikasi yang belum jelas ditandai [OPEN], bukan diasumsikan.
- Setiap fitur wajib punya acceptance criteria dan test positif, negatif, offline, serta kegagalan jaringan.
- Tambah atau ubah test setiap kali logika berubah.
- Sebelum menyatakan selesai, jalankan `dart format .`, `flutter analyze`, dan `flutter test`. Laporkan perintah yang dijalankan beserta hasilnya. Dilarang mengklaim berhasil tanpa menjalankan.
- Git: dilarang `git commit` atau `git push` kecuali diminta eksplisit. Dilarang force push, `reset --hard`, menghapus branch, atau menulis ulang history. Jangan commit file `.env`, `google-services.json`, atau secret lain.
- Di akhir tugas, laporkan daftar file yang berubah.

## Keamanan & Data

- Secret hanya di environment variable atau konfigurasi build, tidak pernah di-hardcode, di-log, atau dikirim ke client.
- Jangan percaya data dari client untuk harga, role, user id, atau status pelunasan. Validasi dan otorisasi dilakukan di Firebase Security Rules dan Cloud Functions.
- Firebase Security Rules wajib mengisolasi data per rumah. Setiap perubahan rules disertai test.
- Saldo utang-piutang hanya berubah setelah penerima mengonfirmasi pelunasan. Perubahan saldo dilakukan dalam transaksi Firestore.
- Perubahan skema data dilakukan secara kompatibel mundur: tambah field nullable dulu, baru migrasi data. Dilarang menghapus data massal tanpa konfirmasi eksplisit.
- Data pribadi (nama, nomor telepon, foto struk) hanya diakses sesuai peran. Nomor +62 divalidasi sebelum dipakai untuk WhatsApp, SMS, atau telepon.
- Kompresi foto ke maksimal 500 KB dan resolusi maksimal 1280 px dilakukan sebelum unggah ke Firebase Storage.

## Larangan

- DILARANG mengimplementasikan payment gateway, iOS, web, anggaran per kategori, transaksi berulang, atau OCR struk.
- DILARANG menambah fitur di luar daftar P0, P1, dan P2 tanpa persetujuan tertulis.
- DILARANG menyimpan nominal uang sebagai `double` atau teks.
- DILARANG mengubah saldo utang-piutang sebelum konfirmasi penerima.
- DILARANG membaca atau menulis data rumah lain. Akses diatur oleh rules dan peran.
- DILARANG mengirim pengingat di luar jadwal (hari ke-3, ke-7) atau nudge lebih dari sekali per 24 jam.
- DILARANG memakai Supabase, React, Next.js, atau stack lain selain Flutter dan Firebase.
- DILARANG mengubah atau menghapus data production tanpa konfirmasi eksplisit.

## Definition of Done

- [ ] Acceptance criteria tugas terpenuhi dan dicek satu per satu.
- [ ] Test positif, negatif, offline, dan kegagalan jaringan tersedia dan lulus.
- [ ] `dart format .`, `flutter analyze` (tanpa error), dan `flutter test` dijalankan, hasilnya dilaporkan.
- [ ] Tidak ada hex, ukuran, atau teks UI hardcode di luar token dan file copy.
- [ ] Target sentuh 48dp, kontras 4.5:1, skala font 200% (`DEC-009`), dan label semantik sudah dicek (accessibility review).
- [ ] Keputusan yang belum jelas ditandai [OPEN] dan dilaporkan.
- [ ] Ringkasan perubahan dan daftar file yang berubah sudah dilaporkan.
