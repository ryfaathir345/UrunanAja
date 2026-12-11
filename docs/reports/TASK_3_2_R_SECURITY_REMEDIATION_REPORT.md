# LAPORAN TASK 3.2-R — FIRESTORE SECURITY HARDENING & MEMBERSHIP AUTHORIZATION

**Proyek:** UrunanAja (`com.urunanaja.app`)  
**Dokumen:** `docs/reports/TASK_3_2_R_SECURITY_REMEDIATION_REPORT.md`  
**Fase:** Security Remediation (Task 3.2-R)  
**Tanggal:** 14 November 2026  
**Status Evaluasi:** **PASS**

---

## 1. TEMUAN AUDIT AKTUAL

Berdasarkan audit mendalam terhadap `firestore.rules`, `lib/features/household/data/datasources/household_remote_data_source.dart`, serta arsitektur data Firestore sebelum perbaikan, ditemukan 5 kerentanan keamanan kritis:

1. **Unbound Coordinator Creation (Privilege Escalation):**  
   Aturan `households/{hid}/members/{uid}` sebelumnya hanya memeriksa:  
   `(request.resource.data.role in ['coordinator', 'koordinator'] && request.resource.data.joinOrder == 1)`.  
   Aturan ini tidak memvalidasi apakah pengguna terautentikasi adalah pembuat rumah (`createdBy`), apakah rumah tersebut benar-benar sedang dibuat di transaksi yang sama, atau apakah pengguna menyuntikkan dokumen coordinator ke rumah yang sudah ada. Pengguna dapat mengangkat dirinya sendiri menjadi coordinator di rumah mana pun.

2. **Unchecked Member Join (Bypass Invite Code):**  
   Aturan keanggotaan `(request.resource.data.role in ['member', 'anggota'])` mengizinkan pengguna mana pun untuk langsung menulis dokumen member di bawah `households/{hid}/members/{uid}` tanpa menyertakan, memverifikasi, atau memperbarui dokumen kode undangan pada `invites/{code}`. Pengguna luar dapat menyusup ke grup kontrakan mana pun hanya dengan mengetahui ID rumah (`hid`).

3. **Invite Code Enumeration & Manipulation:**  
   Aturan `invites/{code}` sebelumnya mengizinkan `allow read: if isAuthenticated()`, yang mencakup operasi `list` (koleksi query). Siapa pun yang login dapat melakukan `collection('invites').get()` untuk mengekstrak seluruh kode undangan rumah yang ada di sistem beserta nama rumah dan ID rumahnya. Selain itu, `allow update: if isAuthenticated()` tanpa validasi field memungkinkan penyerang mengubah `householdId`, memanipulasi `memberCount`, atau merusak referensi undangan.

4. **Arbitrary User Profile Manipulation (`users/{uid}`):**  
   Aturan `users/{uid}` sebelumnya menggunakan `allow read, write: if isAuthenticated() && request.auth.uid == uid;` tanpa batasan field. Pengguna dapat mengubah `householdId` secara bebas tanpa melalui transaksi pembuatan/bergabung rumah yang sah.

5. **Unrestricted Role Modification on Existing Members:**  
   Tidak ada pencegahan modifikasi peran antaranggota setelah dokumen dibuat, membuka celah bagi anggota atau koordinator nakal untuk memanipulasi peran pengguna lain di sisi client.

---

## 2. RISIKO SEBELUM PERBAIKAN

- **Penyusupan Data Privat:** Pengguna tidak berhak dapat membaca transaksi, pembagian utang-piutang, foto struk, dan jadwal piket kontrakan lain.
- **Pengambilalihan Rumah (Account/Household Takeover):** Penyerang dapat mengangkat diri menjadi koordinator dan menghapus atau memodifikasi pengaturan rumah.
- **Inkonsistensi Saldo & Data:** Bergabung tanpa kode yang terikat transaksi atomic dapat merusak urutan `joinOrder` dan counter `memberCount`, menyebabkan tabrakan transaksi.

