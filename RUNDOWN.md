# RUNDOWN PENGERJAAN URUNANAJA (TARGET: 26 DESEMBER 2026)

**Dokumen:** `RUNDOWN.md`  
**Proyek:** UrunanAja (`com.urunanaja.app`)  
**Periode:** 10 – 26 Desember 2026  
**Acuan Utama:** [DECISIONS.md](DECISIONS.md) → [PRD.md](PRD.md) → [DESIGN.md](DESIGN.md) → [AGENTS.md](AGENTS.md)

> **Aturan Penggunaan Dokumen Ini:**  
> Sebelum memulai setiap tugas baru, **WAJIB baca file ini terlebih dahulu** untuk memastikan urutan pekerjaan, status `SEDANG DIKERJAKAN`, dan keputusan `[OPEN]` yang perlu dikonfirmasi. Setelah tugas selesai dan teruji (`dart format .`, `flutter analyze`, `flutter test`), perbarui status menjadi `[x]` dan geser penanda `TUGAS AKTIF`.

---

## TUGAS AKTIF SAAT INI

- **Sedang Dikerjakan:** **Blok C2 — Uji Perangkat Fisik Android & Profiling `--profile`**
- **Berikutnya:** `Blok C3 (Finalisasi, Signing Release, Build APK/AAB, & Materi Demo 26 Des)`

---

## RINGKASAN STATUS SELESAI (BASELINE 10 DESEMBER 2026)

- [x] **Environment & Build:** Flutter 3.50.1, Dart 3.14.0, Android SDK 36 (`D:\DevTools`), Firebase Local Emulator Suite, & `app-debug.apk` berhasil dibuat.
- [x] **Design System & Shell:** Tema *Clean Flat Crisp Slate* (`DEC-012`), font Inter (`DEC-001`), Bottom Nav 4 tab (`Beranda`, `Piket`, `Laporan`, `Profil`) + FAB `Catat` (`DEC-015`), shared widgets.
- [x] **Auth Email & Password (`P0-1` sebagian):** Login, daftar akun, logout, redirect guard, & cek sesi Splash.
- [x] **Rumah & Kode Undangan (`P0-2`):** Buat rumah, gabung kode 6 karakter, `WriteBatch` atomik, stream anggota, & profil rumah.
- [x] **Expense, Split Bill, Kompresi Struk & Settlement (`P0-3`, `P0-4` upload, `P0-5`, `P0-6`):** `CalculateSplitUseCase` (`DEC-020`), `CreateExpenseUseCase` (`DEC-019`), `SettleDebtUseCase` (`DEC-007`), kompresi JPEG `≤ 500 KB` di `Isolate.run`, `ExpenseDetailScreen`, & saldo reaktif.
- [x] **Security Rules & Pengujian Tahap 4:** `firestore.rules` + `storage.rules` teruji, **95/95 test PASS**, laporan [TAHAP_4_TESTING_PROFILING_URUNANAJA.pdf](docs/reports/TAHAP_4_TESTING_PROFILING_URUNANAJA.pdf).

---

## FASE A — SELESAIKAN SISA FITUR WAJIB MVP / P0 (11 – 15 DESEMBER 2026)

### Blok A1 (11–12 Des): Pratinjau Struk di Detail & Filter Laporan Lengkap (`P0-4`, `P0-9`) — SELESAI (10 Des 2026)
- [x] Tampilkan pratinjau foto struk dari Firebase Storage (`getReceiptDownloadUrl`) + modal zoom di `lib/features/expenses/presentation/screens/expense_detail_screen.dart` (saat `receiptPath != null`, lengkap dengan loading/error state).
- [x] Lengkapi `lib/features/reports/presentation/screens/reports_screen.dart` dengan:
  - [x] Filter rentang tanggal (maksimal 12 bulan, validasi tanggal awal ≤ tanggal akhir).
  - [x] Filter pembayar (`payerUid`).
  - [x] Chip filter aktif yang dapat dihapus & pagination 20 item per halaman.
- [x] Tambah widget test untuk `NewExpenseScreen` dan `ExpenseDetailScreen` (alur split bill, simpan, dan pelunasan 2 langkah).
- [x] Verifikasi `dart format .`, `flutter analyze --no-fatal-infos`, `flutter test` (**99/99 PASS** pada suite non-emulator; 12 emulator integration test belum dijalankan ulang pada sesi ini).

