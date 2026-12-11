# LAPORAN REMEDIASI PERENCANAAN IMPLEMENTASI (TASK 3.3-P7-R)

**Proyek:** UrunanAja (`com.urunanaja.app`)  
**Task:** 3.3 — Expense Management (P0 — Core Feature)  
**Dokumen Laporan:** `docs/reports/TASK_3_3_P7R_REMEDIATION_REPORT.md`  
**Referensi Rencana:** `docs/reports/TASK_3_3_P7_IMPLEMENTATION_PLAN.md`  
**Tanggal:** 17 November 2026  
**Status:** **REMEDIATION COMPLETED — PLANNING ONLY — STRICTLY NO IMPLEMENTATION**  
**Agent:** Antigravity  

---

## 1. TEMUAN AUDIT YANG DIPERBAIKI

Berdasarkan hasil audit pemilik proyek (owner) terhadap draf laporan Task 3.3-P7 sebelumnya, coding agent telah mengidentifikasi dan memperbaiki 6 temuan audit kunci:

1. **Klarifikasi Hasil Test Baseline:**
   - *Temuan Sebelumnya:* Pelaporan `flutter test: PASS` dinilai ambigu karena menyamarkan 6 integration test yang gagal/blocked akibat Auth Emulator yang offline.
   - *Perbaikan P7-R:* Hasil test dipisahkan secara tegas ke dalam kategori: Unit Tests (15 PASS), Widget Tests (45 PASS), Auth Integration Tests (6 BLOCKED/FAIL), Firestore Integration Tests (NOT RUN), dan Storage Integration Tests (NOT RUN). Total eksekusi `flutter test`: 60 PASS, 6 BLOCKED.
2. **Penetapan Data Contract Sebelum Security Rules:**
   - *Temuan Sebelumnya:* Rancangan Security Rules ditulis sebelum spesifikasi data contract selesai dibekukan.
   - *Perbaikan P7-R:* Ditambahkan Bagian 3 khusus yang merinci Data Contract secara lengkap untuk dokumen `transactions`, objek `participants`, dokumen `debts`, dan berkas `receipts`, mencakup tipe data, aturan mutabilitas, dan ID deterministik sebelum tahapan Security Rules.
3. **Penyelarasan Urutan 12 Tahapan Implementasi:**
   - *Temuan Sebelumnya:* Urutan tahapan belum sepenuhnya mencerminkan pembekuan data contract sebelum Security Rules.
   - *Perbaikan P7-R:* Urutan 12 tahapan diselaraskan secara ketat: Tahap 1 (Finalisasi Data Contract) $\rightarrow$ Tahap 2 (Security Rules & Access Design) $\rightarrow$ Tahap 3 s.d. Tahap 12.
4. **Pemisahan Validasi Domain Layer (Client) vs Security Rules (Server):**
   - *Temuan Sebelumnya:* Pada beberapa acceptance criteria dan test matrix, batas tanggung jawab validasi client dan server belum dipisahkan secara eksplisit.
   - *Perbaikan P7-R:* Test matrix dan matriks otorisasi CRUD kini secara eksplisit membedakan apa yang diverifikasi oleh Domain Layer dan apa yang ditegakkan oleh Security Rules. Tidak ada klaim bahwa validasi client membuktikan keamanan server.
5. **Kelengkapan 16 Skenario Negatif Wajib:**
   - *Temuan Sebelumnya:* Skenario pengujian negatif seperti payer tidak ada di participants, debt nominal mismatch, share Rp 0 debt attempt, dan fake MIME belum tercantum secara eksplisit di tabel test matrix.
   - *Perbaikan P7-R:* Seluruh 16 skenario pengujian negatif telah ditambahkan ke dalam Test Matrix lengkap di Bagian 6.
6. **Penegasan Batasan Atomisitas Firestore & Storage:**
   - *Temuan Sebelumnya:* Narasi commit struk dan transaksi dapat disalahartikan sebagai transaksi 2PC atomik bersama.
   - *Perbaikan P7-R:* Ditegaskan secara transparan bahwa Firestore dan Storage adalah dua layanan terpisah tanpa transaksi atomik bersama; risiko orphan receipt diatasi melalui mekanisme *best-effort cleanup*.

---

## 2. HASIL TEST BASELINE YANG TELAH DIKLARIFIKASI

Audit empiris terhadap suite pengujian pada 17 November 2026:

