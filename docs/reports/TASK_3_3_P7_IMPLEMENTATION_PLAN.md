# RENCANA IMPLEMENTASI TEKNIS TASK 3.3 — EXPENSE MANAGEMENT (TASK 3.3-P7-R)

**Proyek:** UrunanAja (`com.urunanaja.app`)  
**Task:** 3.3 — Expense Management (P0 — Core Feature)  
**Dokumen:** `docs/reports/TASK_3_3_P7_IMPLEMENTATION_PLAN.md`  
**Tahap:** Task 3.3-P7-R — Implementation Plan Remediation  
**Tanggal:** 17 November 2026  
**Status:** **PLANNING ONLY — NO IMPLEMENTATION**  
**Agent:** Antigravity  
**Mode Operasi:** **STRICTLY AUDIT & PLANNING — ZERO CODE MODIFICATIONS**

---

## 1. RINGKASAN KONDISI REPOSITORY AKTUAL

Audit mendalam terhadap struktur kode, pustaka, dan konfigurasi repo pada 17 November 2026 menghasilkan temuan faktual berikut:

### A. Struktur Feature `expenses` (`lib/features/expenses/`)
- `lib/features/expenses/data/`: Direktori ada, saat ini **kosong** (belum ada model DTO, datasource, maupun implementasi repository).
- `lib/features/expenses/domain/`: Direktori ada, saat ini **kosong** (belum ada entitas `Expense`, `Debt`, `Participant`, usecase kalkulasi split, maupun kontrak repository).
- `lib/features/expenses/presentation/screens/home_screen.dart`: Ada (301 baris). Masih menggunakan data mock statis untuk kartu saldo (`"TOTAL UTANG SAYA"`, `"2 tagihan"`, Rp 45.000) dan daftar transaksi dummy. Sudah terhubung ke `authNotifierProvider` dan `currentHouseholdStreamProvider`.
- `lib/features/expenses/presentation/screens/new_expense_screen.dart`: Ada (176 baris). Berupa form draft awal dengan chip kategori dan anggota hardcoded, belum terhubung ke Riverpod provider, kamera/galeri struk, kalkulasi pembagian dinamis, maupun Firestore batch write.
- `lib/features/expenses/presentation/screens/expense_detail_screen.dart`: **Belum ada** (diperlukan untuk `/transaksi/:id` sesuai PRD Layar 7 / `SCR-07`).

### B. Feature Terkait (`reports` & `household`)
- `lib/features/reports/presentation/screens/reports_screen.dart`: Ada (240 baris). Memuat tab filter kategori ("Semua", "Makanan", "Kebersihan", "Listrik dan Air") tetapi masih menampilkan ringkasan statis ("Rp 168.000") dan item transaksi dummy.
- `lib/features/household/`: Arsitektur Clean Architecture lengkap (`household_model.dart`, `household_member_model.dart`, `household_remote_data_source.dart`, `household_repository_impl.dart`, `household_provider.dart`). Memberikan pola arsitektur rujukan yang konsisten untuk feature `expenses`.

### C. Service Layer Firebase (`lib/core/services/firebase/`)
- `firestore_service.dart`: Kelas abstrak dan implementasi sudah mendefinisikan `transactionsCollection(hid)` dan `debtsCollection(hid)` pada subkoleksi `households/{hid}/transactions` dan `households/{hid}/debts`.
- `firebase_storage_service.dart`: Sudah mendefinisikan `getReceiptRef`, `uploadReceipt` (metadata `image/jpeg`), dan `getReceiptDownloadUrl` pada path `households/{hid}/receipts/{transactionId}.jpg`.
- `firebase_providers.dart`: Riverpod providers untuk `firestoreServiceProvider`, `storageServiceProvider`, `authServiceProvider`, dll. sudah terkonfigurasi.

### D. Routing & Navigasi (`lib/app/router/`)
- `route_constants.dart`: Memiliki `home = '/beranda'`, `reports = '/laporan'`, `newExpense = '/transaksi/baru'`. Rute `expenseDetail = '/transaksi/:id'` **belum terdaftar**.
- `app_router.dart`: Menampilkan bottom navigation 4 tab (`Beranda`, `Piket`, `Laporan`, `Profil`) + FAB "Catat" (`/transaksi/baru`). Rute detail transaksi belum didaftarkan di `GoRoute`.

### E. Security Rules (`firestore.rules` & `storage.rules`)
- `firestore.rules`: Subkoleksi `transactions/{txId}` dan `debts/{debtId}` saat ini berstatus `allow read: if isMember(hid); allow write: if false;`. Belum mendukung Client Atomic Write maupun settlement 2 tahap.
- `storage.rules`: Jalur `households/{hid}/receipts/{fileName}` sudah memiliki aturan `allow read: if request.auth != null;` dan `allow write: if request.auth != null && request.resource.size <= 512000 && request.resource.contentType.matches('image/jpeg');`. Perlu diperketat keanggotaan household saat implementasi.

---

## 2. AUDIT TEST BASELINE & KLARIFIKASI STATUS ENVIRONMENT

Hasil eksekusi suite pengujian aktual per 17 November 2026 diklarifikasi secara terpisah dan tegas agar tidak menimbulkan misinterpretasi:

### A. Rincian Kategori Pengujian Aktual

| Kategori Pengujian | File Pengujian Terkait | Jumlah Test | Status | Keterangan & Rincian Bukti |
|---|---|:---:|:---:|---|
| **Unit Tests** | `test/core/services/firebase_services_test.dart`<br>`test/features/auth/auth_repository_test.dart`<br>`test/features/household/household_entity_test.dart`<br>`test/features/household/household_repository_test.dart` | 15 | **PASS** | 15 test unit berjalan mandiri dan lulus 100% tanpa dependensi jaringan eksternal. |
| **Widget Tests** | `test/features/auth/login_screen_test.dart`<br>`test/features/household/household_setup_screen_test.dart`<br>`test/features/navigation_test.dart`<br>`test/shared/widgets/app_button_test.dart`<br>`test/shared/widgets/app_confirmation_dialog_test.dart`<br>`test/shared/widgets/app_status_chip_test.dart`<br>`test/shared/widgets/app_text_field_test.dart`<br>`test/widget_test.dart` | 45 | **PASS** | 45 test widget lulus 100% (verifikasi komponen, form input, dan navigasi shell). |
| **Auth Integration Tests** | `test/integration/firebase_auth_emulator_test.dart` | 6 | **BLOCKED / FAIL** | 6 integration test gagal (`SocketException: connection refused, port = 9099`). Penyebab: Firebase Auth Emulator belum dijalankan pada sesi ini. |
| **Firestore Integration Tests** | *(Belum dibuat — dialokasikan ke Tahap 11)* | 0 | **NOT RUN** | Test integrasi Firestore transaksi atomik dan settlement belum ditulis. |
| **Storage Integration Tests** | *(Belum dibuat — dialokasikan ke Tahap 11)* | 0 | **NOT RUN** | Test integrasi Storage upload struk dan rules belum ditulis. |
| **Full Suite (`flutter test`)** | Seluruh 13 berkas test | 66 | **60 PASS / 6 BLOCKED** | Menjalankan seluruh test menghasilkan `60 passed, 6 failed (blocked by offline emulator)`. |

### B. Status Port & Emulator Lokal

