# UrunanAja

Aplikasi Android (Flutter) untuk penghuni rumah kontrakan atau kos bersama dalam mencatat pengeluaran patungan, menghitung pembagian tagihan secara transparan, melacak pelunasan utang-piutang dua langkah, dan mengelola jadwal piket mingguan.

---

## Ringkasan Proyek

| Atribut | Nilai |
|---|---|
| Nama Aplikasi | UrunanAja |
| Application ID | `com.urunanaja.app` |
| Platform Target | Android 10+ (`minSdkVersion 29`) |
| Bahasa Antarmuka | Bahasa Indonesia |
| Region Cloud Functions | `asia-southeast2` |

### Ruang Lingkup di Luar MVP (`DEC-014`)
Sesuai keputusan tata kelola proyek, aplikasi ini **tidak** mengimplementasikan payment gateway otomatis, platform iOS/web, anggaran per kategori, transaksi berulang, OCR struk otomatis (`OPN-013`), kartu rekening/e-wallet di profil (`DEC-006` / `OPN-014`), format ekspor `.xlsx` (`DEC-026`), maupun fitur keluar rumah (`OPN-009`).

---

## Fitur Terimplementasi

### Fitur Inti (P0)
- **Autentikasi & Verifikasi Email (`P0-1`, `DEC-022`)**: Masuk/daftar dengan Email & Password serta Google Sign-In (`google_sign_in`), dengan penjagaan router wajib verifikasi email (`/verifikasi-email`) sebelum membuat atau bergabung ke rumah.
- **Manajemen Rumah & Kode Undangan (`P0-2`)**: Pembuatan rumah dan penggabungan via kode undangan 6 karakter menggunakan `WriteBatch` atomik Firestore.
- **Pencatatan Pengeluaran & Split Bill (`P0-3`, `DEC-019`, `DEC-020`)**: Mode pembagian rata (*equal split* dengan pembebanan selisih pembulatan integer ke pembayar) dan kustom (*custom split*), seluruh nominal disimpan sebagai bilangan bulat Rupiah (`int`).
- **Foto Struk & Kompresi Anti-ANR (`P0-4`, `P1-3`)**: Pengambilan gambar dari kamera atau galeri, kompresi asinkron menggunakan `Isolate.run` ke ukuran maksimal `500 KB` dan resolusi maksimal `1280 px`, serta pratinjau/zoom pada detail transaksi.
- **Pelunasan Dua Langkah & Saldo (`P0-5`, `P0-6`, `DEC-007`)**: Anggota menandai sudah membayar (`Saya Sudah Bayar`), lalu saldo utang-piutang hanya berubah setelah penerima menekan `Konfirmasi Diterima`. Dilindungi Firestore Security Rules anti *self-confirmation*.
- **Notifikasi Push FCM (`P0-7`, `DEC-023`)**: Sinkronisasi token perangkat ke `users/{uid}.fcmTokens`, deep-link notifikasi ke `/transaksi/:id`, notifikasi tagihan baru otomatis, pengingat utang hari ke-3 dan ke-7 WIB, serta pengingat piket pagi pukul `07.00 WIB`.
- **Jadwal Piket Rotasi Mingguan (`P0-8`, `DEC-021`)**: Rotasi *round-robin* mingguan berbasis zona waktu WIB, dukungan daftar tugas kustom dinamis (1-12 tugas) oleh koordinator, serta konfirmasi penyelesaian tugas.
- **Laporan & Riwayat Transaksi (`P0-9`)**: Daftar transaksi berfilter (rentang tanggal maks 12 bulan, kategori, pembayar, status) dengan chip filter aktif dan paginasi 20 item per halaman.