```bash
flutter test test/core test/features test/shared test/widget_test.dart
# Hasil: 00:25 +60: All tests passed! (100% PASS)

flutter test test/integration/firebase_auth_emulator_test.dart
# Hasil: 00:02 +0 -6: SocketException: connection refused (port 9099 STOPPED)
```

### Rekapitulasi Status Pengujian Aktual

| Kategori Pengujian | File Pengujian | Dijalankan | PASS | FAIL / BLOCKED | Keterangan Faktual |
|---|---|:---:|:---:|:---:|---|
| **Unit Tests** | Service, Auth Repo, Household Entity/Repo | 15 | **15** | 0 | Lulus 100% tanpa dependensi jaringan. |
| **Widget Tests** | Login, Household Setup, Navigation Shell, Shared | 45 | **45** | 0 | Lulus 100% merender antarmuka dan komponen M3. |
| **Auth Integration Tests** | `firebase_auth_emulator_test.dart` | 6 | 0 | **6 (BLOCKED)** | Port 9099 offline karena emulator belum dinyalakan. |
| **Firestore Integration** | *(Akan dibuat pada Tahap 11)* | 0 | 0 | 0 | **NOT RUN** (belum ada kode pengujian). |
| **Storage Integration** | *(Akan dibuat pada Tahap 11)* | 0 | 0 | 0 | **NOT RUN** (belum ada kode pengujian). |
| **Full Suite (`flutter test`)** | 13 berkas test | 66 | **60** | **6 (BLOCKED)** | Status: 60 PASS, 6 BLOCKED oleh emulator offline. |

---

## 3. SPESIFIKASI DATA CONTRACT LENGKAP

### A. Dokumen Transaksi (`households/{hid}/transactions/{txId}`)
- `id`: `String` (UUID / auto-ID) — **IMMUTABLE**
- `householdId`: `String` (identik dengan `{hid}`) — **IMMUTABLE**
- `payerUid`: `String` (anggota sah, tercantum di `participants`) — **IMMUTABLE**
- `createdBy`: `String` (identik dengan `request.auth.uid`) — **IMMUTABLE**
- `amountTotal`: `int` (rupiah integer, $> 0$) — **IMMUTABLE**
- `splitMode`: `String` (`'equal'` / `'custom'`) — **IMMUTABLE**
- `participants`: `List<Map<String, dynamic>>` (`[{ 'uid': String, 'displayName': String, 'share': int }]`) — **IMMUTABLE**
- `participantUids`: `List<String>` (daftar UID unik) — **IMMUTABLE**
- `category`: `String` (`'Makanan'`, `'Kebersihan'`, `'Listrik dan Air'`, `'Lainnya'`) — **IMMUTABLE**
- `storeName`: `String?` (opsional, maks 60 karakter) — **IMMUTABLE**
- `receiptPath`: `String?` (opsional: `households/{hid}/receipts/{txId}.jpg`) — **IMMUTABLE**
- `createdAt`: `Timestamp` (waktu server `request.time`) — **IMMUTABLE**
- `updatedAt`: `Timestamp?` (null pada MVP) — **IMMUTABLE**
- **Mutabilitas:** Transaksi bersifat **100% IMMUTABLE** (`allow update, delete: if false;`).

### B. Objek Peserta (`Participant` dalam `participants`)
- `uid`: `String` (UID anggota sah) — **IMMUTABLE**
- `displayName`: `String` (nama tampilan saat transaksi dibuat) — **IMMUTABLE**
- `share`: `int` (rupiah $\ge 0$; pembayar boleh 0 pada custom split per `DEC-020`; $\sum \text{share} == \text{amountTotal}$) — **IMMUTABLE**