| Service / Port | Status Port | Status Layanan | Tindakan Diperlukan Sebelum Uji Integrasi |
|---|:---:|:---:|---|
| **Auth Emulator (9099)** | Closed / Unreachable | **STOPPED** | Jalankan `firebase emulators:start --only auth,firestore,storage` |
| **Firestore Emulator (8080)** | Closed / Unreachable | **STOPPED** | Otomatis aktif via command di atas |
| **Storage Emulator (9199)** | Closed / Unreachable | **STOPPED** | Otomatis aktif via command di atas |
| **Emulator UI (4000)** | Closed / Unreachable | **STOPPED** | Otomatis aktif via command di atas |
| **Android AVD (API 37)** | Disconnected | **STOPPED** | `Medium_Phone_API_37.0` siap dijalankan via `flutter emulators --launch` |

> [!CAUTION]
> **Status Keseluruhan Pengujian Integrasi:** Status saat ini adalah **BLOCKED** untuk pengujian integrasi berbasis Firebase Emulator karena proses background emulator belum diaktifkan. Pengujian integrasi otomatis akan dibuka blokirnya pada Tahap 11.

---

## 3. SPESIFIKASI DATA CONTRACT (SEBELUM SECURITY RULES)

Sesuai instruksi owner, data contract dibekukan secara eksplisit sebagai fondasi sebelum perancangan Security Rules dan kode aplikasi:

### A. Dokumen Transaksi (`households/{hid}/transactions/{txId}`)

Path: `/households/{householdId}/transactions/{transactionId}`

| Field | Tipe Data | Sifat Mutabilitas | Aturan Validasi Bisnis & Firestore |
|---|---|:---:|---|
| `id` | `String` | **IMMUTABLE** | ID unik dokumen transaksi (UUID v4 atau auto-ID Firestore). |
| `householdId` | `String` | **IMMUTABLE** | Wajib sama persis dengan `{householdId}` pada URL path. |
| `payerUid` | `String` | **IMMUTABLE** | UID anggota pembayar utama; wajib anggota sah household dan wajib terdaftar di `participants`. |
| `createdBy` | `String` | **IMMUTABLE** | UID pencatat transaksi; wajib sama persis dengan `request.auth.uid`. |
| `amountTotal` | `int` | **IMMUTABLE** | Nilai nominal total belanja dalam satuan rupiah utuh; wajib integer $> 0$. Dilarang `double`. |
| `splitMode` | `String` | **IMMUTABLE** | Mode pembagian; hanya bernilai `'equal'` (bagi rata) atau `'custom'` (pilih anggota). |
| `participants` | `List<Map<String, dynamic>>` | **IMMUTABLE** | Daftar rincian peserta: `[{ 'uid': String, 'displayName': String, 'share': int }]`. Total $\sum \text{share} == \text{amountTotal}$. |
| `participantUids` | `List<String>` | **IMMUTABLE** | Daftar UID peserta transaksi untuk indexing dan validasi keunikan (`toSet().size() == size()`). |
| `category` | `String` | **IMMUTABLE** | Kategori belanja; salah satu dari: `'Makanan'`, `'Kebersihan'`, `'Listrik dan Air'`, `'Lainnya'`. |
| `storeName` | `String?` | **IMMUTABLE** | Nama toko / tempat belanja (opsional); jika diisi, maksimal 60 karakter. |
| `receiptPath` | `String?` | **IMMUTABLE** | Jalur berkas struk di Storage (opsional): `households/{hid}/receipts/{txId}.jpg`. |
| `createdAt` | `Timestamp` | **IMMUTABLE** | Waktu pencatatan di sisi server; wajib menggunakan `request.time`. |
| `updatedAt` | `Timestamp?` | **IMMUTABLE** | Nullable; tidak digunakan pada MVP karena transaksi bersifat immutable. |

> **Aturan Mutabilitas Dokumen Transaksi:**  
> Dokumen transaksi bersifat **100% IMMUTABLE** setelah berhasil dibuat. Operasi `update` dan `delete` dikunci `allow write: if false;` pada rilis MVP.

---

### B. Objek Peserta (`Participant` dalam Array `participants`)

Struktur Map di dalam field `participants`:

| Subfield | Tipe Data | Sifat Mutabilitas | Aturan Validasi |
|---|---|:---:|---|
| `uid` | `String` | **IMMUTABLE** | UID peserta; wajib merupakan anggota aktif household terkait. |
| `displayName` | `String` | **IMMUTABLE** | Nama tampilan peserta saat transaksi dibuat (denormalisasi untuk performa render riwayat). |
| `share` | `int` | **IMMUTABLE** | Porsi tagihan peserta dalam rupiah bulat: $\ge 0$. Pada custom split, pembayar boleh share Rp 0 (`DEC-020`). |

---

### C. Dokumen Utang-Piutang (`households/{hid}/debts/{debtId}`)

Path: `/households/{householdId}/debts/{debtId}`

ID Dokumen: **Deterministik** `${transactionId}_${fromUid}` (misal: `tx_abc123_uid_dinda`). Format ini menjamin idempotensi, mencegah utang duplikat, dan memudahkan pengecekan relasi.

| Field | Tipe Data | Sifat Mutabilitas | Aturan Validasi & Otorisasi |
|---|---|:---:|---|
| `id` | `String` | **IMMUTABLE** | Format deterministik `${transactionId}_${fromUid}`. |
| `transactionId` | `String` | **IMMUTABLE** | ID transaksi induk rujukan; wajib menunjuk ke transaksi yang dibuat bersamaan dalam batch. |
| `householdId` | `String` | **IMMUTABLE** | Wajib sama persis dengan `{householdId}` pada URL path. |
| `fromUid` | `String` | **IMMUTABLE** | UID pihak yang berutang (debtor); wajib ada di `participantUids` transaksi dan `fromUid != toUid`. |
| `toUid` | `String` | **IMMUTABLE** | UID pihak penerima piutang (creditor); wajib sama persis dengan `payerUid` transaksi. |
| `amount` | `int` | **IMMUTABLE** | Nominal utang dalam rupiah utuh; wajib integer $> 0$ dan sama persis dengan share peserta terkait. |
| `status` | `String` | **MUTABLE (Terkontrol)** | Status pelunasan; hanya dapat bernilai: `'belum_bayar'`, `'menunggu_konfirmasi'`, `'lunas'`. |
| `paidMarkedAt` | `Timestamp?` | **MUTABLE (Sekali)** | Diisi waktu server `request.time` saat `fromUid` menekan "Saya Sudah Bayar" (Transisi 1). |
| `confirmedAt` | `Timestamp?` | **MUTABLE (Sekali)** | Diisi waktu server `request.time` saat `toUid` menekan "Konfirmasi Diterima" (Transisi 2). |
| `createdAt` | `Timestamp` | **IMMUTABLE** | Waktu pembuatan dokumen utang; wajib `request.time`. |
| `updatedAt` | `Timestamp?` | **MUTABLE (Terkontrol)** | Diisi `request.time` pada setiap perubahan status. |

> **Aturan Mutabilitas Dokumen Utang:**
> 1. Field finansial (`amount`, `fromUid`, `toUid`, `transactionId`, `householdId`) bersifat **IMMUTABLE** permanen.
> 2. Field `status`, `paidMarkedAt`, `confirmedAt`, dan `updatedAt` hanya dapat diubah melalui 2 transisi status sah.
> 3. Sekali dokumen mencapai status `'lunas'`, dokumen menjadi **IMMUTABLE PERMANEN** (`allow update: if false;`).
> 4. Operasi `delete` dikunci `false` selamanya (audit trail permanen).

---

### D. Berkas Struk Belanja (`households/{hid}/receipts/{fileName}`)

Path: `/households/{householdId}/receipts/{transactionId}.jpg`