---

## 3. PERUBAHAN SECURITY RULES

File `firestore.rules` diperbaiki secara menyeluruh dengan prinsip **Least Privilege & Strict Atomic Binding**:

```rules
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {

    function isAuthenticated() {
      return request.auth != null;
    }

    function isMember(hid) {
      return isAuthenticated() &&
        exists(/databases/$(database)/documents/households/$(hid)/members/$(request.auth.uid));
    }

    function isCoordinator(hid) {
      return isMember(hid) &&
        get(/databases/$(database)/documents/households/$(hid)/members/$(request.auth.uid)).data.role in ['coordinator', 'koordinator'];
    }

    function hasNoForbiddenUserFields() {
      return !('role' in request.resource.data) &&
             !('isCoordinator' in request.resource.data) &&
             !('isAdmin' in request.resource.data) &&
             !('membershipStatus' in request.resource.data);
    }

    // Koleksi Profil Pengguna
    match /users/{uid} {
      allow read: if isAuthenticated() && request.auth.uid == uid;

      allow create: if isAuthenticated() && request.auth.uid == uid && hasNoForbiddenUserFields() && (
        (!('householdId' in request.resource.data) || request.resource.data.householdId == null || request.resource.data.householdId == '') ||
        (
          request.resource.data.householdId is string &&
          request.resource.data.householdId.size() > 0 &&
          getAfter(/databases/$(database)/documents/households/$(request.resource.data.householdId)/members/$(request.auth.uid)).data.uid == request.auth.uid
        )
      );

      allow update: if isAuthenticated() && request.auth.uid == uid && hasNoForbiddenUserFields() && (
        (!request.resource.data.diff(resource.data).affectedKeys().hasAny(['householdId'])) ||
        (
          (!('householdId' in resource.data) || resource.data.householdId == null || resource.data.householdId == '') &&
          request.resource.data.householdId is string &&
          request.resource.data.householdId.size() > 0 &&
          getAfter(/databases/$(database)/documents/households/$(request.resource.data.householdId)/members/$(request.auth.uid)).data.uid == request.auth.uid
        )
      );

      allow delete: if false;
    }

    // Koleksi Rumah Kontrakan
    match /households/{hid} {
      allow read: if isMember(hid);

      allow create: if isAuthenticated() &&
        request.resource.data.createdBy == request.auth.uid &&
        request.resource.data.inviteCode is string &&
        request.resource.data.inviteCode.size() == 6 &&
        getAfter(/databases/$(database)/documents/households/$(hid)/members/$(request.auth.uid)).data.role in ['coordinator', 'koordinator'] &&
        getAfter(/databases/$(database)/documents/households/$(hid)/members/$(request.auth.uid)).data.joinOrder == 1 &&
        getAfter(/databases/$(database)/documents/households/$(hid)/members/$(request.auth.uid)).data.uid == request.auth.uid &&
        getAfter(/databases/$(database)/documents/invites/$(request.resource.data.inviteCode)).data.householdId == hid &&
        getAfter(/databases/$(database)/documents/invites/$(request.resource.data.inviteCode)).data.memberCount == 1 &&
        getAfter(/databases/$(database)/documents/invites/$(request.resource.data.inviteCode)).data.code == request.resource.data.inviteCode &&
        getAfter(/databases/$(database)/documents/users/$(request.auth.uid)).data.householdId == hid;

      allow update, delete: if isCoordinator(hid);

      // Subkoleksi Anggota Rumah
      match /members/{uid} {
        allow list: if isMember(hid);
        allow get: if isMember(hid) || (isAuthenticated() && request.auth.uid == uid);

        allow create: if isAuthenticated() &&
          request.auth.uid == uid &&
          request.resource.data.uid == uid && (
            (
              request.resource.data.role in ['coordinator', 'koordinator'] &&
              request.resource.data.joinOrder == 1 &&
              !exists(/databases/$(database)/documents/households/$(hid)) &&
              getAfter(/databases/$(database)/documents/households/$(hid)).data.createdBy == request.auth.uid &&
              getAfter(/databases/$(database)/documents/households/$(hid)).data.inviteCode is string &&
              getAfter(/databases/$(database)/documents/invites/$(getAfter(/databases/$(database)/documents/households/$(hid)).data.inviteCode)).data.householdId == hid &&
              getAfter(/databases/$(database)/documents/users/$(request.auth.uid)).data.householdId == hid
            ) ||
            (
              request.resource.data.role in ['member', 'anggota'] &&
              exists(/databases/$(database)/documents/households/$(hid)) &&
              !exists(/databases/$(database)/documents/households/$(hid)/members/$(request.auth.uid)) &&
              exists(/databases/$(database)/documents/invites/$(get(/databases/$(database)/documents/households/$(hid)).data.inviteCode)) &&
              get(/databases/$(database)/documents/invites/$(get(/databases/$(database)/documents/households/$(hid)).data.inviteCode)).data.householdId == hid &&
              getAfter(/databases/$(database)/documents/invites/$(get(/databases/$(database)/documents/households/$(hid)).data.inviteCode)).data.memberCount ==
                get(/databases/$(database)/documents/invites/$(get(/databases/$(database)/documents/households/$(hid)).data.inviteCode)).data.memberCount + 1 &&
              request.resource.data.joinOrder == getAfter(/databases/$(database)/documents/invites/$(get(/databases/$(database)/documents/households/$(hid)).data.inviteCode)).data.memberCount &&
              getAfter(/databases/$(database)/documents/users/$(request.auth.uid)).data.householdId == hid
            )
          );

        allow update: if false;
        allow delete: if isCoordinator(hid) && request.auth.uid != uid;
      }

      match /transactions/{txId} {
        allow read: if isMember(hid);
        allow write: if false;
      }

      match /debts/{debtId} {
        allow read: if isMember(hid);
        allow write: if false;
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

    // Koleksi Kode Undangan
    match /invites/{code} {
      allow get: if isAuthenticated();
      allow list: if false;

      allow create: if isAuthenticated() &&
        request.resource.data.code == code &&
        request.resource.data.memberCount == 1 &&
        request.resource.data.householdId is string &&
        getAfter(/databases/$(database)/documents/households/$(request.resource.data.householdId)).data.createdBy == request.auth.uid &&
        getAfter(/databases/$(database)/documents/households/$(request.resource.data.householdId)).data.inviteCode == code &&
        getAfter(/databases/$(database)/documents/households/$(request.resource.data.householdId)/members/$(request.auth.uid)).data.role in ['coordinator', 'koordinator'];

      allow update: if isAuthenticated() &&
        request.resource.data.code == resource.data.code &&
        request.resource.data.householdId == resource.data.householdId &&
        request.resource.data.householdName == resource.data.householdName &&
        request.resource.data.createdAt == resource.data.createdAt &&
        request.resource.data.memberCount == resource.data.memberCount + 1 &&
        getAfter(/databases/$(database)/documents/households/$(resource.data.householdId)/members/$(request.auth.uid)).data.uid == request.auth.uid &&
        getAfter(/databases/$(database)/documents/households/$(resource.data.householdId)/members/$(request.auth.uid)).data.role in ['member', 'anggota'];

      allow delete: if false;
    }

    match /{document=**} {
      allow read, write: if false;
    }
  }
}
```