### C. Dokumen Utang (`households/{hid}/debts/{debtId}`)
- `id`: `String` deterministik `${transactionId}_${fromUid}` — **IMMUTABLE**
- `transactionId`: `String` (referensi transaksi induk) — **IMMUTABLE**
- `householdId`: `String` (identik dengan `{hid}`) — **IMMUTABLE**
- `fromUid`: `String` (debtor; ada di `participantUids`, `fromUid != toUid`) — **IMMUTABLE**
- `toUid`: `String` (creditor; identik dengan `payerUid`, `toUid != fromUid`) — **IMMUTABLE**
- `amount`: `int` (rupiah $> 0$, identik dengan share peserta terkait) — **IMMUTABLE**
- `status`: `String` (`'belum_bayar'`, `'menunggu_konfirmasi'`, `'lunas'`) — **MUTABLE TERKONTROL**
- `paidMarkedAt`: `Timestamp?` (diisi `request.time` saat Transisi 1 oleh `fromUid`) — **MUTABLE SEKALI**
- `confirmedAt`: `Timestamp?` (diisi `request.time` saat Transisi 2 oleh `toUid`) — **MUTABLE SEKALI**
- `createdAt`: `Timestamp` (`request.time`) — **IMMUTABLE**
- `updatedAt`: `Timestamp?` (`request.time` pada tiap update) — **MUTABLE TERKONTROL**
- **Mutabilitas:** Sekali status mencapai `'lunas'`, seluruh dokumen menjadi **IMMUTABLE PERMANEN**.

### D. Berkas Struk (`households/{hid}/receipts/{fileName}`)
- Path: `households/{hid}/receipts/{txId}.jpg`
- Format: JPEG murni (`image/jpeg`)
- Ukuran: Maksimal 512.000 bytes (500 KB)
- Dimensi: Maksimal 1280 px pada sisi terpanjang (via `Isolate.run`)

---

## 4. URUTAN IMPLEMENTASI FINAL (12 TAHAPAN TERKUNCI)

1. **Tahap 1: Finalisasi Data Contract** (Spesifikasi field, mutabilitas, format deterministik terkunci).
2. **Tahap 2: Finalisasi Desain Akses dan Security Rules** (`firestore.rules` & `storage.rules`).
3. **Tahap 3: Domain Entities & Validation** (Entitas murni, `CalculateSplitUseCase`, validasi OPN-019).
4. **Tahap 4: Data Models & DTO** (`ExpenseModel`, `DebtModel`, serialisasi aman NoSQL).
5. **Tahap 5: Repository Contract & Data Sources** (`ExpenseRepository`, `ExpenseRemoteDataSourceImpl` WriteBatch).
6. **Tahap 6: Atomic Expense & Debt Creation** (`CreateExpenseUseCase`, orkestrasi batch commit atomik).
7. **Tahap 7: Receipt Compression & Upload** (`Isolate.run` JPEG $\le 512$ KB, best-effort cleanup).
8. **Tahap 8: Settlement Workflow Logic** (`SettleDebtUseCase`, alur 2 transisi sah).
9. **Tahap 9: Riverpod State Management** (Stream transaksi, utang, saldo dinamis, form notifier).
10. **Tahap 10: Flutter UI Integration** (`NewExpenseScreen`, `ExpenseDetailScreen`, Beranda, Laporan).
11. **Tahap 11: Integration Testing (Emulator)** (Pengujian otomatis port 9099, 8080, 9199).
12. **Tahap 12: Regression, Accessibility, & Dokumentasi** (Format, analyze, WCAG 2.1 AA, laporan akhir).

---

## 5. ACCEPTANCE CRITERIA PER TAHAP

### A. Expense Creation
- MUST: `amountTotal` wajib integer positif ($> 0$).
- MUST: `payerUid` wajib merupakan anggota sah household dan terdaftar di `participants`.
- MUST: Seluruh UID peserta wajib unik (`participantUids.toSet().size() == size()`).
- MUST: Seluruh peserta wajib terdaftar di `households/{hid}/members`.
- MUST: Seluruh share peserta bernilai integer non-negatif ($\ge 0$).
- MUST: Total akumulasi share seluruh peserta wajib sama persis dengan `amountTotal`.
- MUST: Pada custom split, pembayar utama diperbolehkan memiliki share Rp 0 (`DEC-020`).
- MUST: Pada equal split, pembayar utama wajib selalu diikutsertakan dalam pembagian.
- MUST: Peserta dengan share Rp 0 tidak menghasilkan dokumen debt di Firestore.
- MUST: Tidak ada dokumen debt bernilai Rp 0 dan tidak ada self-debt (`fromUid != toUid`).
- MUST: Kegagalan salah satu dokumen membatalkan seluruh operasi batch (zero partial write).