| Parameter Berkas | Nilai / Format | Penegakan Aturan |
|---|---|---|
| **Format Berkas** | JPEG murni (`image/jpeg`) | Validasi `contentType.matches('image/jpeg')` pada Storage Rules. |
| **Batas Ukuran** | Maksimal 512.000 bytes (500 KB) | Validasi `request.resource.size <= 512000` pada Storage Rules. |
| **Resolusi Gambar** | Maksimal 1280 px pada sisi terpanjang | Ditegakkan melalui kompresi `Isolate.run` di client sebelum upload. |
| **Otorisasi Akses** | Anggota household bersangkutan | Validasi keanggotaan Firestore pada Storage Rules / token session. |
| **Operasi Upload** | Create once sebelum Firestore write | Dijalankan oleh client secara asinkron. |
| **Operasi Delete** | Best-effort cleanup | Hanya diizinkan bagi uploader saat batch Firestore gagal tersimpan. |

---

## 4. URUTAN TAHAPAN IMPLEMENTASI LENGKAP (12 TAHAPAN)

Urutan implementasi dirancang secara ketat mengikuti dependensi Clean Architecture:

```
[Tahap 1: Finalisasi Data Contract]
                │
                ▼
[Tahap 2: Security Rules & Access Design]
                │
                ▼
[Tahap 3: Domain Entities & Validation]
                │
                ▼
[Tahap 4: Data Models & DTO]
                │
                ▼
[Tahap 5: Repository Contract & Data Sources]
                │
        ┌───────┴───────┐
        ▼               ▼
[Tahap 6: Atomic    [Tahap 7: Receipt
 Expense & Debt]     Compression]
        │               │
        └───────┬───────┘
                ▼
[Tahap 8: Settlement Workflow Logic]
                │
                ▼
[Tahap 9: Riverpod State Management]
                │
                ▼
[Tahap 10: Flutter UI Integration]
                │
                ▼
[Tahap 11: Integration Testing (Emulator)]
                │
                ▼
[Tahap 12: Regression, Accessibility, & Docs]
```

---

### Tahap 1: Finalisasi Data Contract
- **Tujuan:** Mengunci spesifikasi field, tipe data, mutabilitas, dan relasi transaksi-debt-receipt ke dalam dokumentasi teknis dan file kontrak kode.
- **File yang Akan Dibuat:** Tidak ada (terkunci di Bagian 3 dokumen ini).
- **File yang Akan Diubah:** Tidak ada.
- **Ketergantungan:** Tidak ada (fondasi utama).
- **Langkah Implementasi:** Memverifikasi keselarasan tipe data Dart, Firestore NoSQL, dan Storage MIME type dengan PRD.
- **Acceptance Criteria:** Seluruh field transaksi, participant, debt, dan receipt memiliki tipe data, nullability, dan batasan mutabilitas yang eksplisit tanpa ambiguitas.
- **Hasil yang Diharapkan:** Spesifikasi kontrak data terkunci 100%.

---

### Tahap 2: Finalisasi Desain Akses dan Security Rules
- **Tujuan:** Menulis berkas `firestore.rules` dan `storage.rules` berdasarkan data contract yang telah dikunci.
- **File yang Akan Dibuat:** Tidak ada.
- **File yang Akan Diubah:**
  - `firestore.rules`
  - `storage.rules`
- **Ketergantungan:** Tahap 1.
- **Langkah Implementasi:**
  1. Perbarui `match /transactions/{txId}` di `firestore.rules`:
     - Otorisasi `create`: Hanya anggota (`isMember`), `createdBy == request.auth.uid`, `amountTotal > 0`, `payerUid` adalah member, `createdAt == request.time`, `participantUids.toSet().size() == participantUids.size()`.
     - `update, delete`: Dikunci `false`.
  2. Perbarui `match /debts/{debtId}` di `firestore.rules`:
     - Otorisasi `create`: Hanya anggota, `!exists(parentTx)` && `existsAfter(parentTx)` (*pencegahan late debt injection*), `fromUid != toUid`, `amount > 0`, status awal wajib `'belum_bayar'`, `createdAt == request.time`.
     - Otorisasi `update`: Hanya mendukung 2 transisi sah (`belum_bayar` $\rightarrow$ `menunggu_konfirmasi` oleh `fromUid`; `menunggu_konfirmasi` $\rightarrow$ `lunas` oleh `toUid`). Status `lunas` dikunci immutable.
     - `delete`: Dikunci `false`.
  3. Perbarui `storage.rules`:
     - Path `households/{hid}/receipts/{fileName}`: ukuran $\le 512.000$ byte, `image/jpeg`, wajib user terautentikasi dan anggota household.
- **Acceptance Criteria:**
  - Rules tervalidasi sintaks v2 secara benar.
  - Percobaan create debt di luar batch transaksi baru ditolak server.
- **Hasil yang Diharapkan:** Rules siap dievaluasi di Local Emulator pada Tahap 11.

---

### Tahap 3: Domain Entities & Validation
- **Tujuan:** Membangun entitas murni domain, enum, dan logika kalkulasi pembagian tanpa dependensi eksternal.
- **File yang Akan Dibuat:**
  - `lib/features/expenses/domain/entities/expense_entity.dart`
  - `lib/features/expenses/domain/entities/expense_participant.dart`
  - `lib/features/expenses/domain/entities/debt_entity.dart`
  - `lib/features/expenses/domain/entities/expense_category.dart`
  - `lib/features/expenses/domain/entities/split_mode.dart`
  - `lib/features/expenses/domain/usecases/calculate_split_usecase.dart`
- **File yang Akan Diubah:** Tidak ada.
- **Ketergantungan:** Tahap 1.
- **Langkah Implementasi:**
  1. Implementasikan kelas immutable `ExpenseEntity`, `DebtEntity`, dan `ExpenseParticipant`.
  2. Buat usecase `CalculateSplitUseCase`:
     - Mode Equal Split: Memastikan `payerUid` selalu menjadi peserta; $\text{base} = \text{total} \mathbin{\sim/} n$, $\text{remainder} = \text{total} - (\text{base} \times n)$; $\text{share}_{\text{payer}} = \text{base} + \text{remainder}$.
     - Mode Custom Split (`DEC-020`): Mengizinkan pembayar share Rp 0; memvalidasi $\sum \text{share} == \text{amountTotal}$; menolak share negatif; peserta share Rp 0 tidak menghasilkan debt; tidak ada self-debt.
- **Acceptance Criteria:**
  - Perhitungan equal split menghasilkan total pas $100\%$ tanpa selisih 1 rupiah.
  - Custom split pembayar share Rp 0 tidak menghasilkan debt untuk pembayar.
  - Share negatif melempar `ValidationFailure`.
- **Test Scenarios:** `test/features/expenses/domain/calculate_split_usecase_test.dart`.
- **Hasil yang Diharapkan:** Modul kalkulasi domain tervalidasi 100% lulus unit test.

---

### Tahap 4: Data Models & DTO
- **Tujuan:** Mengimplementasikan model serialisasi Firestore NoSQL dengan konversi eksplisit dan type-safety penuh.
- **File yang Akan Dibuat:**
  - `lib/features/expenses/data/models/expense_model.dart`
  - `lib/features/expenses/data/models/expense_participant_model.dart`
  - `lib/features/expenses/data/models/debt_model.dart`
- **File yang Akan Diubah:** Tidak ada.
- **Ketergantungan:** Tahap 1, Tahap 3.
- **Langkah Implementasi:**
  1. Implementasikan `ExpenseModel` dengan method `fromFirestore`, `toFirestore`, `toEntity`, dan `fromEntity`.
  2. Pastikan nominal uang rupiah dipertahankan sebagai integer (`int`).
  3. Implementasikan `DebtModel` dengan parsing status enum dan konversi aman Timestamp Firestore.
