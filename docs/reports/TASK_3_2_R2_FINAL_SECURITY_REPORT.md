# LAPORAN TASK 3.2-R2 — HOUSEHOLD INTEGRITY & TRUE CONCURRENCY VERIFICATION

**Proyek:** UrunanAja (`com.urunanaja.app`)  
**Dokumen:** `docs/reports/TASK_3_2_R2_FINAL_SECURITY_REPORT.md`  
**Fase:** Final Security Remediation (Task 3.2-R2)  
**Tanggal:** 14 November 2026  
**Status Evaluasi:** **PASS**

---

## 1. TEMUAN AUDIT

Berdasarkan audit lanjutan terhadap hasil Task 3.2-R, diidentifikasi tiga hal kritis:

1. **Overly Permissive Coordinator Household Update (`households/{hid}`):**  
   Aturan `allow update, delete: if isCoordinator(hid);` mengizinkan koordinator mengubah field apa pun pada dokumen rumah, termasuk `createdBy`, `inviteCode`, dan menyuntikkan field otorisasi/keamanan sepihak, serta menghapus rumah secara langsung padahal fitur delete belum disetujui dalam lingkup MVP.
2. **Pseudo-Concurrency Test pada Task 3.2-R:**  
   Pengujian paralel sebelumnya menggunakan dua pemanggilan `await joinHousehold(...)` secara berurutan (*sequential*), bukan operasi paralel yang sebenarnya (*true concurrency*).
3. **Risiko Brute-Force pada Invite Code 6-Karakter:**  
   Aturan `invites/{code}` mengizinkan `get` tunggal bagi seluruh pengguna terautentikasi (`allow get: if isAuthenticated()`). Walaupun enumerasi (`list`) dilarang, tidak ada pembatasan frekuensi percobaan (*rate limiting*) di sisi server Firestore rules.

---

## 2. PERUBAHAN HOUSEHOLD AUTHORIZATION (FIX A)

Pada `firestore.rules`:
1. **Field-Level Whitelist:**  
   Koordinator hanya diizinkan memperbarui field profil rumah yang sah (`name` sepanjang 3–40 karakter dan `updatedAt`).
2. **Immutability Enforcement:**  
   Field kritis `createdBy` dan `inviteCode` dipaksa immutable menggunakan:
   ```rules
   request.resource.data.diff(resource.data).affectedKeys().hasOnly(['name', 'updatedAt']) &&
   (!('name' in request.resource.data) || (request.resource.data.name is string && request.resource.data.name.size() >= 3 && request.resource.data.name.size() <= 40)) &&
   request.resource.data.createdBy == resource.data.createdBy &&
   request.resource.data.inviteCode == resource.data.inviteCode;
   ```
3. **Deny-by-Default Delete:**  
   Penghapusan dokumen rumah melalui client ditolak total (`allow delete: if false;`) karena fitur hapus rumah belum masuk ruang lingkup MVP yang disetujui pemilik proyek.
4. **Member Update Denied:**  
   Anggota biasa (*member*) ditolak melakukan update apa pun pada dokumen rumah.

---

## 3. HASIL PENGUJIAN FIELD-LEVEL SECURITY (FIX A)

Dijalankan langsung terhadap Cloud Firestore Emulator pada perangkat Android Emulator (API 37):

| No | Skenario Pengujian | Aksi | Ekspektasi | Hasil Aktual | Status |
|:---:|---|---|:---:|:---:|:---:|
| 16.1 | Coordinator mengubah nama rumah profil (`name`) | Update `name: 'Kontrakan Gajayana 14 Baru'` | ALLOW | Berhasil diperbarui, nama baru tersimpan | **PASS** |
| 16.2 | Coordinator mengubah `createdBy` | Update `createdBy: 'fake_uid'` | DENY | Ditolak `permission-denied` | **PASS** |
| 16.3 | Coordinator mengubah `inviteCode` | Update `inviteCode: 'HACK99'` | DENY | Ditolak `permission-denied` | **PASS** |
| 16.4 | Coordinator menyuntikkan field sembarang (`memberCount`, `role`) | Update field di luar whitelist | DENY | Ditolak `permission-denied` | **PASS** |
| 16.5 | Coordinator menghapus dokumen rumah | Delete `households/{hid}` | DENY | Ditolak `permission-denied` | **PASS** |
| 16.6 | Member biasa mengubah nama rumah | Update `name: 'Rumah Bajakan'` | DENY | Ditolak `permission-denied` | **PASS** |