### B. Settlement Workflow
- MUST: Hanya 2 transisi sah yang diizinkan (`belum_bayar` $\rightarrow$ `menunggu_konfirmasi` $\rightarrow$ `lunas`).
- MUST: Pihak berutang (`fromUid`) dilarang keras mengonfirmasi pembayarannya sendiri (*anti self-confirmation*).
- MUST: Hanya pihak penerima (`toUid`) yang berhak melakukan konfirmasi pelunasan.
- MUST: Dokumen debt yang berstatus `lunas` terkunci secara permanen (*immutable*).

### C. Receipt & Storage
- MUST: Berkas struk berformat `image/jpeg` dan ukuran $\le 512.000$ bytes.
- MUST: Kompresi gambar dijalankan di `Isolate.run` dengan dimensi maksimal 1280 px.
- MUST: Akses baca dan tulis struk dibatasi ketat hanya untuk anggota household bersangkutan.
- MUST: Kegagalan penulisan batch Firestore memicu pembersihan best-effort di Storage (`delete()`).

---

## 6. TEST MATRIX LENGKAP DENGAN PEMISAHAN DOMAIN VS RULES

| ID Test | Skenario Pengujian | Penegak Utama | Ekspektasi Hasil | Level Test |
|---|---|:---:|---|:---:|
| **TC-EXP-01** | Equal split peserta ganjil (3 orang) | **Domain Layer** | A Rp 33.334 (sisa pembulatan ke pembayar), B & C Rp 33.333 | Unit Test |
| **TC-EXP-02** | Equal split peserta genap (4 orang) | **Domain Layer** | Seluruh peserta tepat Rp 25.000 | Unit Test |
| **TC-EXP-03** | Custom split valid biasa | **Domain Layer** | Total share cocok, terbentuk debt sesuai share | Unit Test |
| **TC-EXP-04** | Custom split pembayar share Rp 0 | **Domain Layer** | Terbentuk debt untuk peserta lain, tidak ada debt untuk pembayar | Unit Test |
| **TC-EXP-NEG-01** | Payer tidak tercantum sebagai peserta | **Domain Layer** | Ditolak `ValidationFailure` ("Payer wajib ada di participants") | Unit Test |
| **TC-EXP-NEG-02** | Payer bukan anggota household | **Security Rules** | Ditolak oleh Security Rules (`permission-denied`) | Integration Test |
| **TC-EXP-NEG-03** | Peserta bukan anggota household | **Security Rules** | Ditolak oleh Security Rules (`permission-denied`) | Integration Test |
| **TC-EXP-NEG-04** | Nominal transaksi 0 | **Domain & Rules** | Form menolak simpan; Rules menolak `amountTotal > 0` | Unit & Integration |
| **TC-EXP-NEG-05** | Nominal transaksi negatif | **Domain & Rules** | Ditolak di Domain Layer dan Rules (`amountTotal > 0`) | Unit & Integration |
| **TC-EXP-NEG-06** | Share peserta negatif | **Domain Layer** | Ditolak `ValidationFailure` ("Share tidak boleh negatif") | Unit Test |
| **TC-EXP-NEG-07** | Total share tidak cocok dengan total transaksi | **Domain Layer** | Ditolak `ValidationFailure` ("Total pembagian tidak cocok") | Unit Test |
| **TC-EXP-NEG-08** | Duplikasi participant UID | **Security Rules** | Ditolak oleh Security Rules (`toSet().size() == size()`) | Integration Test |
| **TC-DBT-01** | Debt terbentuk untuk share positif | **Domain Layer** | Terbentuk dokumen debt di subkoleksi `debts` | Integration Test |
| **TC-DBT-NEG-01** | Debt nominal tidak cocok dengan share | **Domain Layer** | Ditolak di Domain Layer sebelum batch commit (Residual Risk) | Unit Test |
| **TC-DBT-NEG-02** | Debt dibuat untuk peserta share Rp 0 | **Domain & Rules** | Domain melewatkan share 0; Rules menolak debt `amount <= 0` | Unit & Integration |
| **TC-DBT-NEG-03** | Percobaan membuat self-debt | **Security Rules** | Ditolak oleh Security Rules (`fromUid != toUid`) | Integration Test |
| **TC-DBT-NEG-04** | Debt pada transaksi lama (Late Debt Injection) | **Security Rules** | Ditolak oleh Security Rules (`!exists(parentTx)` check) | Integration Test |
| **TC-DBT-NEG-05** | Perubahan payer setelah transaksi dibuat | **Security Rules** | Ditolak oleh Security Rules (`allow update: if false`) | Integration Test |
| **TC-DBT-NEG-06** | Modifikasi nominal debt secara langsung | **Security Rules** | Ditolak oleh Security Rules (hanya status yang mutable) | Integration Test |
| **TC-DBT-NEG-07** | Perubahan debt setelah lunas | **Security Rules** | Ditolak oleh Security Rules (status lunas immutable) | Integration Test |
| **TC-SET-01** | Debtor menandai sudah bayar (Tahap 1) | **Security Rules** | Status berubah ke `menunggu_konfirmasi`, timestamp server | Integration Test |
| **TC-SET-NEG-01** | Debtor mencoba konfirmasi lunas sendiri | **Security Rules** | Ditolak oleh Security Rules (`permission-denied`) | Integration Test |
| **TC-SET-02** | Creditor konfirmasi pelunasan (Tahap 2) | **Security Rules** | Status berubah ke `lunas`, timestamp server, saldo update | Integration Test |
| **TC-SET-NEG-02** | Konfirmasi ganda (Idempotensi) | **Security Rules** | Ditolak oleh Security Rules (status sudah lunas) | Integration Test |
| **TC-SET-NEG-03** | Transisi status ilegal / rollback | **Security Rules** | Ditolak oleh Security Rules (hanya alur 2 tahap yang sah) | Integration Test |
| **TC-RCP-01** | Kompresi dan upload struk JPEG valid | **Domain (Isolate)** | Ukuran $\le 512$ KB, dimensi maks 1280 px, upload sukses | Unit / Integration |
| **TC-RCP-NEG-01** | Upload file melebihi 512.000 bytes | **Storage Rules** | Ditolak oleh Storage Rules (`resource.size <= 512000`) | Integration Test |
| **TC-RCP-NEG-02** | Upload receipt dengan MIME palsu | **Storage Rules** | Ditolak oleh Storage Rules (`contentType == 'image/jpeg'`) | Integration Test |
| **TC-RCP-NEG-03** | Akses receipt lintas household | **Storage Rules** | Ditolak oleh Storage Rules (`permission-denied`) | Integration Test |
| **TC-RCP-02** | Best-effort cleanup saat Firestore gagal | **Domain Layer** | Client memanggil `storageRef.delete()`, status tercatat | Unit / Integration |
| **TC-SEC-NEG-01** | Akses lintas household pada Firestore | **Security Rules** | Ditolak oleh Security Rules (`permission-denied`) | Integration Test |
| **TC-SEC-NEG-02** | Akses pengguna unauthenticated | **Security Rules** | Ditolak oleh Security Rules (`permission-denied`) | Integration Test |