- **Acceptance Criteria:**
  - Serialisasi roundtrip (Entity $\rightarrow$ DTO $\rightarrow$ Map $\rightarrow$ DTO $\rightarrow$ Entity) identik tanpa kehilangan data.
  - Field null pada Firestore tidak menyebabkan crash aplikasi.
- **Test Scenarios:** `test/features/expenses/data/expense_model_test.dart`.
- **Hasil yang Diharapkan:** DTO siap melayani remote data source.

---

### Tahap 5: Repository Contract & Data Sources
- **Tujuan:** Mendefinisikan kontrak repositori domain dan mengimplementasikan remote data source dengan Firestore `WriteBatch`.
- **File yang Akan Dibuat:**
  - `lib/features/expenses/domain/repositories/expense_repository.dart`
  - `lib/features/expenses/data/datasources/expense_remote_data_source.dart`
  - `lib/features/expenses/data/repositories/expense_repository_impl.dart`
- **File yang Akan Diubah:**
  - `lib/core/services/firebase/firestore_service.dart` (ekspos batch getter jika perlu).
- **Ketergantungan:** Tahap 3, Tahap 4.
- **Langkah Implementasi:**
  1. Definisikan method kontrak repositori: `createExpense`, `watchExpenses`, `watchDebts`, `getExpenseById`, `settleDebt`.
  2. Implementasikan `ExpenseRemoteDataSourceImpl` yang menyusun operasi batch Firestore (1 dokumen transaksi + $k$ dokumen debts).
  3. Konversikan `FirebaseException` menjadi `ServerFailure`, `ValidationFailure`, atau `NetworkFailure`.
- **Acceptance Criteria:**
  - WriteBatch atomik berhasil menulis transaksi dan debts dalam satu roundtrip Firestore.
  - Error Firestore dipetakan secara akurat ke failure domain.
- **Test Scenarios:** `test/features/expenses/data/expense_repository_test.dart`.
- **Hasil yang Diharapkan:** Lapisan data terisolasi rapi di balik kontrak repositori.

---

### Tahap 6: Atomic Expense & Debt Creation
- **Tujuan:** Mengimplementasikan usecase orkestrasi pencatatan pengeluaran yang menggabungkan kalkulasi pembagian, ID deterministik, dan penyimpanan batch.
- **File yang Akan Dibuat:**
  - `lib/features/expenses/domain/usecases/create_expense_usecase.dart`
- **File yang Akan Diubah:** Tidak ada.
- **Ketergantungan:** Tahap 3, Tahap 5.
- **Langkah Implementasi:**
  1. Terima input transaksi, jalankan `CalculateSplitUseCase`.
  2. Bentuk ID transaksi unik `txId`.
  3. Bentuk daftar dokumen utang dengan ID deterministik `${txId}_${fromUid}` hanya untuk peserta dengan share $> 0$ di luar pembayar utama.
  4. Panggil repository untuk eksekusi batch commit atomik.
- **Acceptance Criteria:**
  - Jika ada kegagalan, tidak ada transaksi atau debt parsial yang tersimpan.
  - Tidak ada self-debt dan tidak ada debt Rp 0.
- **Test Scenarios:** `test/features/expenses/domain/create_expense_usecase_test.dart`.
- **Hasil yang Diharapkan:** Alur pencatatan transaksi teruji murni di domain layer.

---

### Tahap 7: Receipt Compression & Storage Upload
- **Tujuan:** Mengimplementasikan kompresi gambar struk di `Isolate.run` ($\le 512$ KB, maks 1280 px, JPEG) dan pengunggahan Storage sebelum commit Firestore.
- **File yang Akan Dibuat:**
  - `lib/core/utils/image_compressor.dart`
  - `test/core/utils/image_compressor_test.dart`
- **File yang Akan Diubah:**
  - `lib/features/expenses/data/repositories/expense_repository_impl.dart` (integrasi upload dan best-effort cleanup).
- **Ketergantungan:** Tahap 5.
- **Langkah Implementasi:**
  1. Buat fungsi top-level `compressReceiptImage(File file)` yang berjalan di `Isolate.run` dengan library `image`.
  2. Pada repository: unggah file terkompresi ke `households/{hid}/receipts/{txId}.jpg`.
  3. Dapatkan path struk dan masukkan ke dalam model transaksi.
  4. Jika penulisan Firestore gagal, jalankan `storageRef.delete()` (best-effort cleanup).
- **Acceptance Criteria:**
  - File hasil kompresi selalu $\le 512.000$ bytes dan format JPEG.
  - Kompresi tidak memblokir UI thread main isolate.
- **Test Scenarios:** `test/core/utils/image_compressor_test.dart`.
- **Hasil yang Diharapkan:** Penanganan struk cepat, aman, dan hemat bandwidth.

---

### Tahap 8: Settlement Workflow Logic
- **Tujuan:** Mengimplementasikan alur pelunasan dua tahap (`belum_bayar` $\rightarrow$ `menunggu_konfirmasi` $\rightarrow$ `lunas`) dengan proteksi anti self-confirmation dan penegakan server timestamp.
- **File yang Akan Dibuat:**
  - `lib/features/expenses/domain/usecases/settle_debt_usecase.dart`
- **File yang Akan Diubah:**
  - `lib/features/expenses/data/datasources/expense_remote_data_source.dart`
- **Ketergantungan:** Tahap 5.
- **Langkah Implementasi:**
  1. Buat `markDebtAsPaid(hid, debtId, currentUid)`: Hanya dapat dieksekusi jika `currentUid == debt.fromUid`. Update status ke `'menunggu_konfirmasi'` dan `paidMarkedAt = FieldValue.serverTimestamp()`.
  2. Buat `confirmDebtPaid(hid, debtId, currentUid)`: Hanya dapat dieksekusi jika `currentUid == debt.toUid`. Update status ke `'lunas'` dan `confirmedAt = FieldValue.serverTimestamp()`.
  3. Kunci status `'lunas'` agar tidak dapat diubah lagi.
- **Acceptance Criteria:**
  - Pihak berutang tidak dapat mengonfirmasi pelunasannya sendiri.
  - Pihak penerima tidak dapat mengubah status yang sudah lunas.
- **Test Scenarios:** `test/features/expenses/domain/settle_debt_usecase_test.dart`.
- **Hasil yang Diharapkan:** Alur settlement 2 tahap teruji dan anti-manipulasi.

---

### Tahap 9: Riverpod State Management
- **Tujuan:** Membangun viewmodel reaktif untuk mengelola form transaksi, stream riwayat, dan kalkulasi saldo dinamis.
- **File yang Akan Dibuat:**
  - `lib/features/expenses/presentation/providers/expense_provider.dart`
  - `lib/features/expenses/presentation/providers/expense_form_state.dart`
- **File yang Akan Diubah:** Tidak ada.
- **Ketergantungan:** Tahap 6, Tahap 7, Tahap 8.
- **Langkah Implementasi:**
  1. Buat `expensesStreamProvider(hid)` dan `debtsStreamProvider(hid)`.
  2. Buat `userBalanceProvider`: Menghitung total utang, total piutang, dan saldo bersih secara reaktif dari stream debts aktif (`status != 'lunas'`).
  3. Buat `ExpenseFormNotifier` (`AsyncNotifier<void>`): Validasi input form, pemulihan draf, kompresi struk, dan eksekusi usecase create.
- **Acceptance Criteria:**
  - Saldo di UI berubah secara otomatis saat ada konfirmasi pelunasan tanpa refresh manual.
- **Test Scenarios:** `test/features/expenses/presentation/expense_provider_test.dart`.
- **Hasil yang Diharapkan:** State management siap melayani seluruh widget UI.

