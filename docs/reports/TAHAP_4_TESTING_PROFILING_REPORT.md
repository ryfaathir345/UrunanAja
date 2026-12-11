# LAPORAN TAHAP 4 — TESTING DAN PROFILING
## Aplikasi Mobile Android: UrunanAja (`com.urunanaja.app`)

**Tanggal Eksekusi:** 5 Desember 2026  
**Framework & Runtime:** Flutter 3.50.1 (stable) · Dart 3.14.0 · Material Design 3 · Riverpod · GoRouter  
**Backend Pengujian:** Firebase Local Emulator Suite (Auth `9099`, Firestore `8080`, Storage `9199`)  
**Hasil Akhir Full Suite (`flutter test`):** **95 / 95 PASS (100%)** dalam 11 detik · `flutter analyze`: **0 error, 0 warning**

---

## 1. Checklist Kelengkapan Tahap 4 (5 / 5 Siap)

| No | Kriteria Kelengkapan | Status | Bukti Utama |
| :-: | :--- | :-: | :--- |
| 1 | Test case dan hasil uji | **SIAP** | 95/95 automated test PASS (`Unit`, `Widget`, `Integration`, `Accessibility`, `Performance`) |
| 2 | Bug / perbaikan tercatat | **SIAP** | 6 bug nyata ditemukan & diperbaiki (aksesibilitas 44dp→48dp, hardcode hex, `storage.rules`, konflik label tab, token radius, format tabular) |
| 3 | API / UI / Async testing | **SIAP** | 12/12 Firebase Emulator API & Security Rules test, 49 Widget/UI test, 5 Async `Isolate.run` test |
| 4 | Profiling report | **SIAP** | Benchmark empiris CPU, Memori (RSS), Frame Pump, & Main-Thread Anti-ANR (`profiling_benchmark_test.dart`) |
| 5 | Validasi keamanan dan aksesibilitas | **SIAP** | Isolasi household, anti self-confirmation, immutable `lunas`, Storage ≤ 500 KB & MIME JPEG, font scale 200%, touch target ≥ 48dp |

---

## 2. Rekapitulasi Test Case & Hasil Uji (95 / 95 PASS)

| Kategori Pengujian | Berkas Pengujian | Jumlah | Lulus | Gagal | Cakupan Utama |
| :--- | :--- | :-: | :-: | :-: | :--- |
| **Unit — Domain & Core** | `firebase_services_test.dart`, `auth_repository_test.dart`, `household_entity_test.dart`, `household_repository_test.dart`, `calculate_split_usecase_test.dart`, `settle_debt_usecase_test.dart` | 29 | **29** | 0 | Split bill rata (sisa pembulatan ke pembayar), custom split `DEC-020` (pembayar boleh Rp 0 tanpa self-debt), pelunasan 2 langkah (`DEC-007`), saldo reaktif, format `Rp 125.000` |
| **Async / Anti-ANR (`Isolate.run`)** | `image_compressor_test.dart` | 2 | **2** | 0 | Kompresi gambar 1600×1200 di `Isolate.run` → JPEG `≤ 500 KB` & `≤ 1280 px`, penolakan file kosong/non-gambar |
| **Widget & UI Navigation** | `login_screen_test.dart`, `household_setup_screen_test.dart`, `navigation_test.dart`, `widget_test.dart`, `app_button_test.dart`, `app_confirmation_dialog_test.dart`, `app_status_chip_test.dart`, `app_text_field_test.dart` | 45 | **45** | 0 | 4 tab Bottom Nav (`Beranda`, `Piket`, `Laporan`, `Profil`) + FAB `Catat` (`DEC-015`), guard redirect auth/rumah, validasi form, dialog konfirmasi |
| **Accessibility & Font Scale 200%** | `accessibility_200_scale_test.dart` | 4 | **4** | 0 | Uji bebas `RenderFlex overflow` pada `TextScaler.linear(2.0)` (`DEC-009`) di Beranda, Piket, Laporan, Catat Pengeluaran + verifikasi tombol `≥ 48dp` |
| **API & Security Rules (Emulator)** | `firebase_auth_emulator_test.dart` (port `9099`), `security_rules_emulator_test.dart` (port `8080`, `9199`) | 12 | **12** | 0 | Registrasi, login valid/salah, sesi/logout, Client Atomic Write (`DEC-019`), isolasi lintas rumah (`403`), immutable transaksi, anti self-confirmation (`403`), Storage ≤ 500 KB & MIME JPEG |
| **Performance, Memory & Anti-ANR** | `profiling_benchmark_test.dart` | 3 | **3** | 0 | Benchmark kompresi 3 resolusi + main-thread tick monitor, throughput CPU 1.000 split & agregasi saldo, stabilitas memori RSS 20x tab switch |
| **TOTAL (`flutter test`)** | **19 berkas test** | **95** | **95** | **0** | **100% PASS dalam 11 detik** |