### Fitur Lanjutan (P1) & Nilai Tambah (P2)
- **REST API & DTO Firebase Auth (`P1-1`)**: Client REST terstruktur (`UrunanApiClient`) dengan DTO eksplisit (`fromJson`/`toJson`), verifikasi token JWT Firebase, dan *token refresh* otomatis 1x pada HTTP `401`.
- **Ketahanan Offline & Jaringan (`P1-2`)**: Firestore *offline persistence* (`includeMetadataChanges: true`), indikator `Menunggu sinkron` / `Data terakhir disinkron` di Beranda, Laporan, Detail Transaksi, dan Piket, serta `RetryExecutor` dengan *exponential backoff*, timeout, dan pemetaan HTTP `401`/`404`/`429`/`500`.
- **Saran Lokasi Toko Opsional (`P1-4`, `DEC-008`)**: Tombol `Isi dari Lokasi` menggunakan `geolocator` dan reverse-geocoding (`geocoding`) dengan *fallback* penuh ke input manual bila GPS nonaktif atau izin ditolak.
- **Penagihan Sopan Eksternal (`P1-6`)**: Validasi/normalisasi nomor telepon Indonesia (`+628...`), peluncur WhatsApp, SMS, atau Telepon dengan pesan sopan otomatis melalui `url_launcher`.
- **Pemulihan Draf Form (`P1-7`)**: Penyimpanan otomatis isian form pengeluaran dengan *debounce* ke `shared_preferences` beserta banner pemulihan dan tombol hapus draf.
- **Ekspor Laporan CSV & PDF (`P2-1`, `DEC-026`)**: Ekspor CSV (UTF-8, nominal angka utuh) dan PDF dengan pembatasan akses per peran (anggota biasa mengekspor transaksinya sendiri; koordinator mengekspor seluruh rumah).
- **Grafik Pengeluaran 6 Bulan Terakhir (`P2-2`)**: Visualisasi tren pengeluaran 6 bulan terakhir per kategori beserta ringkasan total.
- **Nudge Manual 1x per 24 Jam (`P2-3`, `DEC-025`)**: Tombol `Kirim Nudge` untuk koordinator atau pembayar utama transaksi dengan pembatasan server berbasis `lastNudgeAt` (HTTP `429` jika melebihi batas).

---

## Arsitektur & Stack Teknologi

- **Framework & Bahasa**: Flutter `3.50.1` (Dart `3.14.0`), Material Design 3
- **Sistem Desain**: *Clean Flat Crisp Slate* (`DEC-012`), font `Inter` (`google_fonts`) dengan `FontFeature.tabularFigures()` untuk nominal Rupiah, skala teks teruji hingga `200%` (`DEC-009`), target sentuh minimal `48dp x 48dp`
- **State Management**: Riverpod (`flutter_riverpod`) dengan pola `AsyncNotifier` & `StreamProvider`
- **Navigasi**: `go_router` dengan `StatefulShellRoute` 4 tab utama (`Beranda`, `Piket`, `Laporan`, `Profil`) dan `FloatingActionButton` (`Catat`) sesuai `DEC-015`
- **Pola Kode**: Clean Architecture (*feature-first*: `data`, `domain`, `presentation`) dan Repository Pattern
- **Backend**: Firebase Authentication, Cloud Firestore, Firebase Storage, Firebase Cloud Messaging (FCM), dan Cloud Functions v2 (Node.js 22 / TypeScript)

### Peta Rute Aplikasi