---

### Tahap 10: Flutter UI Integration
- **Tujuan:** Menyempurnakan form Catat Pengeluaran (`NewExpenseScreen`), membangun Detail Transaksi (`ExpenseDetailScreen`), dan menghubungkan data riil ke Beranda (`HomeScreen`) dan Laporan (`ReportsScreen`).
- **File yang Akan Dibuat:**
  - `lib/features/expenses/presentation/screens/expense_detail_screen.dart`
  - `lib/features/expenses/presentation/widgets/split_participant_tile.dart`
  - `lib/features/expenses/presentation/widgets/settlement_action_card.dart`
  - `lib/features/expenses/presentation/widgets/receipt_view_dialog.dart`
  - `lib/core/utils/currency_formatter.dart`
- **File yang Akan Diubah:**
  - `lib/app/router/route_constants.dart` (daftarkan `expenseDetail`)
  - `lib/app/router/app_router.dart` (daftarkan GoRoute `/transaksi/:id`)
  - `lib/features/expenses/presentation/screens/new_expense_screen.dart` (form interaktif riil)
  - `lib/features/expenses/presentation/screens/home_screen.dart` (saldo dinamis & riwayat)
  - `lib/features/reports/presentation/screens/reports_screen.dart` (riwayat transaksi berfilter)
- **Ketergantungan:** Tahap 9.
- **Langkah Implementasi:**
  1. Hubungkan `NewExpenseScreen` dengan daftar anggota riil, pemilih foto struk, toggle split mode, dan validasi form.
  2. Bangun `ExpenseDetailScreen` menampilkan rincian share, thumbnail struk, dan tombol aksi pelunasan 2-langkah.
  3. Hubungkan kartu saldo di `HomeScreen` ke `userBalanceProvider`.
  4. Hubungkan daftar riwayat di `ReportsScreen` dengan filter kategori dan status.
- **Acceptance Criteria:**
  - Touch target seluruh tombol dan chip $\ge 48 \times 48$ dp.
  - Teks dan layout mendukung font scaling hingga 200% tanpa clipping (`DEC-009`).
- **Test Scenarios:** `test/features/expenses/presentation/new_expense_screen_test.dart`.
- **Hasil yang Diharapkan:** UI interaktif, bersih (*Clean Flat Crisp Slate*), dan ramah aksesibilitas.

---

### Tahap 11: Integration Testing dengan Firebase Emulator Suite
- **Tujuan:** Menjalankan verifikasi end-to-end otomatis terhadap Firebase Emulator Suite lokal (Auth: 9099, Firestore: 8080, Storage: 9199).
- **File yang Akan Dibuat:**
  - `test/integration/expense_firestore_emulator_test.dart`
  - `test/integration/receipt_storage_emulator_test.dart`
- **File yang Akan Diubah:** Tidak ada.
- **Ketergantungan:** Tahap 2 s.d. Tahap 10.
- **Langkah Implementasi:**
  1. Jalankan emulator lokal: `firebase emulators:start --only auth,firestore,storage`.
  2. Eksekusi skenario uji transaksi atomik, custom split pembayar share 0, pelunasan 2 tahap, dan proteksi Security Rules.
  3. Eksekusi skenario uji unggah struk JPEG $\le 512$ KB dan penolakan file terlarang pada Storage Emulator.
- **Acceptance Criteria:**
  - Seluruh integration test skenario positif dan negatif berstatus **PASS** pada Local Emulator.
- **Test Scenarios:** Seluruh skenario pada Test Matrix Bagian 6.
- **Hasil yang Diharapkan:** Verifikasi empiris backend lokal tanpa biaya cloud (`DEC-010`).

---

### Tahap 12: Regression Testing, Accessibility Review, & Dokumentasi Final
- **Tujuan:** Memastikan tidak ada regresi pada fitur auth dan household yang sudah ada, menjalankan uji lint/format menyeluruh, memverifikasi aksesibilitas, dan menyusun laporan final implementasi.
- **File yang Akan Dibuat:**
  - `docs/reports/TASK_3_3_EXPENSE_MANAGEMENT_REPORT.md`
- **File yang Akan Diubah:**
  - `README.md` (opsional: petunjuk pengujian fitur expense).
- **Ketergantungan:** Tahap 1 s.d. Tahap 11.
- **Langkah Implementasi:**
  1. Jalankan `dart format .` di seluruh codebase.
  2. Jalankan `flutter analyze` dan pastikan **0 issues**.
  3. Jalankan seluruh suite `flutter test` (unit, widget, integration).
  4. Lakukan verifikasi aksesibilitas (kontras 4.5:1, target sentuh 48dp, label `Semantics`, skala font 200%).
  5. Tulis laporan komprehensif di `docs/reports/TASK_3_3_EXPENSE_MANAGEMENT_REPORT.md`.
- **Acceptance Criteria:**
  - Seluruh test lulus 100%.
  - `flutter analyze` bersih tanpa warning atau error.
  - Dokumentasi final mencatat seluruh file yang diubah dan bukti eksekusi pengujian.
- **Hasil yang Diharapkan:** Task 3.3 selesai secara paripurna sesuai Definition of Done `AGENTS.md`.

---

## 5. DESAIN KEAMANAN CRUD (FIRESTORE & STORAGE RULES)

### A. Matriks Otorisasi CRUD

| Entitas | Operasi | Otorisasi Rules (Server) | Otorisasi / Validasi Domain (Client) | Status Mutabilitas |
|---|---|---|---|:---:|
| **Transaction** | **Create** | `isMember(hid)` && `createdBy == auth.uid` && `amountTotal > 0` && `payerUid in members` && `createdAt == request.time` && `participantUids.toSet().size() == size()` | Cek $\sum \text{share} == \text{amountTotal}$, cek payer tercantum di participants, cek kategori & toko | **ALLOWED ONCE** |
| | **Read** | `isMember(hid)` (seluruh anggota rumah) | Filter dan sorting riwayat transaksi | **ALLOWED** |
| | **Update** | `false` | Ditolak keras di Domain Layer | **FORBIDDEN (IMMUTABLE)** |
| | **Delete** | `false` | Ditolak keras di Domain Layer | **FORBIDDEN (IMMUTABLE)** |
| **Debt** | **Create** | `isMember(hid)` && `!exists(parentTx)` && `existsAfter(parentTx)` && `fromUid != toUid` && `amount > 0` && `status == 'belum_bayar'` && `createdAt == request.time` | ID deterministik `${txId}_${fromUid}`, nominal cocok dengan share peserta, abaikan share Rp 0 | **ALLOWED ONCE (BATCH ONLY)** |
| | **Read** | `isMember(hid)` (seluruh anggota rumah) | Agregasi saldo dinamis per user | **ALLOWED** |
| | **Update** | **Transisi 1:** `auth.uid == fromUid` && `status == 'menunggu_konfirmasi'` && `paidMarkedAt == request.time`<br>**Transisi 2:** `auth.uid == toUid` && `status == 'lunas'` && `confirmedAt == request.time` | Validasi status awal sebelum memanggil repository | **CONTROLLED (2 TRANSITIONS ONLY)** |
| | **Delete** | `false` | Ditolak keras di Domain Layer | **FORBIDDEN (IMMUTABLE)** |
| **Receipt** | **Create** | `auth != null` && `isMember(hid)` && `size <= 512000` && `contentType == 'image/jpeg'` | Kompresi `Isolate.run` $\le 512$ KB, maks 1280 px sebelum upload | **ALLOWED ONCE** |
| | **Read** | `auth != null` && `isMember(hid)` | Pratinjau gambar di aplikasi | **ALLOWED** |
| | **Update** | `false` | Tidak ada fitur timpa struk | **FORBIDDEN** |
| | **Delete** | `auth != null` && `isMember(hid)` (hanya saat best-effort cleanup) | Pembersihan otomatis saat batch Firestore gagal | **BEST-EFFORT ONLY** |