---

## 7. DESAIN KEAMANAN CRUD (FIRESTORE & STORAGE RULES)

### A. Operasi CRUD Transaksi (`transactions/{txId}`)
- **Create:** Diizinkan jika `isMember(hid)`, `createdBy == auth.uid`, `amountTotal > 0`, `payerUid` anggota sah, `createdAt == request.time`, dan `participantUids.toSet().size() == size()`.
- **Read:** Diizinkan bagi seluruh anggota household (`isMember(hid)`).
- **Update:** **DITOLAK** (`allow update: if false;`).
- **Delete:** **DITOLAK** (`allow delete: if false;`).

### B. Operasi CRUD Utang (`debts/{debtId}`)
- **Create:** Diizinkan jika `isMember(hid)`, `!exists(parentTx)` && `existsAfter(parentTx)` (hanya dalam batch transaksi baru), `fromUid != toUid`, `amount > 0`, `status == 'belum_bayar'`, `createdAt == request.time`.
- **Read:** Diizinkan bagi seluruh anggota household (`isMember(hid)`).
- **Update:** Hanya diizinkan untuk 2 transisi sah:
  1. `fromUid` mengubah `belum_bayar` $\rightarrow$ `menunggu_konfirmasi` dengan `paidMarkedAt == request.time`.
  2. `toUid` mengubah `menunggu_konfirmasi` $\rightarrow$ `lunas` dengan `confirmedAt == request.time`.
  3. Dokumen berstatus `lunas` dikunci permanen (`allow update: if false;`).
- **Delete:** **DITOLAK** (`allow delete: if false;`).