| Rute | Layar | Keterangan |
|---|---|---|
| `/` | Splash Screen | Pengecekan sesi autentikasi awal |
| `/login` | Login & Daftar | Autentikasi Email/Password dan Google Sign-In |
| `/verifikasi-email` | Verifikasi Email | Penjagaan akun email sebelum masuk setup rumah (`DEC-022`) |
| `/rumah/setup` | Setup Rumah | Buat rumah baru atau gabung via kode undangan 6 karakter |
| `/beranda` | Beranda | Ringkasan saldo pribadi, status sinkronisasi, akses cepat, transaksi terkini |
| `/piket` | Jadwal Piket | Rotasi piket mingguan WIB dan manajemen tugas koordinator |
| `/laporan` | Laporan & Riwayat | Ringkasan, grafik 6 bulan, ekspor CSV/PDF, riwayat transaksi berfilter |
| `/profil` | Profil & Rumah | Info rumah, kode undangan, daftar anggota, edit nomor HP `+628`, logout |
| `/transaksi/baru` | Catat Pengeluaran | Form split bill (diakses lewat FAB `Catat`), struk, LBS toko, draf otomatis |
| `/transaksi/:id` | Detail Transaksi | Rincian pembagian, aksi pelunasan 2 tahap, pratinjau struk, tagih sopan & nudge |

---

## Struktur Direktori

```text
UruranAja/
├── android/                  # Konfigurasi build Android Gradle (minSdk 29) & izin manifest
├── docs/                     # Dokumen referensi historis (SRS & Proposal Proyek PDF)
├── functions/                # Backend Cloud Functions (TypeScript, Node.js 22, region asia-southeast2)
│   ├── src/                  # index.ts (trigger, scheduler, API), notifications.ts, rest_api.ts
│   └── test/                 # Unit test TypeScript & emulator smoke test
├── integration_test/         # Pengujian integrasi end-to-end emulator
├── lib/
│   ├── app/                  # Konfigurasi root app, theme binding, dan go_router
│   ├── core/                 # Theme token (DEC-012), errors/Failure, network/REST, Firebase services, utils
│   ├── shared/               # Komponen UI lintas fitur (AppCard, AppStatusChip, SyncStatusBanner, dll.)
│   └── features/             # Fitur terpisah per domain (auth, household, expenses, chores, reports, profile)
├── test/                     # Suite unit, widget, accessibility 200%, security rules, & profiling benchmark
├── DECISIONS.md              # Catatan keputusan arsitektur & resolusi OPN-xxx
├── DESIGN.md                 # Spesifikasi token visual & pedoman interaksi UI
├── PRD.md                    # Kebutuhan produk, alur pengguna, & kontrak API
├── RUNDOWN.md                # Progres implementasi per fase/blok menuju rilis
├── firebase.json             # Konfigurasi rules, indexes, functions, dan port Local Emulator Suite
├── firestore.rules           # Aturan keamanan isolasi rumah, transaksi atomik, pelunasan, piket, & nomor HP
├── firestore.indexes.json    # Indeks koleksi & collectionGroup (chores, debts)
└── storage.rules             # Validasi batas 500 KB, MIME image/jpeg, dan otorisasi anggota rumah
```

---

## Persiapan & Pengembangan Lokal

### Prasyarat
- Flutter SDK `>= 3.50.0` (Dart `>= 3.13.7`)
- Android SDK (API `29+`)
- Java `21+` (dibutuhkan oleh Firebase Local Emulator Suite)
- Node.js `22` & npm `10+` (untuk `functions/` dan `firebase-tools`)

### 1. Instalasi Dependensi

```bash
# Dependensi Flutter
flutter pub get

# Dependensi Cloud Functions (di folder functions/)
cd functions
npm install
cd ..
```

### 2. Menjalankan Firebase Local Emulator Suite (`DEC-010`, `DEC-018`, `DEC-024`)

Konfigurasi default `FirebaseConfig.useEmulator = true` menghubungkan emulator Android melalui host `10.0.2.2`:

| Layanan Emulator | Port |
|---|---|
| Authentication | `9099` |
| Cloud Firestore | `8080` |
| Cloud Functions (`asia-southeast2`) | `5001` |
| Firebase Storage | `9199` |
| Emulator UI | `4000` |

Jalankan emulator sebelum membuka aplikasi di emulator Android:

```bash
npx --yes firebase-tools emulators:start --project demo-urunanaja
```

### 3. Menjalankan Aplikasi

```bash
flutter run
```

---

## Backend Cloud Functions & REST API (`asia-southeast2`)