---

### B. Batasan Rules vs Domain Layer & Batasan Atomisitas

1. **Hal yang Dapat Ditegakkan Secara Mutlak oleh Security Rules:**
   - Otorisasi keanggotaan household (`isMember`).
   - Integritas pelaku penulisan (`createdBy == request.auth.uid`).
   - Validasi nilai skalar dasar (`amountTotal > 0`, `amount > 0`, `status` awal `'belum_bayar'`).
   - Keunikan UID peserta pada array (`participantUids.toSet().size() == participantUids.size()`).
   - Pencegahan late debt injection (`!exists(parentTx) && existsAfter(parentTx)`).
   - Pencegahan self-debt (`fromUid != toUid`).
   - Otorisasi settlement dua tahap (hanya debtor untuk Transisi 1, hanya creditor untuk Transisi 2, anti self-confirmation).
   - Integritas timestamp server (`request.time`).
   - Batas ukuran file struk ($\le 512.000$ byte) dan format MIME (`image/jpeg`).

2. **Hal yang HANYA Dapat Ditegakkan oleh Domain Layer Aplikasi:**
   - Persamaan matematis dinamis: $\sum \text{share}_i == \text{amountTotal}$.
   - Pencocokan nominal setiap dokumen debt terhadap nilai share peserta yang bersangkutan di dalam array transaksi.
   - Kepastian bahwa seluruh peserta bershare $> 0$ dibuatkan dokumen debt secara lengkap tanpa ada yang tertinggal (*omission*).
   - Pengabaian peserta dengan share Rp 0 agar tidak dibuatkan dokumen debt.

3. **Risiko Residual Modified Client (Diterima Resmi pada `DEC-019`):**
   - Pengguna dengan APK modifikasi secara teknis dapat memotong validasi Domain Layer untuk membuat batch dengan nilai debt yang tidak cocok atau menghilangkan debt tertentu.
   - **Mitigasi:** Transparansi visual penuh pada UI Beranda dan Laporan di mana rincian transaksi induk dan daftar peserta dapat diaudit bersama oleh seluruh anggota kos (kontrol sosial).
   - **Pasca-MVP:** Migrasi ke Server-Authoritative Cloud Functions setelah aktivasi paket Blaze disetujui (`DEC-010`).

4. **Batasan Atomisitas Firestore & Storage (Risiko Orphan File):**
   - Cloud Firestore dan Firebase Storage adalah dua layanan cloud terpisah tanpa protokol *two-phase commit* (2PC) atomik di sisi client. **Keduanya TIDAK berada dalam satu transaksi atomik bersama.**
   - Jika aplikasi mengalami force-close atau baterai mati tepat setelah upload struk berhasil tetapi sebelum batch Firestore selesai dikirimkan, berkas gambar akan tertinggal sebagai *orphan* di Storage.
   - **Mitigasi:** Client menerapkan *best-effort cleanup* (`storageRef.delete()`) saat menangkap exception penulisan Firestore. Background garbage collection dapat diterapkan pada fase pasca-MVP.

---

## 6. TEST MATRIX LENGKAP TASK 3.3 (DENGAN PEMISAHAN DOMAIN VS RULES)

Test matrix mencakup seluruh skenario positif, batas, dan 16 skenario negatif wajib:

| ID Test | Skenario Pengujian | Input / Kondisi | Penegak Validasi Utama | Ekspektasi Hasil | Level Pengujian |
|---|---|---|:---:|---|:---:|
| **TC-EXP-01** | Equal split jumlah peserta ganjil | Total Rp 100.000, 3 peserta (A pembayar, B, C) | **Domain Layer** | A menanggung Rp 33.334 (base + selisih 1), B & C masing-masing Rp 33.333 | Unit Test |
| **TC-EXP-02** | Equal split jumlah peserta genap | Total Rp 100.000, 4 peserta (A pembayar, B, C, D) | **Domain Layer** | Seluruh peserta menanggung tepat Rp 25.000 | Unit Test |
| **TC-EXP-03** | Custom split valid biasa | Total Rp 150.000, A Rp 50.000, B Rp 40.000, C Rp 60.000 | **Domain Layer** | Total share 150.000, valid, terbentuk 2 debt (B & C ke A) | Unit Test |
| **TC-EXP-04** | Custom split pembayar share Rp 0 (`DEC-020`) | Total Rp 150.000, A (pembayar) Rp 0, B Rp 75.000, C Rp 75.000 | **Domain Layer** | A tercantum di participants, terbentuk 2 debt (B ke A 75rb, C ke A 75rb), tidak ada debt untuk A | Unit Test |
| **TC-EXP-NEG-01** | Payer tidak tercantum sebagai peserta | `payerUid: 'A'`, `participants: [B, C]` | **Domain Layer** | Ditolak oleh Domain Validation (`ValidationFailure: Payer wajib ada di participants`) | Unit Test |
| **TC-EXP-NEG-02** | Payer bukan anggota household | `payerUid` user luar household | **Security Rules** | Ditolak oleh Security Rules (`permission-denied`) | Integration Test |
| **TC-EXP-NEG-03** | Peserta bukan anggota household | UID peserta asing tidak ada di `members` | **Security Rules** | Ditolak oleh Security Rules (`permission-denied`) | Integration Test |
| **TC-EXP-NEG-04** | Nominal transaksi 0 | `amountTotal: 0` | **Domain & Rules** | Form menolak simpan; Rules menolak `amountTotal > 0` | Unit & Integration |
| **TC-EXP-NEG-05** | Nominal transaksi negatif | `amountTotal: -50000` | **Domain & Rules** | Ditolak di Domain Layer dan Rules (`amountTotal > 0`) | Unit & Integration |
| **TC-EXP-NEG-06** | Share peserta bernilai negatif | Share salah satu peserta: `-Rp 20.000` | **Domain Layer** | Ditolak oleh Domain Validation (`ValidationFailure: Share tidak boleh negatif`) | Unit Test |
| **TC-EXP-NEG-07** | Total share tidak cocok dengan total transaksi | Total Rp 100.000, akumulasi share Rp 90.000 | **Domain Layer** | Ditolak oleh Domain Validation ("Total pembagian harus sama dengan total transaksi") | Unit Test / Widget |
| **TC-EXP-NEG-08** | Duplikasi participant UID pada list transaksi | List peserta: `[{uid: 'B', 50rb}, {uid: 'B', 50rb}]` | **Security Rules** | Ditolak oleh Security Rules (`toSet().size() == size()`) | Integration Test |
| **TC-DBT-01** | Debt terbentuk untuk peserta share positif | Transaksi equal split 3 orang | **Domain Layer** | Terbentuk tepat 2 dokumen debt di subkoleksi `debts` | Integration Test |
| **TC-DBT-NEG-01** | Debt nominal tidak cocok dengan share | Share B = Rp 50.000, tetapi debt disuntik Rp 70.000 | **Domain Layer** | Ditolak di Domain Layer sebelum batch commit (Residual Risk pada modified client) | Unit Test |
| **TC-DBT-NEG-02** | Debt dibuat untuk peserta dengan share Rp 0 | Mencoba generate dokumen debt untuk peserta share Rp 0 | **Domain & Rules** | Domain melewatkan share 0; Rules menolak debt dengan `amount <= 0` | Unit & Integration |
| **TC-DBT-NEG-03** | Percobaan membuat self-debt | Mencoba create debt `fromUid == toUid` | **Security Rules** | Ditolak oleh Security Rules (`fromUid != toUid`) | Integration Test |
| **TC-DBT-NEG-04** | Debt pada transaksi lama (Late Debt Injection) | Mencoba create debt terpisah pada transaksi yang sudah ada | **Security Rules** | Ditolak oleh Security Rules (`!exists(parentTx)` check) | Integration Test |
| **TC-DBT-NEG-05** | Perubahan payer setelah transaksi dibuat | Client mencoba mengubah `payerUid` via update transaksi | **Security Rules** | Ditolak oleh Security Rules (`allow update: if false`) | Integration Test |
| **TC-DBT-NEG-06** | Modifikasi nominal debt secara langsung | Client mencoba mengubah `amount` pada dokumen debt | **Security Rules** | Ditolak oleh Security Rules (hanya field status yang mutable via transisi sah) | Integration Test |
| **TC-DBT-NEG-07** | Perubahan debt setelah lunas | Mencoba mengubah field apa pun pada debt `lunas` | **Security Rules** | Ditolak oleh Security Rules (status lunas terkunci immutable) | Integration Test |
| **TC-SET-01** | Debtor menandai sudah bayar (Tahap 1) | Debtor (`fromUid`), status `belum_bayar` | **Security Rules** | Status berubah ke `menunggu_konfirmasi`, `paidMarkedAt` waktu server | Integration Test |
| **TC-SET-NEG-01** | Debtor mencoba konfirmasi lunas sendiri | Debtor (`fromUid`), status `menunggu_konfirmasi` | **Security Rules** | Ditolak oleh Security Rules (`permission-denied` — anti self-confirmation) | Integration Test |
| **TC-SET-02** | Creditor konfirmasi pelunasan (Tahap 2) | Creditor (`toUid`), status `menunggu_konfirmasi` | **Security Rules** | Status berubah ke `lunas`, `confirmedAt` waktu server, saldo terupdate | Integration Test |
| **TC-SET-NEG-02** | Pencegahan konfirmasi ganda (Idempotensi) | Creditor menekan konfirmasi pada status `lunas` | **Security Rules** | Ditolak oleh Security Rules (status sudah lunas, tidak dapat diubah) | Integration Test |
| **TC-SET-NEG-03** | Transisi status ilegal / rollback | Mencoba rollback dari `menunggu_konfirmasi` ke `belum_bayar` | **Security Rules** | Ditolak oleh Security Rules (hanya alur 2 tahap sah yang diizinkan) | Integration Test |
| **TC-RCP-01** | Kompresi dan unggah struk JPEG valid | File gambar kamera 3.5 MB | **Domain (Isolate)** | Terkompresi menjadi $\le 512.000$ bytes, dimensi maks 1280 px, upload sukses | Unit / Integration |
| **TC-RCP-NEG-01** | Upload file melebihi 512.000 bytes | File gambar 600 KB tanpa kompresi | **Storage Rules** | Ditolak oleh Storage Rules (`resource.size <= 512000`) | Integration Test |
| **TC-RCP-NEG-02** | Upload receipt dengan MIME palsu | File PDF/PNG yang diubah ekstensi menjadi `.jpg` | **Storage Rules** | Ditolak oleh Storage Rules (`contentType.matches('image/jpeg')`) | Integration Test |
| **TC-RCP-NEG-03** | Akses receipt lintas household | User Rumah A membaca/menulis struk Rumah B | **Storage Rules** | Ditolak oleh Storage Rules (`permission-denied`) | Integration Test |
| **TC-RCP-02** | Best-effort cleanup saat Firestore gagal | Upload struk sukses, tetapi batch Firestore gagal | **Domain Layer** | Client memanggil `storageRef.delete()`, status tercatat di log | Unit / Integration |
| **TC-SEC-NEG-01** | Akses lintas household pada Firestore | Anggota Rumah A membaca `transactions` Rumah B | **Security Rules** | Ditolak oleh Security Rules (`permission-denied`) | Integration Test |
| **TC-SEC-NEG-02** | Akses pengguna unauthenticated | Request baca/tulis tanpa login | **Security Rules** | Ditolak oleh Security Rules (`permission-denied`) | Integration Test |

---

## 7. KRITERIA PENERIMAAN KESELURUHAN (ACCEPTANCE CRITERIA)

1. **Integritas Transaksi:** Seluruh pembagian pengeluaran (baik equal split maupun custom split) memiliki total share yang sama persis $100\%$ dengan `amountTotal`.
2. **Kepatuhan OPN-019 (`DEC-020`):** Pembayar utama boleh memiliki share Rp 0 pada custom split, tetap tercantum sebagai peserta, sisa pembulatan equal split diberikan ke pembayar, dan peserta share Rp 0 tidak dibuatkan dokumen debt.
3. **Pencatatan Atomik (`DEC-019`):** Pembuatan transaksi induk dan seluruh dokumen utang anak tersimpan secara bersamaan via Firestore `WriteBatch`. Kegagalan salah satu dokumen membatalkan seluruh operasi.
4. **Idempotensi Utang:** Setiap dokumen utang menggunakan format ID deterministik `${txId}_${fromUid}` untuk mencegah duplikasi.
5. **Settlement Dua Langkah (`DEC-007`):** Hanya mendukung alur `belum_bayar` $\rightarrow$ `menunggu_konfirmasi` $\rightarrow$ `lunas`. Pihak berutang dilarang mengonfirmasi penerimaan sendiri.
6. **Kalkulasi Saldo Dinamis:** Saldo utang-piutang pada Beranda dihitung secara realtime dari stream dokumen utang aktif (`status != 'lunas'`), bukan dari saldo statis yang rentan desinkronisasi.
7. **Kompresi Struk Aman:** Foto struk dikompresi di latar belakang (`Isolate.run`) hingga $\le 512.000$ byte dengan resolusi sisi terpanjang maksimal 1280 px tanpa memblokir antarmuka pengguna.
8. **Isolasi Storage & Data:** Seluruh berkas struk dan data transaksi terisolasi ketat per rumah kontrakan (`households/{hid}`).
9. **Kualitas Kode & Pengujian:** Seluruh unit test, widget test, dan integration test berstatus **PASS** (100%), `flutter analyze` bersih (0 issues), dan kode terformat rapi dengan `dart format .`.
10. **Aksesibilitas UI:** Seluruh elemen interaktif memiliki touch target $\ge 48 \times 48$ dp, kontras warna $\ge 4.5:1$, label semantik deskriptif, dan mendukung pembesaran font sistem hingga 200% tanpa clipping (`DEC-009`).

---

## 8. DAFTAR FILE LENGKAP YANG AKAN DIBUAT DAN DIUBAH