### C. Operasi CRUD Struk Belanja (`receipts/{fileName}`)
- **Create:** Diizinkan jika `auth != null`, `isMember(hid)`, `size <= 512000`, `contentType == 'image/jpeg'`.
- **Read:** Diizinkan bagi seluruh anggota household (`isMember(hid)`).
- **Update:** **DITOLAK**.
- **Delete:** Diizinkan bagi uploader dalam skenario *best-effort cleanup* jika batch Firestore gagal.

---

## 8. DAFTAR FILE YANG AKAN DIBUAT DAN DIUBAH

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
23. `docs/reports/TASK_3_3_EXPENSE_MANAGEMENT_REPORT.md` (laporan hasil implementasi)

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
1. `firestore.rules`: Menambahkan rules `transactions/{txId}` dan `debts/{debtId}`.
2. `storage.rules`: Memperketat otorisasi struk belanja keanggotaan household.
3. `lib/app/router/route_constants.dart`: Menambahkan konstanta `expenseDetail`.
4. `lib/app/router/app_router.dart`: Mendaftarkan GoRoute `/transaksi/:id`.
5. `lib/features/expenses/presentation/screens/home_screen.dart`: Mengganti mock saldo dengan Riverpod stream.
6. `lib/features/expenses/presentation/screens/new_expense_screen.dart`: Menghubungkan form input dengan Riverpod notifier.
7. `lib/features/reports/presentation/screens/reports_screen.dart`: Menghubungkan riwayat transaksi riil berfilter.

---

## 9. RISIKO RESIDUAL & STRATEGI MITIGASI

1. **Manipulasi oleh Modified Client (Kompromi Resmi `DEC-019`):**  
   - *Risiko:* Client modifikasi dapat mengirim batch Firestore tanpa dokumen debt tertentu atau nominal tidak cocok karena Rules tidak mendukung loop dinamis atau query subkoleksi.
   - *Mitigasi:* Transparansi audit trail sosial di mana seluruh rincian transaksi induk dan daftar peserta terlihat di Beranda dan Laporan seluruh anggota kos.
2. **Orphan File di Storage:**  
   - *Risiko:* Crash aplikasi tepat setelah unggah foto struk berhasil tetapi sebelum batch Firestore selesai dikirimkan.
   - *Mitigasi:* Client menjalankan best-effort cleanup (`storageRef.delete()`); background lifecycle cleanup dipertimbangkan di pasca-MVP.
3. **UI Thread Freeze:**  
   - *Risiko:* Kompresi foto 4 MB membebani main thread.
   - *Mitigasi:* Pemrosesan wajib di `Isolate.run` dengan resize bertahap sebelum encoding.

---

## 10. DAFTAR ISU YANG MASIH MEMERLUKAN KEPUTUSAN OWNER

Seluruh keputusan arsitektur dan bisnis inti (`DEC-019` Client Atomic Write dan `DEC-020` Resolusi OPN-019 Opsi A) telah disetujui.

Satu-satunya hal yang memerlukan tindakan owner saat ini adalah:
> **PEMBERIAN PERSETUJUAN RESMI IMPLEMENTASI (IMPLEMENTATION APPROVAL):**  
> Memberikan instruksi persetujuan tertulis kepada coding agent untuk mengakhiri mode *Planning Only* dan memulai penulisan kode Task 3.3 (Gelombang 1: Tahap 1 s.d. Tahap 5).

---

## 11. KONFIRMASI KESELAMATAN KODE & ATURAN

Coding agent mengonfirmasi secara absolut bahwa selama sesi Task 3.3-P7-R:
- **TIDAK ADA** perubahan pada kode sumber aplikasi di folder `lib/`.
- **TIDAK ADA** perubahan pada berkas `firestore.rules`.
- **TIDAK ADA** perubahan pada berkas `storage.rules`.
- **TIDAK ADA** penambahan atau modifikasi dependensi pada `pubspec.yaml` atau `pubspec.lock`.
- **TIDAK ADA** pembuatan berkas Cloud Functions.
- **TIDAK ADA** aktivasi Firebase Blaze atau modifikasi konfigurasi cloud.
- **TIDAK ADA** eksekusi perintah `git commit` maupun `git push`.

---

## 12. STOP CONDITION

Sesuai instruksi mutlak:
**CODING AGENT BERHENTI DI SINI.**  
Coding agent menunggu peninjauan dan persetujuan implementasi resmi dari Pemilik Proyek sebelum memulai pengerjaan kode.