### Matriks Kondisi Jaringan & Perangkat
- **Jaringan Normal (Local Emulator HTTP):** Verifikasi 200 OK untuk transaksi atomik, registrasi/login, pelunasan 2 langkah, dan unggah struk JPEG ≤ 500 KB.
- **Jaringan Offline / Error Server:** Firestore offline persistence diaktifkan secara default pada konfigurasi service (`DEC-018`); kegagalan autentikasi/jaringan dipetakan ke domain `Failure` ramah berbahasa Indonesia (`AuthFailure`, `ServerFailure`, `ValidationFailure`), serta *best-effort cleanup* otomatis menghapus file struk orphan di Storage bila batch Firestore gagal.
- **Perangkat & Layar:** Diuji pada viewport standar Flutter (`800×600` & Android compact `412×917 dp`) dengan skala teks normal (`1.0x`) dan **ekstrem (`2.0x` / 200%)** untuk menjamin ketahanan tata letak di berbagai ukuran layar Android 10+ (`minSdk = 29`).

---

## 3. Validasi Keamanan & Aksesibilitas

### A. Keamanan (Firebase Security Rules — Teruji Empiris di Emulator)
1. **Isolasi Data Lintas Rumah (`TC-SEC-NEG-01/02`):** Akses unauthenticated maupun user `outsider` (terdaftar di Auth tetapi bukan anggota `households/{hid}/members/{uid}`) terhadap transaksi & struk rumah lain ditolak server dengan **HTTP 403**.
2. **Integritas Transaksi & Client Atomic Write (`DEC-019`):** Transaksi induk dan dokumen utang anak (`debts/{txId}_{fromUid}`) ditulis atomik via `WriteBatch`; percobaan mengubah nominal transaksi pasca-dibuat ditolak **HTTP 403** (`allow update, delete: if false`).
3. **Pelunasan 2 Langkah & Anti Self-Confirmation (`DEC-007`):** Debtor (`fromUid`) hanya dapat mengubah `belum_bayar` → `menunggu_konfirmasi` (`200 OK`). Percobaan debtor mengonfirmasi `lunas` sendiri ditolak **HTTP 403**. Hanya creditor (`toUid`) yang dapat mengonfirmasi `lunas` (`200 OK`), dan setelah `lunas` dokumen terkunci permanen (percobaan rollback ditolak **HTTP 403**).
4. **Keamanan Storage Struk:** Anggota rumah dapat mengunggah JPEG `≤ 500 KB` (`200 OK`); unggahan `520 KB` (`> 500 KB`) ditolak **HTTP 403**; MIME palsu (`text/plain`) ditolak **HTTP 403**; akses baca oleh `outsider` ditolak **HTTP 403**.

### B. Aksesibilitas (WCAG 2.1 Level AA & `DEC-009`)
- **Target Sentuh ≥ 48dp:** Seluruh tombol aksi utama, FAB (`56×56 dp`), chip filter (`MaterialTapTargetSize.padded`), dan tombol `Tandai Selesai` (`48dp`) telah terverifikasi.
- **Skala Font 200%:** Terbukti 0 exception `RenderFlex overflow` pada `TextScaler.linear(2.0)` di 4 layar utama (`accessibility_200_scale_test.dart`).
- **Kontras & Semantik:** Palet *Clean Flat Crisp Slate* (`DEC-012`) memisahkan status dengan **ikon Material + teks eksplisit** (bukan warna saja, tanpa emoji), serta `FontFeature.tabularFigures()` pada nominal Rupiah penuh (`Rp 125.000`).

---

## 4. Hasil Profiling CPU, Memori, Frame Rate, Baterai, & Risiko ANR

Pengukuran dilakukan secara empiris melalui `test/performance/profiling_benchmark_test.dart` pada Dart VM 3.14.0 / Flutter 3.50.1:

### A. Profiling Async & Anti-ANR (`Isolate.run` Image Compression)
| Resolusi Input | Ukuran Output JPEG | Dimensi Output | Durasi Kompresi | Target PRD | Main-Thread Ticks (per 16ms) | Risiko ANR |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| `1600 × 1200` | **459,0 KB** | `1280 × 960` (q=85) | **140 ms** | ≤ 1.000 ms | **8 ticks** (aktif penuh) | **0 ms freeze** |
| `2400 × 1800` | **407,0 KB** | `1280 × 960` (q=85) | **147–190 ms** | ≤ 1.000 ms | **9–11 ticks** (aktif penuh) | **0 ms freeze** |
| `3200 × 2400` | **359,8 KB** | `1280 × 960` (q=85) | **183–269 ms** | ≤ 1.000 ms | **11–16 ticks** (aktif penuh) | **0 ms freeze** |

*Analisis:* Seluruh beban decode/resize/encode gambar berjalan di background isolate (`Isolate.run`), sehingga event loop utama tetap mengeksekusi timer 16ms (setara 60 fps) tanpa jeda. Durasi terlama (269 ms pada resolusi 7,6 MP) masih jauh di bawah batas PRD (1.000 ms) dan ambang ANR Android (5.000 ms).