---

## 4. HASIL TRUE CONCURRENCY TEST (FIX B)

Pengujian konkurensi sejati diimplementasikan pada `integration_test/household_emulator_integration_test.dart` (Skenario 17) menggunakan:
- Dua instance aplikasi independen (`FirebaseApp.initializeApp(name: 'client_parallel_A')` dan `FirebaseApp.initializeApp(name: 'client_parallel_B')`).
- Dua sesi `FirebaseAuth` dan `FirebaseFirestore` terpisah yang berkomunikasi langsung ke Emulator.
- Dua akun terautentikasi berbeda (`userAUid` dan `userBUid`).
- Eksekusi serentak menggunakan `Future.wait([repoA.joinHousehold(...), repoB.joinHousehold(...)])`.
- Mekanisme retry contention ber-backoff pada `household_remote_data_source.dart`.

### Hasil Verifikasi Konkurensi:

| Kriteria Verifikasi | Target Nilai | Hasil Aktual | Status |
|---|:---:|:---:|:---:|
| 1. Kedua pengguna berhasil bergabung | 2 status sukses | Kedua `HouseholdEntity` berhasil dikembalikan dengan ID rumah yang sama | **PASS** |
| 2. Total anggota rumah | 4 anggota (Bima, Dinda, User A, User B) | Tepat 4 anggota | **PASS** |
| 3. Tidak ada UID duplikat | 4 UID unik | `uids.toSet().length == 4` | **PASS** |
| 4. Counter `memberCount` pada invite | 4 | `invites/{code}.memberCount == 4` | **PASS** |
| 5. Urutan `joinOrder` unik & berurutan | `[1, 2, 3, 4]` | `[1, 2, 3, 4]` tanpa celah/tabrakan | **PASS** |
| 6. Tidak ada dua pengguna dengan `joinOrder` sama | 4 joinOrder unik | Unik (masing-masing 3 dan 4) | **PASS** |
| 7. Konsistensi membership & profil | `users/{uid}.householdId == hid` | Profil User A dan User B menunjuk ke rumah yang sama | **PASS** |

---

## 5. EVALUASI RISIKO INVITE CODE (FIX C)

### A. Analisis Matematis Entropi
- Karakter himpunan: 32 karakter alfanumerik tanpa huruf ambigu (`23456789ABCDEFGHJKLMNPQRSTUVWXYZ`, sesuai PRD Bab 6.B).
- Panjang kode: 6 karakter.
- Total ruang kombinasi: $32^6 = 1.073.741.824$ (~1,07 miliar kemungkinan).
- Jika terdapat 1.000 rumah aktif di sistem, probabilitas satu tebakan acak berhasil adalah:
  $$\frac{1.000}{1.073.741.824} \approx 0,000093\% \quad (1 : 1.073.741)$$

### B. Analisis Celah & Vektor Serangan
- **Listing & Enumeration:** Telah ditutup total di Security Rules (`allow list: if false;`). Penyerang tidak dapat mengekstraksi daftar kode sekaligus.
- **Validasi Tebakan via `get` Tunggal:** Aturan `allow get: if isAuthenticated();` memungkinkan pengguna terautentikasi melakukan `get` dokumen tunggal pada `invites/{code}`. Penyerang dengan skrip otomatis dapat mengirim ribuan request per menit untuk memvalidasi tebakan.
- **Batasan Client-Side Saat Ini:** Aplikasi membatasi input tepat 6 karakter dan validasi UI. Namun, penyerang yang memanggil Firebase SDK atau REST API secara langsung dapat melewati batasan client.