### Triggers & Schedulers
- **`onDebtCreatedNotify`**: Firestore trigger (`households/{householdId}/debts/{debtId}`) yang mengirim notifikasi push FCM tagihan baru ke pihak berutang serta membersihkan token FCM kedaluwarsa.
- **`sendOverdueDebtReminders`**: Cloud Scheduler harian (`0 9 * * *`, `Asia/Jakarta`) untuk mengirim pengingat sopan tepat pada hari ke-3 (`reminderDay3SentAt`) dan hari ke-7 (`reminderDay7SentAt`) bagi utang yang belum lunas.
- **`sendDailyChoreReminders`**: Cloud Scheduler harian (`0 7 * * *`, `Asia/Jakarta`, sesuai `DEC-023`) untuk mengirim pengingat piket kepada anggota bertugas di minggu berjalan yang berstatus `belum`.

### Endpoint REST API (`api`)

| Method | Path | Auth JWT | Deskripsi |
|---|---|---|---|
| `GET` | `/v1/health` | Tidak | Health check status layanan & region `asia-southeast2` |
| `GET` | `/v1/users/me` | Ya | Mengambil profil pengguna aktif |
| `PUT` | `/v1/users/me/fcm-token` | Ya | Menyimpan/memperbarui token FCM pengguna |
| `GET` | `/v1/households/{hid}/balances/me` | Ya | Mengagregasi daftar & total utang/piutang pribadi di rumah |
| `POST` | `/v1/households/{hid}/debts/{debtId}/nudge` | Ya | Mengirim push pengingat manual dengan batas 1x/24 jam (`429` jika belum 24 jam) |

---

## Pengujian & Verifikasi

```bash
# Format & analisis statik kode Dart/Flutter
dart format .
flutter analyze --no-fatal-infos

# Unit, widget, accessibility 200%, & profiling benchmark tests
flutter test test/core test/features test/shared test/performance test/widget_test.dart

# Build & unit test Cloud Functions (Node.js built-in test runner)
cd functions
npm test
cd ..

# Integration test Firestore & Storage Security Rules pada Firebase Emulator
npx --yes firebase-tools emulators:exec --project demo-urunanaja --only auth,firestore,storage "flutter test test/integration/security_rules_emulator_test.dart"

# Smoke test live HTTP Cloud Functions pada Emulator
npx --yes firebase-tools emulators:exec --project demo-urunanaja --only auth,firestore,functions "node functions/test/emulator_smoke.mjs"

# Build APK debug
flutter build apk --debug
```

Status verifikasi terakhir pada basis kode:
- Suite non-emulator (`test/core`, `test/features`, `test/shared`, `test/performance`, `test/widget_test.dart`): **155/155 PASS**
- Cloud Functions unit test (`functions/test/*.test.ts`): **10/10 PASS**
- Security Rules integration test (`test/integration/security_rules_emulator_test.dart`): **8/8 PASS**
- Live Functions Emulator smoke test (`functions/test/emulator_smoke.mjs`): **PASS**
- `flutter analyze --no-fatal-infos`: **0 error, 0 warning**

---

## Referensi Dokumen Proyek

Urutan prioritas acuan dokumen apabila terdapat perbedaan spesifikasi:
1. [DECISIONS.md](DECISIONS.md) — Keputusan resmi pemilik proyek dan daftar status `OPEN`/`RESOLVED`
2. [PRD.md](PRD.md) — Spesifikasi kebutuhan fungsional/non-fungsional, skema data, dan kontrak API
3. [DESIGN.md](DESIGN.md) — Token visual, komponen Material Design 3, dan standar aksesibilitas
4. [AGENTS.md](AGENTS.md) — Konvensi teknis, batasan keamanan data, dan alur kerja pengembang
5. [RUNDOWN.md](RUNDOWN.md) — Catatan progres pengerjaan bertahap menuju rilis