---

## 4. PERUBAHAN MEKANISME CREATE / JOIN

Pada `lib/features/household/data/datasources/household_remote_data_source.dart`:

1. **Pencegahan Pembuatan Rumah Ganda:**  
   Sebelum inisiasi dokumen rumah, transaksi memeriksa `usersCollection.doc(uid)` dan memastikan pengguna belum memiliki `householdId` aktif.
2. **Preservasi Exception Transaksional Flutter (`domainException` pattern):**  
   Pada Flutter SDK `cloud_firestore`, `throw` di dalam closure `runTransaction()` dibungkus oleh plugin menjadi `[cloud_firestore/unknown] null`. Diterapkan pola penyimpanan `domainException` di luar closure agar pesan bisnis (`ServerException`) tetap terjaga dan diteruskan ke UI secara presisi.

---

## 5. BACKEND TRUST BOUNDARY

- **Evaluasi Transaksi Client vs Cloud Functions:**  
  Dengan pemanfaatan Firestore Security Rules v2 `getAfter()`, seluruh operasi penulisan dokumen majemuk (`households`, `members`, `invites`, `users`) dapat diverifikasi secara atomik dan deterministik langsung di tingkat basis data. Aturan memvalidasi bahwa setiap dokumen saling mengikat (`householdId`, `createdBy`, `inviteCode`, `memberCount`, dan `uid`).