### A. Berkas Baru yang Akan Dibuat (23 Berkas Sumber & Laporan):
1. `lib/features/expenses/domain/entities/expense_entity.dart`
2. `lib/features/expenses/domain/entities/expense_participant.dart`
3. `lib/features/expenses/domain/entities/debt_entity.dart`
4. `lib/features/expenses/domain/entities/expense_category.dart`
5. `lib/features/expenses/domain/entities/split_mode.dart`
6. `lib/features/expenses/domain/repositories/expense_repository.dart`
7. `lib/features/expenses/domain/usecases/calculate_split_usecase.dart`
8. `lib/features/expenses/domain/usecases/create_expense_usecase.dart`
9. `lib/features/expenses/domain/usecases/settle_debt_usecase.dart`
10. `lib/features/expenses/data/models/expense_model.dart`
11. `lib/features/expenses/data/models/expense_participant_model.dart`
12. `lib/features/expenses/data/models/debt_model.dart`
13. `lib/features/expenses/data/datasources/expense_remote_data_source.dart`
14. `lib/features/expenses/data/repositories/expense_repository_impl.dart`
15. `lib/features/expenses/presentation/providers/expense_provider.dart`
16. `lib/features/expenses/presentation/providers/expense_form_state.dart`
17. `lib/features/expenses/presentation/screens/expense_detail_screen.dart`
18. `lib/features/expenses/presentation/widgets/split_participant_tile.dart`
19. `lib/features/expenses/presentation/widgets/settlement_action_card.dart`
20. `lib/features/expenses/presentation/widgets/receipt_view_dialog.dart`
21. `lib/core/utils/image_compressor.dart`
22. `lib/core/utils/currency_formatter.dart`
23. `docs/reports/TASK_3_3_EXPENSE_MANAGEMENT_REPORT.md` (laporan hasil akhir)

### B. Berkas Pengujian Baru yang Akan Dibuat (8 Berkas Test):
24. `test/features/expenses/domain/calculate_split_usecase_test.dart`
25. `test/features/expenses/domain/create_expense_usecase_test.dart`
26. `test/features/expenses/data/expense_model_test.dart`
27. `test/features/expenses/data/expense_repository_test.dart`
28. `test/features/expenses/presentation/expense_provider_test.dart`
29. `test/features/expenses/presentation/new_expense_screen_test.dart`
30. `test/core/utils/image_compressor_test.dart`
31. `test/integration/expense_firestore_emulator_test.dart`

### C. Berkas Eksisting yang Akan Diubah (7 Berkas):
1. `firestore.rules`: Menambahkan rules `transactions/{txId}` dan `debts/{debtId}` untuk atomic write dan 2-stage settlement.
2. `storage.rules`: Memperketat otorisasi struk belanja keanggotaan household.
3. `lib/app/router/route_constants.dart`: Menambahkan konstanta `expenseDetail`.
4. `lib/app/router/app_router.dart`: Mendaftarkan GoRoute `/transaksi/:id`.
5. `lib/features/expenses/presentation/screens/home_screen.dart`: Mengganti mock saldo & transaksi dengan Riverpod stream.
6. `lib/features/expenses/presentation/screens/new_expense_screen.dart`: Menghubungkan form input dengan Riverpod notifier & image picker.
7. `lib/features/reports/presentation/screens/reports_screen.dart`: Menghubungkan data riil transaksi dan filter kategori/status.

---

## 9. ESTIMASI KOMPLEKSITAS RELATIF SETIAP TAHAPAN

| Tahapan Pengerjaan | Estimasi Kompleksitas | Bobot Relatif (%) | Fokus Utama |
|---|:---:|:---:|---|
| **Tahap 1:** Finalisasi Data Contract | Rendah | 5% | Penguncian skema field, tipe data, mutabilitas |
| **Tahap 2:** Security Rules & Access Design | Sedang | 8% | Sintaks Rules v2, `existsAfter`, timestamp validation |
| **Tahap 3:** Domain Entities & Validation | Sedang | 10% | Formula equal split, custom split OPN-019, zero-share |
| **Tahap 4:** Data Models & DTO | Rendah | 7% | Serialisasi Firestore defensif, type-safety integer |
| **Tahap 5:** Repository Contract & Data Sources | Tinggi | 12% | WriteBatch atomik, error handling, mapping Failure |
| **Tahap 6:** Atomic Expense & Debt Creation | Sedang | 10% | Orkestrasi usecase, ID deterministik, integrasi domain |
| **Tahap 7:** Receipt Compression & Upload | Tinggi | 12% | `Isolate.run`, decode/encode JPEG, best-effort cleanup |
| **Tahap 8:** Settlement Workflow Logic | Sedang | 8% | Validasi otorisasi 2-tahap, anti self-confirmation |
| **Tahap 9:** Riverpod State Management | Tinggi | 10% | Dynamic balance stream, form notifier, autoDispose |
| **Tahap 10:** Flutter UI Integration | Tinggi | 10% | Form interaktif, responsive layout, touch target 48dp |
| **Tahap 11:** Integration Testing (Emulator) | Tinggi | 5% | End-to-end integration test pada Emulator lokal |
| **Tahap 12:** Regression Testing & Docs | Rendah | 3% | `flutter analyze`, `dart format`, laporan final |
| **TOTAL** | — | **100%** | — |

---

## 10. URUTAN REKOMENDASI PENGERJAAN (4 GELOMBANG)

1. **Gelombang 1 — Fondasi Kontrak, Keamanan, & Domain (Tahap 1, 2, 3, 4, 5):**
   - Mengunci data contract dan mengonfigurasi Security Rules.
   - Menyelesaikan entitas, model DTO, usecase kalkulasi pembagian, dan repositori data source.
   - Verifikasi melalui unit test murni domain dan model.
2. **Gelombang 2 — Logika Transaksi, Struk, & Settlement (Tahap 6, 7, 8):**
   - Menyelesaikan usecase pencatatan atomik dan pelunasan 2 langkah.
   - Menyelesaikan modul kompresi struk di Isolate dan alur unggah Storage.
   - Verifikasi melalui unit test usecase dan kompresor.
3. **Gelombang 3 — State Management & Integrasi UI (Tahap 9, 10):**
   - Membangun Riverpod providers (stream transaksi, utang, saldo dinamis).
   - Membangun UI Catat Pengeluaran (`NewExpenseScreen`), Detail Transaksi (`ExpenseDetailScreen`), dan menghubungkan Beranda serta Laporan.
   - Verifikasi melalui widget test dan accessibility review.
4. **Gelombang 4 — Pengujian Integrasi, Regresi, & Dokumentasi (Tahap 11, 12):**
   - Menjalankan suite pengujian integrasi lengkap terhadap Firebase Emulator Suite lokal.
   - Menjalankan static analysis dan regression test seluruh aplikasi.
   - Menyusun laporan final implementasi.

---

## 11. HAL YANG MEMERLUKAN KEPUTUSAN / PERSETUJUAN PEMILIK PROYEK

Seluruh keputusan teknis inti (`DEC-019` Client Atomic Write dan `DEC-020` Resolusi OPN-019 Opsi A) telah tuntas disetujui.

Satu-satunya hal yang dibutuhkan saat ini adalah:
> **PEMBERIAN PERSETUJUAN RESMI IMPLEMENTASI (IMPLEMENTATION APPROVAL):**  
> Pemilik proyek diminta memberikan instruksi persetujuan tertulis eksplisit untuk mengizinkan coding agent keluar dari mode *Planning Only* dan memulai eksekusi penulisan kode Tahap 1 hingga Tahap 12.

---

## 12. PERNYATAAN KESELAMATAN & STATUS BELUM ADA IMPLEMENTASI

Coding agent menyatakan dengan tegas:
- **BELUM ADA KODE YANG DIUBAH ATAU DITULIS.**
- Berkas `firestore.rules`, `storage.rules`, dan seluruh kode di `lib/` serta `test/` tetap berada pada kondisi awal yang utuh.
- Tidak ada dependensi baru yang ditambahkan ke `pubspec.yaml`.
- Tidak ada konfigurasi cloud atau Firebase Blaze yang diaktifkan.
- Tidak ada perintah git commit atau push yang dijalankan.

---

## 13. STOP CONDITION

Sesuai instruksi mutlak Task 3.3-P7-R:
**CODING AGENT BERHENTI DI SINI.**  
Coding agent menunggu peninjauan dan persetujuan implementasi resmi dari Pemilik Proyek sebelum memulai pengerjaan kode.