### B. Profiling CPU (Logika Bisnis Domain)
- **1.000× `CalculateSplitUseCase.calculateEqualSplit`:** `7,22–10,72 ms` total (~`0,01 ms` per transaksi).
- **1.000× `UserBalanceSummary.fromDebts` (agregasi saldo reaktif):** `0,41–0,68 ms` total (< 1 ms, aman untuk rebuild reaktif Riverpod pada 60fps / budget `16,6 ms` per frame).

### C. Profiling Frame Render & Memori (RSS)
- **Initial App Render:** `641–820 ms` (jauh di bawah target *cold start* PRD `≤ 3.000 ms`).
- **20× Perpindahan Tab (`StatefulShellRoute.indexedStack`):** Rata-rata `48,65–54,08 ms` (termasuk animasi transisi `pumpAndSettle`), maksimum `174,06–198,48 ms` saat inisialisasi cabang tab pertama kali.
- **Stabilitas Memori (Memory Leak Check):** RSS awal `289,8–292,4 MB` → sesudah 20 siklus perpindahan tab `297,4–300,8 MB` (**delta +7,6 s.d. +8,4 MB** stabil, seluruh `TextEditingController` dan listener dibersihkan pada `dispose()`).

### D. Analisis Konsumsi Baterai (Arsitektural & Batasan Perangkat)
- Pengukuran *hardware battery drain (mAh)* memerlukan perangkat fisik Android (Android Studio Energy Profiler / `adb dumpsys batterystats`) yang belum tersedia pada sesi pengujian desktop ini.
- Secara arsitektural, aplikasi telah menerapkan pola hemat baterai: (1) tidak ada polling background timer (menggunakan Firestore reactive stream & cache lokal); (2) tidak ada sensor/GPS aktif terus-menerus (`DEC-008`: LBS on-demand); (3) kompresi gambar selesai dalam < 300 ms di Isolate sehingga CPU wake-time sangat singkat.

---

## 5. Daftar Bug yang Ditemukan & Perbaikan yang Dilakukan

| No | Bug / Temuan yang Ditemukan | Dampak | Perbaikan yang Dilakukan | Verifikasi |
| :-: | :--- | :--- | :--- | :--- |
| 1 | **Touch Target Kurang dari 48dp** pada tombol `Tandai Selesai` (`height: 44`) di `chores_screen.dart` | Melanggar WCAG 2.1 AA / `DESIGN.md` (sulit ditekan satu tangan) | Dinaikkan menjadi `height: 48` dengan `minimumSize: Size(48, 48)` | Lulus `accessibility_200_scale_test.dart` |
| 2 | **Hardcoded Hex Color & Hilangnya `tabularFigures()`** (`0xFF2BD4BF`, `0xFFB3BFD9`) di `home_screen.dart` & `chores_screen.dart` | Melanggar design token `DEC-012` dan membuat kolom angka Rupiah tidak sejajar | Menambahkan token `AppColors.darkHighlightTeal` & `AppColors.darkSubtitle` serta `FontFeature.tabularFigures()` pada seluruh nominal | Lulus `flutter analyze` & visual audit |
| 3 | **Konflik Label Quick Action vs Bottom Navigation** (`Piket`, `Laporan`, `Profil` ganda) di `home_screen.dart` | Menyebabkan ambiguitas aksesibilitas/finder dan menggagalkan 2 test navigasi | Membedakan label Quick Action menjadi `Catat`, `Jadwal`, `Riwayat`, `Rumah` | `navigation_test.dart` 5/5 PASS |
| 4 | **Aturan `storage.rules` Menolak Upload Valid Tanpa Custom Metadata** (`request.resource.metadata.uploadedBy` pada `allow create`) | Menyebabkan HTTP 403 palsu pada unggahan REST JPEG yang sah | Menyelaraskan `allow create` untuk memvalidasi `isHouseholdMember`, `.jpg`, `≤ 500 KB`, & `image/jpeg`, serta null-safe check pada `allow delete` | `security_rules_emulator_test.dart` 6/6 PASS |
| 5 | **Token `AppRadius.transactionRow` Belum Terdefinisi & `FakeStorageService` Belum Sinkron** | Gagal kompilasi pada layar transaksi & test service | Menambahkan `AppRadius.transactionRow = 16.0` (sesuai `DESIGN.md`) dan melengkapi kontrak `FirebaseStorageService` | 0 compile error, `flutter analyze` 0 error |
| 6 | **Ketidakcocokan Parameter Shared Widget** (`onAction` vs `onActionPressed`, `content` vs `message`) | Potensi error kompilasi pada dialog konfirmasi & empty state | Diselaraskan penuh dengan kontrak `AppEmptyState`, `AppConfirmationDialog`, dan `AppSectionHeader` | 95/95 `flutter test` PASS |