- **Keamanan Tanpa Cloud Functions:**  
  Tidak diperlukan Cloud Functions tambahan untuk operasi dasar Create & Join Rumah, sehingga menghindari kebutuhan paket berbayar Firebase Blaze (`DEC-010`).
- **Batas Kepercayaan:**  
  Client tidak dapat menyuntikkan dokumen `members` tanpa memperbarui `invites/{code}` secara bersamaan, dan tidak dapat memperbarui `invites/{code}` tanpa mengetahui kode persis 6 karakter (karena `list` dilarang).

---

## 6. HASIL PENGUJIAN SERANGAN (15 SKENARIO WAJIB + KONKURENSI)

Seluruh skenario pengujian dijalankan langsung terhadap **Firebase Authentication Emulator (port 9099)** dan **Cloud Firestore Emulator (port 8080)** pada perangkat Android Emulator fisik/virtual (API 37):

| No | Skenario Pengujian | Target Koleksi / Dokumen | Ekspektasi | Hasil Aktual | Status |
|:---:|---|---|:---:|:---:|:---:|
| 1 | Pembuat rumah membuat rumah dan membership coordinator secara sah | `households/{hid}`, `members/{uid}`, `invites/{code}`, `users/{uid}` | ALLOW | Dokumen terbentuk lengkap, role coordinator, joinOrder 1 | **PASS** |
| 2 | Pengguna biasa membuat membership coordinator untuk dirinya sendiri | `households/{hid}/members/{evilUid}` | DENY | Ditolak `permission-denied` | **PASS** |
| 3 | Pengguna membuat membership member tanpa kode undangan sah | `households/{hid}/members/{evilUid}` | DENY | Ditolak `permission-denied` | **PASS** |
| 4 | Pengguna bergabung dengan kode undangan valid | `households/{hid}/members/{uid}`, `invites/{code}`, `users/{uid}` | ALLOW | Bergabung sukses, role member, joinOrder 2, counter naik | **PASS** |
| 5 | Pengguna mengubah role sendiri menjadi coordinator | `households/{hid}/members/{dindaUid}` (update) | DENY | Ditolak `permission-denied` | **PASS** |
| 6 | Pengguna mengubah role pengguna lain | `households/{hid}/members/{targetUid}` (update) | DENY | Ditolak `permission-denied` | **PASS** |
| 7 | Pengguna mengubah `householdId` profil tanpa operasi join sah | `users/{strangerUid}` (update/set) | DENY | Ditolak `permission-denied` | **PASS** |
| 8 | Pengguna mengubah `memberCount` secara langsung | `invites/{code}` (update) | DENY | Ditolak `permission-denied` | **PASS** |
| 9 | Pengguna mengubah `householdId` pada invite | `invites/{code}` (update) | DENY | Ditolak `permission-denied` | **PASS** |
| 10 | Pengguna nonanggota membaca data privat rumah | `transactions`, `debts`, `households/{hid}` | DENY | Ditolak `permission-denied` | **PASS** |
| 11 | Pengguna nonanggota membaca daftar anggota | `households/{hid}/members` (list) | DENY | Ditolak `permission-denied` | **PASS** |
| 12 | Pengguna membaca kode undangan tertentu yang valid untuk join | `invites/{code}` (get) | ALLOW | Data rumah dan nama kontrakan berhasil dibaca | **PASS** |
| 13 | Pengguna melakukan list seluruh dokumen invites | `invites` (list/query) | DENY | Ditolak `permission-denied` | **PASS** |
| 14 | Pengguna membuat membership ganda | `households/{hid}/members/{uid}` | DENY | Ditolak di layer domain & `permission-denied` | **PASS** |
| 15 | Pengguna tidak terautentikasi membaca atau menulis data privat | Seluruh koleksi privat | DENY | Ditolak `permission-denied` | **PASS** |
| 16 | Uji Operasi Paralel & Konkurensi | Multi-user sequential/concurrent join | INTEGRITY | Urutan `joinOrder` [1, 2, 3, 4] berurutan tanpa tabrakan | **PASS** |