### C. Keterbatasan Firestore Security Rules & Kebutuhan Server-Side
- Firestore Security Rules bersifat *stateless* per dokumen/request. Rules **tidak dapat menghitung frekuensi request**, tidak dapat membatasi kuota per IP/UID, dan tidak dapat mengimplementasikan *token bucket / rate limiting*.
- **Solusi Server-Side yang Direkomendasikan (Pasca-MVP):**
  1. Memindahkan resolusi kode undangan ke **Cloud Function callable** (`verifyInviteCode`) yang mengimplementasikan rate limiting per UID (misalnya maks 5 percobaan gagal per 15 menit menggunakan Redis atau Firestore counters).
  2. Mengaktifkan **Firebase App Check** dengan reCAPTCHA Enterprise / Play Integrity API untuk memastikan request berasal dari aplikasi resmi UrunanAja, bukan skrip otomatis.
- **Batasan Saat Ini:** Sesuai batasan proyek, Blaze billing tidak diaktifkan, dan panjang kode 6 karakter dipertahankan sesuai keputusan produk.

---

## 6. HASIL REGRESI LENGKAP

1. **Integration Tests (Household Security & True Concurrency):**  
   `flutter test integration_test/household_emulator_integration_test.dart -d emulator-5554`  
   Hasil: **22/22 test passed (100% lulus)**.
2. **Auth SDK Integration Tests:**  
   `flutter test integration_test/auth_sdk_emulator_test.dart -d emulator-5554`  
   Hasil: **4/4 test passed (100% lulus)**.
3. **Auth Emulator Integration Tests (HTTP Protocol):**  
   `flutter test test/integration/firebase_auth_emulator_test.dart`  
   Hasil: **6/6 test passed (100% lulus)**.
4. **Unit & Widget Tests:**  
   `flutter test test/core/ test/features/ test/shared/ test/widget_test.dart`  
   Hasil: **60/60 test passed (100% lulus)**.
5. **Static Analysis:**  
   `flutter analyze`  
   Hasil: **0 issues found (Clean)**.
6. **Code Formatting:**  
   `dart format .`  
   Hasil: **Semua file terformat sesuai standar Dart**.

---

## 7. BUILD VALIDATION

- Perintah: `flutter build apk --debug`
- Status: **BERHASIL** (`√ Built build\app\outputs\flutter-apk\app-debug.apk`)
- Waktu Kompilasi: 24,3 detik.

---

## 8. FILE YANG BERUBAH

1. `firestore.rules` — Pembatasan field-level update koordinator (`hasOnly(['name', 'updatedAt'])`, immutability `createdBy` & `inviteCode`, deny-by-default delete, dan penambahan guards `existsAfter`).
2. `lib/features/household/data/datasources/household_remote_data_source.dart` — Implementasi retry loop transaksional untuk resolusi konkurensi join otomatis.
3. `integration_test/household_emulator_integration_test.dart` — Penambahan Skenario 16.1 s.d. 16.6 (Field-Level Security) dan Skenario 17 (True Concurrency Test dengan multi-client contexts via `Future.wait`).
4. `docs/reports/TASK_3_2_R2_FINAL_SECURITY_REPORT.md` — Laporan resmi audit dan validasi final keamanan Task 3.2-R2.

---

## 9. OPEN DECISIONS (KEPUTUSAN TERBUKA)

- **OPN-017 (Rate Limiting Kode Undangan):** Apakah pada fase produksi pasca-MVP resolusi kode undangan akan dipindahkan dari Firestore rules ke Cloud Function ber-rate limit atau diamankan dengan Firebase App Check? (Menunggu evaluasi arsitektur cloud).

---

## 10. KESIMPULAN

Task 3.2-R2 telah berhasil menyelesaikan seluruh perbaikan integritas rumah dan pembuktian konkurensi sejati tanpa merusak arsitektur yang sudah ada dan tanpa menambah dependensi berbayar.

**STATUS: PASS**

*(Pengerjaan Task 3.2-R2 selesai. Coding agent berhenti sesuai instruksi).*