### Blok A2 (13–14 Des): Fitur Piket Rotasi Mingguan di Firestore (`P0-8`) — SELESAI (10 Des 2026)
- [x] *(Konfirmasi `OPN-003` selesai → **`DEC-021` Opsi B**: 4 tugas bawaan + tugas kustom dinamis oleh koordinator).*
- [x] Buat layer `domain` (`ChoreEntity`, `ChoreRepository`, `GenerateWeeklyRotationUseCase`, `CompleteChoreUseCase`) dan `data` (`ChoreModel`, `ChoreRemoteDataSource`, `ChoreRepositoryImpl`) pada `lib/features/chores/`, plus dukungan `choreTasks` di `HouseholdEntity`/`HouseholdModel`.
- [x] Buat Riverpod provider (`chore_provider.dart`) untuk stream jadwal minggu berjalan WIB, aksi `Tandai Selesai`, kelola tugas kustom, serta buat ulang rotasi (khusus koordinator).
- [x] Hubungkan `lib/features/chores/presentation/screens/chores_screen.dart` ke Firestore dan tambahkan `ManageChoreTasksDialog` (ganti data dummy, tambah dialog konfirmasi saat menandai selesai).
- [x] Perbarui `firestore.rules` untuk subkoleksi `households/{hid}/chores/{choreId}` dan `choreTasks` pada `households/{hid}`.
- [x] Tulis unit (`generate_weekly_rotation_usecase_test.dart`), widget (`chores_screen_test.dart`), dan integration test Security Rules (`TC-CHORE-SEC` di `security_rules_emulator_test.dart`) — **109/109 unit/widget + 13/13 emulator integration PASS**.

### Blok A3 (15 Des): Google Sign-In, Verifikasi Email, FCM Token Profil, & Aksesibilitas Profil (`P0-1`, `P0-7`) — SELESAI (11 Des 2026)
- [x] *(Konfirmasi `OPN-002` selesai → **`DEC-022` Opsi A**: wajib verifikasi email sebelum masuk `/rumah/setup`; Google Sign-In siap diuji lokal & siap pakai bila `google-services.json` + SHA-1 produksi dipasang).*
- [x] Implementasikan `signInWithGoogle()` di `lib/features/auth/data/datasources/auth_remote_data_source.dart` (`google_sign_in 7.2.0` + `GoogleAuthClient`) serta `VerifyEmailScreen` + router guard (`/verifikasi-email`).
- [x] Simpan token FCM perangkat ke `users/{uid}.fcmTokens` saat login/refresh token (`AuthNotifier`) dan pasang deep-link notifikasi ke `/transaksi/:id` (`FirebaseMessagingService` + `UrunanAjaApp`).
- [x] Perbaiki tinggi tombol `Salin` di `lib/features/profile/presentation/screens/profile_screen.dart` dari `40dp` menjadi minimal `48dp` serta perbaiki overflow skala font 200% (`Wrap` & `Expanded`/`Flexible`).
- [x] Tambah test Google Sign-In & verifikasi email (`auth_remote_data_source_test.dart`, `verify_email_screen_test.dart`) & aksesibilitas profil (`profile_screen_test.dart`) — **116/116 unit/widget/a11y/profiling PASS**.

---

## FASE B — FITUR P1 & BACKEND NOTIFIKASI (16 – 20 DESEMBER 2026)

### Blok B1 (16–17 Des): Telephony Tagih Sopan & Pemulihan Draf Form (`P1-6`, `P1-7`) — SELESAI (11 Des 2026)
- [x] Tambah field & validasi nomor telepon Indonesia (`08` / `+62`) pada profil pengguna (`users/{uid}.phone` dan `households/{hid}/members/{uid}.phone`, `PhoneValidator`, `ProfileScreen`, serta `firestore.rules`).
- [x] Implementasikan tombol penagihan sopan via **WhatsApp, SMS, dan Telepon** (`url_launcher` via `TelephonyLauncher` & `BuildTelephonyReminderUseCase`) di `ExpenseDetailScreen` (teks otomatis berisi nominal & nama rumah, pengguna tetap menekan kirim sendiri, fallback ramah bila WhatsApp belum terpasang/nomor kosong).
- [x] Implementasikan pemulihan draf form `NewExpenseScreen` memakai `shared_preferences` (`ExpenseDraftStorage`) agar input tidak hilang saat keluar/background, dilengkapi banner pemulihan & tombol reset draf.
- [x] Tulis unit (`phone_validator_test.dart`), widget (`expense_detail_screen_test.dart`, `new_expense_screen_test.dart`, `profile_screen_test.dart`), dan integration test security rules (`security_rules_emulator_test.dart`) — **127/127 unit/widget + 8/8 suite emulator security rules PASS**.