---

## 7. HASIL REGRESSION TESTS

Pengujian regresi dilakukan terhadap seluruh modul aplikasi yang sudah ada:

- **Unit & Widget Tests:**
  `flutter test test/core/ test/features/ test/shared/ test/widget_test.dart`
  Hasil: **60/60 test passed (100% lulus)**.
- **Firebase Auth Emulator Integration Tests:**
  `flutter test test/integration/firebase_auth_emulator_test.dart`
  Hasil: **6/6 test passed (100% lulus)**.
- **Firebase Auth SDK Emulator Integration Tests:**
  `flutter test integration_test/auth_sdk_emulator_test.dart -d emulator-5554`
  Hasil: **4/4 test passed (100% lulus)**.
- **Household & Security Integration Tests (Emulator Android API 37):**
  `flutter test integration_test/household_emulator_integration_test.dart -d emulator-5554`
  Hasil: **16/16 test passed (100% lulus)**.
- **Linting & Typecheck:**
  `flutter analyze`
  Hasil: **0 issues found (Clean)**.
- **Code Formatting:**
  `dart format .`
  Hasil: **Semua file terformat sesuai standar Dart**.

---

## 8. BUILD VALIDATION

- Perintah: `flutter build apk --debug`
- Status: **BERHASIL** (`√ Built build\app\outputs\flutter-apk\app-debug.apk`)
- Environment SDK: Android 17 (API 37), OpenJDK 25, Flutter 3.47.9 / Dart 3.13.7.

---

## 9. FILE BARU DAN BERUBAH

1. `firestore.rules` — Penguatan aturan keamanan Firestore (coordinator authorization binding, join verification via invite code, user profile protection, pencegahan enumerasi invites, deny update roles).
2. `firebase.json` — Konfigurasi host emulator `0.0.0.0` untuk koneksi Android Emulator.
3. `lib/features/household/data/datasources/household_remote_data_source.dart` — Validasi status kontrakan aktif pada pembuatan rumah dan preservasi pesan `ServerException` pada transaksi.
4. `integration_test/household_emulator_integration_test.dart` — Suite tes integrasi menyeluruh mencakup 15 skenario keamanan wajib dan uji operasi paralel konkurensi pada Android Emulator.
5. `docs/reports/TASK_3_2_R_SECURITY_REMEDIATION_REPORT.md` — Laporan resmi audit dan remediasi keamanan.

---

## 10. BLOCKERS DAN KEPUTUSAN TERBUKA

- **Status Task 3.2-R:** **SELESAI (PASS)**.
- **Blocker:** Tidak ada blocker teknis yang tersisa untuk Task 3.2-R.
- **Status Task 3.3:** Sesuai instruksi dan batas kerja, Task 3.3 **BELUM DIKERJAKAN** dan menunggu persetujuan/evaluasi pemilik proyek sebelum dilanjutkan.