### Blok B2 (18–19 Des): Indikator Status Offline & LBS Saran Nama Toko (`P1-2`, `P1-4`) — SELESAI (11 Des 2026)
- [x] Tambah utilitas konektivitas & ketahanan jaringan (`NetworkStatusService`, `RetryExecutor` dengan exponential backoff, timeout, dan pemetaan HTTP 401/404/500) serta widget `SyncStatusBanner`.
- [x] Teruskan metadata sinkronisasi Firestore (`snapshots(includeMetadataChanges: true)` → `isFromCache`, `hasPendingWrites`) pada model/entity transaksi, utang, dan piket, serta tampilkan indikator `"Data terakhir disinkron"` & `"Menunggu sinkron"` / `AppStatusType.menungguSinkron` pada **Beranda**, **Laporan**, **Detail Transaksi**, dan **Piket**.
- [x] Tambah tombol opsional `"Isi dari Lokasi"` (`geolocator` + `geocoding 5.1.0`, `SuggestStoreNameUseCase`, izin lokasi di `AndroidManifest.xml`) pada `NewExpenseScreen` sesuai `DEC-008` dengan chip saran alternatif & input manual tetap tersedia kapan saja.
- [x] Tulis unit & widget test skenario offline, retry HTTP 401/404/500, penolakan izin lokasi, dan accessibility 200% font scale (`retry_executor_test.dart`, `sync_status_banner_test.dart`, `suggest_store_name_usecase_test.dart`, `home_screen_test.dart`, `new_expense_screen_test.dart`, `expense_detail_screen_test.dart`, `reports_screen_test.dart`, `chores_screen_test.dart`) — **141/141 PASS**.

### Blok B3 (20 Des): Cloud Functions Notifikasi & Scheduler (`P0-7`, `P1-1`) — SELESAI (11 Des 2026)
- [x] *(Konfirmasi `OPN-004` & `OPN-008` selesai → **`DEC-023`** pengingat piket 07.00 WIB aktif & **`DEC-024`** pengujian penuh via Firebase Emulator Suite tanpa aktivasi Blaze dulu).*
- [x] Siapkan proyek `functions/` (Node.js 22 / TypeScript, region `asia-southeast2`, konfigurasi emulator `5001` di `firebase.json` & index collectionGroup di `firestore.indexes.json`) untuk:
  - [x] Trigger push notification FCM tagihan baru saat dokumen utang dibuat (`onDebtCreatedNotify`), disertai pembersihan token FCM tidak valid.
  - [x] Scheduler harian pengingat sopan tepat hari ke-3 dan hari ke-7 WIB (`sendOverdueDebtReminders`, `0 9 * * *` `Asia/Jakarta`).
  - [x] Scheduler harian pengingat piket pagi 07.00 WIB (`sendDailyChoreReminders`, `0 7 * * *` `Asia/Jakarta` sesuai `DEC-023`).
  - [x] Endpoint REST API `P1-1` (`api`: `/v1/health`, `/v1/users/me`, `/v1/users/me/fcm-token`, `/v1/households/:hid/balances/me`) beserta klien Flutter `UrunanApiClient` + DTO eksplisit (`HealthStatusDto`, `UserMeDto`, `BalanceSummaryDto`) + refresh token 1x pada 401.
- [x] Jalankan `npm test` (`functions/test/*.test.ts` — **9/9 PASS**), smoke test live di Firebase Functions/Auth/Firestore Emulator (`emulator_smoke.mjs` — **PASS**), dan seluruh Flutter tests (`urunan_api_client_test.dart` dkk — **145/145 PASS**).

---

## FASE C — FITUR P2 (OPSIONAL), UJI FISIK & RILIS (21 – 26 DESEMBER 2026)

### Blok C1 (21–22 Des): Nilai Tambah P2 (`DEF-001`) — SELESAI (11 Des 2026)
- [x] *(Konfirmasi `OPN-007` & `OPN-015` selesai → **`DEC-025`** koordinator + pembayar utama berhak nudge 1×/24 jam & **`DEC-026`** format ekspor CSV + PDF tanpa Excel).*
- [x] Grafik pengeluaran bulanan 6 bulan terakhir per kategori (`ComputeMonthlySpendingUseCase`, `MonthlySpendingChartCard`) pada `ReportsScreen` (`P2-2`).
- [x] Ekspor laporan CSV (UTF-8, nominal angka bulat) & PDF (`GenerateReportExportUseCase`, `ReportExportGenerator`, `SharePlusReportExportSharer` + pembatasan akses per peran) pada `ReportsScreen` (`P2-1`).
- [x] Endpoint & tombol **Kirim Nudge** manual (`POST /v1/households/:hid/debts/:debtId/nudge` dengan batas 24 jam HTTP `429`, `UrunanApiClient.sendDebtNudge`, `ExpenseDetailScreen`) sesuai `P2-3` & `DEC-025`.
- [x] Tulis unit & widget test Blok C1 (`compute_monthly_spending_usecase_test.dart`, `generate_report_export_usecase_test.dart`, `reports_screen_test.dart`, `expense_detail_screen_test.dart`, `urunan_api_client_test.dart`, `rest_api.test.ts`) — **155/155 Flutter + 10/10 Functions PASS**.

### Blok C2 (23–24 Des): Uji Perangkat Fisik Android & Profiling `--profile`
- [ ] Uji *end-to-end* pada HP Android fisik / Android Emulator AVD (`flutter run --profile`): kamera asli, offline sync, Google Sign-In, font scale sistem 200%, dan cold start ≤ 3 detik.
- [ ] Catat bukti DevTools (frame time, CPU, memory, energy/baterai).

### Blok C3 (25–26 Des): Finalisasi & Rilis Android
- [ ] Jalankan verifikasi penuh: `dart format .`, `flutter analyze --no-fatal-infos`, seluruh `flutter test` + integration test Emulator.
- [ ] Konfigurasi signing release di `android/app/build.gradle.kts` (ganti debug signing) dan bangun `flutter build apk --release` & `flutter build appbundle --release`.
- [ ] Jalankan `graphify update .`, rapikan dokumentasi akhir, dan siapkan materi demo/pengumpulan 26 Desember.

---

## DAFTAR KEPUTUSAN `[OPEN]` YANG PERLU KONFIRMASI PEMILIK

| ID | Area | Pertanyaan | Dampak ke Blok |
|---|---|---|---|
| **OPN-002** | Autentikasi | `RESOLVED` (`DEC-022` — Opsi A: wajib verifikasi email) | Blok A3 |
| **OPN-003** | Piket | `RESOLVED` (`DEC-021` — Opsi B: 4 tugas bawaan + tugas kustom dinamis koordinator) | Blok A2 |
| **OPN-004** | Notifikasi | `RESOLVED` (`DEC-023` — Scheduler piket 07.00 WIB aktif) | Blok B3 |
| **OPN-006** | Sensor P1-5 | Spesifikasi & ambang batas sensor shake dan sensor cahaya *(masih ditunda `PENDING_SPECIFICATION`)* | Pasca-Blok B |
| **OPN-007** | Nudge P2-3 | `RESOLVED` (`DEC-025` — Koordinator & pembayar utama berhak nudge 1×/24 jam) | Blok C1 |
| **OPN-008** | Firebase Blaze | `RESOLVED` (`DEC-024` — Uji penuh via Emulator Suite; Blaze saat deploy rilis) | Blok B3 / C3 |
| **OPN-015** | Ekspor P2-1 | `RESOLVED` (`DEC-026` — Format CSV & PDF saja sesuai PRD) | Blok C1 |

> **Catatan Larangan Scope (`DEC-014`):** Tetap **JANGAN** mengimplementasikan payment gateway, iOS/web, anggaran kategori, transaksi berulang, OCR struk (`OPN-013`), kartu rekening di profil (`DEC-006`/`OPN-014`), maupun keluar rumah (`OPN-009`) tanpa persetujuan tertulis pemilik proyek.
