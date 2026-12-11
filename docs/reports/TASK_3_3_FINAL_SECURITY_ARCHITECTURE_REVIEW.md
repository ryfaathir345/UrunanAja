# LAPORAN TASK 3.3-P5 — FINAL SECURITY ARCHITECTURE REVIEW & DECISION READINESS

**Proyek:** UrunanAja (`com.urunanaja.app`)  
**Dokumen:** `docs/reports/TASK_3_3_FINAL_SECURITY_ARCHITECTURE_REVIEW.md`  
**Tahap:** Final Security Architecture Review & Technical Corrections (Task 3.3-P5)  
**Status:** **ANALYSIS & DOCUMENTATION ONLY — IMPLEMENTATION NOT APPROVED**  
**Tanggal:** 15 November 2026  
**Referensi Utama:** `PRD.md`, `DESIGN.md`, `DECISIONS.md`, `AGENTS.md`, Dokumentasi Resmi Firebase Security Rules v2, Evaluasi Owner Task 3.3-P4  

---

## 1. RIWAYAT REVISI & KOREKSI P5 (CHANGELOG)

Laporan P5 ini merevisi dan menyempurnakan dokumen P4 dengan koreksi faktual berikut:

1. **Koreksi Sintaks `Map.keys()` dan `hasOnly()`:**  
   Mengoreksi kekeliruan analisis P4 yang mengklaim `.toSet().hasOnly()` wajib pada `keys()`. Berdasarkan dokumentasi resmi Firebase, `Map.keys()` mengembalikan `rules.List`, dan `rules.List` secara bawaan mendukung metode `.hasOnly(list)`. Oleh karena itu, ekspresi `request.resource.data.keys().hasOnly([...])` adalah sintaks resmi dan valid. Fungsi `toSet()` diklarifikasi peruntukannya, yaitu untuk mengonversi List menjadi Set guna memverifikasi keunikan elemen (seperti pada `participantUids`).
2. **Koreksi Lingkup Jaminan `!exists()` dan `existsAfter()`:**  
   Membatasi kesimpulan klausul ini murni pada pencegahan *late debt injection* (mencegah penambahan debt baru pada transaksi yang sudah ada sebelumnya di database). Menghapus klaim berlebihan bahwa klausul tersebut menjamin kelengkapan seluruh debt atau kebenaran pembagian share.
3. **Koreksi Pernyataan Jaminan Server-Authoritative:**  
   Menghapus klaim absolut "100% jaminan" pada Opsi B. Menjelaskan secara objektif bahwa kontrol validasi terpusat pada backend tepercaya efektif jika dan hanya jika: implementasi logika server bebas bug, seluruh input divalidasi ketat, pembuatan dokumen dilakukan secara atomik melalui Admin SDK, direct-write dari client dinonaktifkan total, dan pengujian integrasi memadai.
4. **Koreksi Analisis Biaya & Kuota Firebase:**  
   Menghapus simplifikasi bahwa Opsi A selalu "Rp0". Menjelaskan batasan kuota harian pada paket Firebase Spark, mekanisme penagihan paket Firebase Blaze, ketentuan wajib Blaze untuk deployment Cloud Functions pada cloud produksi, serta pemanfaatan Firebase Local Emulator Suite untuk pengujian lokal tanpa biaya.
5. **Penilaian Ulang Objektif Opsi A (Client Atomic Write):**  
   Menyatakan secara eksplisit bahwa Client Atomic Write tidak dapat menjamin seluruh integritas bisnis terhadap client yang dimodifikasi (*rogue client*). Jika dipilih untuk MVP, arsitektur ini dicatat sebagai kompromi teknis dengan risiko residual yang disadari, bukan arsitektur anti-manipulasi mutlak.

---

## 2. AUDIT KEAMANAN DETAIL (TRANSAKSI, DEBT, RULES SINTAKS, STORAGE)

### A. Validasi Transaksi: Firestore Rules vs Domain Layer

| Aspek Validasi Transaksi | Dapat Ditegakkan Firestore Rules? | Mekanisme / Alasan Batasan Teknis | Lokasi Penegakan Utama |
|---|:---:|---|:---:|
| **1. Seluruh peserta adalah anggota household sah** | **TIDAK** | Firestore Rules tidak memiliki perulangan dinamis (`for`, `forEach`, `every`). Rules tidak dapat mengeksekusi `exists(/members/$(p.uid))` untuk setiap elemen dalam list peserta yang panjangnya arbitrer (2–20 orang). | **Domain Layer / Trusted Backend** |
| **2. UID peserta tidak duplikat** | **YA** | Menggunakan field pembantu `participantUids` (`list of string`) dengan aturan: `request.resource.data.participantUids.toSet().size() == request.resource.data.participantUids.size()`. | **Firestore Security Rules** |
| **3. `participantUids` konsisten dengan `participants`** | **TIDAK** | Rules tidak dapat mengekstrak properti `uid` dari list of map `participants` untuk dicocokkan satu per satu dengan elemen `participantUids`. Client yang dimodifikasi dapat memalsukan isi list map. | **Domain Layer / Trusted Backend** |
| **4. Struktur setiap peserta valid (`uid` & `share`)** | **TIDAK** | Rules tidak dapat memvalidasi skema elemen individual di dalam list of map secara dinamis tanpa hardcode indeks tetap (`[0]`, `[1]`, dst). | **Domain Layer / Trusted Backend** |
| **5. Nilai share berupa integer & non-negatif** | **TIDAK** | Terbentur ketiadaan fungsi iterasi list of map. | **Domain Layer / Trusted Backend** |
| **6. Total seluruh share sama dengan `amountTotal`** | **TIDAK** | Firestore Rules **tidak memiliki fungsi agregasi numerik** (`sum`, `reduce`, atau math loop). Rules tidak dapat menjumlahkan nominal share peserta untuk diverifikasi terhadap `amountTotal`. | **Domain Layer / Trusted Backend** |
| **7. Payer merupakan anggota household sah** | **YA** | Evaluasi dokumen tunggal: `exists(/databases/$(database)/documents/households/$(hid)/members/$(request.resource.data.payerUid))`. | **Firestore Security Rules** |
| **8. Relasi Payer-Peserta mengikuti OPN-019** | **PARSIAL** | Tergantung keputusan OPN-019. Jika Opsi B (wajib share $>0$), Rules hanya bisa memeriksa secara global jika ada field khusus, bukan dari list map dinamis. | **Domain Layer / Trusted Backend** |

---

### B. Validasi Debt: Firestore Rules vs Domain Layer

| Aspek Validasi Debt | Dapat Ditegakkan Firestore Rules? | Mekanisme / Alasan Batasan Teknis | Lokasi Penegakan Utama |
|---|:---:|---|:---:|
| **1. `fromUid` benar-benar peserta transaksi** | **YA** | Evaluasi keanggotaan list: `request.resource.data.fromUid in getAfter(/.../transactions/$(txId)).data.participantUids`. | **Firestore Security Rules** |
| **2. `toUid` sama dengan `payerUid`** | **YA** | `request.resource.data.toUid == getAfter(/.../transactions/$(txId)).data.payerUid`. | **Firestore Security Rules** |
| **3. `amount` sama persis dengan share peserta** | **TIDAK** | Rules tidak dapat mencari objek map di dalam list `participants` berdasarkan `uid == fromUid` lalu membaca nilai `share`-nya. Client jahat dapat menyuntikkan nominal debt yang berbeda dari share di transaksi. | **Domain Layer / Trusted Backend** |
| **4. Peserta share nol tidak memiliki debt** | **PARSIAL** | Rules dapat menolak `amount <= 0`, namun tidak tahu apakah peserta tersebut seharusnya mendapat share nol atau tidak berdasarkan kalkulasi split. | **Domain Layer / Trusted Backend** |
| **5. Payer tidak memiliki self-debt** | **YA** | `request.resource.data.fromUid != request.resource.data.toUid` dan `toUid == payerUid`. | **Firestore Security Rules** |
| **6. Debt tidak dibuat tanpa transaksi induk baru** | **YA** | `!exists(/.../transactions/$(txId)) && existsAfter(/.../transactions/$(txId))`. Menjamin transaksi induk baru tercipta di batch yang sama. | **Firestore Security Rules** |
| **7. Debt tidak dibuat ulang / disuntikkan terlambat** | **YA** | `!exists(...)` memeriksa status sebelum batch. Transaksi lama yang sudah tersimpan akan menggagalkan penambahan debt baru belakangan. | **Firestore Security Rules** |
| **8. Anti-manipulasi nominal debt** | **TIDAK** | Rules tidak dapat memverifikasi nominal debt terhadap list map peserta di transaksi. | **Domain Layer / Trusted Backend** |
| **9. Seluruh debt wajib terbentuk (Completeness)** | **TIDAK** | Firestore Rules mengevaluasi dokumen secara terisolasi. Dokumen transaksi **tidak dapat menghitung mundur jumlah dokumen debt** yang disertakan dalam batch. Client jahat bisa sengaja menghilangkan salah satu debt peserta. | **Domain Layer / Trusted Backend** |

---

### C. Verifikasi Sintaks Firestore Security Rules (Koreksi Resmi)

Berdasarkan dokumentasi resmi Google Cloud Firestore Security Rules (Rules version 2):

1. **`List.hasOnly()` dan `Map.keys()`:**
   - **Status:** **VALID TANPA `.toSet()`**.
   - `request.resource.data.keys()` mengembalikan tipe `rules.List` berisi daftar string nama field.
   - Tipe `rules.List` pada Firestore Rules v2 memiliki metode `.hasOnly(list)`.
   - Oleh karena itu, ekspresi:
     ```firestore
     request.resource.data.keys().hasOnly(['field1', 'field2', ...])
     ```
     adalah sintaks resmi yang valid dan didukung penuh tanpa perlu memanggil `.toSet()`.
2. **Fungsi Sebenarnya dari `.toSet()`:**
   - `rules.List.toSet()` mengonversi List menjadi `rules.Set` (himpunan unik).
   - Penggunaan utama `.toSet()` dalam konteks ini adalah **memeriksa keunikan elemen**:
     ```firestore
     request.resource.data.participantUids.toSet().size() == request.resource.data.participantUids.size()
     ```
     Jika ada UID duplikat dalam list, ukuran Set akan lebih kecil dari ukuran List aslinya, sehingga evaluasi menghasilkan `false` dan request ditolak.
3. **`exists()`, `existsAfter()`, dan `getAfter()`:**
   - **Status:** **VALID**.
   - `exists()` memeriksa keberadaan dokumen sebelum request; `existsAfter()` dan `getAfter()` memeriksa status dokumen setelah atomic batch dieksekusi.
   - Klausul:
     ```firestore
     !exists(/databases/$(database)/documents/households/$(hid)/transactions/$(request.resource.data.transactionId)) &&
     existsAfter(/databases/$(database)/documents/households/$(hid)/transactions/$(request.resource.data.transactionId))
     ```
     secara akurat menjamin bahwa debt hanya dapat dibuat bersama transaksi induk yang **baru lahir pada batch yang sama**.
4. **`request.time`:**
   - **Status:** **VALID**.
   - `request.time` menghasilkan `rules.Timestamp` waktu evaluasi request di server.
   - Aturan `request.resource.data.paidMarkedAt == request.time` dan `request.resource.data.confirmedAt == request.time` secara efektif mencegah manipulasi tanggal dari client karena mewajibkan penggunaan `FieldValue.serverTimestamp()`.
5. **`diff().affectedKeys()`:**
   - **Status:** **VALID**.
   - `request.resource.data.diff(resource.data).affectedKeys()` mengembalikan `rules.Set` field yang berubah, mendukung metode `.hasOnly([...])`.
6. **Batas Akses Dokumen (Resource Call Limits):**
   - Batas resmi: Maksimal **10 panggilan pembacaan dokumen** (`get`, `exists`, `getAfter`, `existsAfter`) per evaluasi aturan dokumen.
   - Evaluasi transaksi: 1 pembacaan (`exists(members/payerUid)`).
   - Evaluasi debt: 4 pembacaan (`exists(fromUid)`, `exists(toUid)`, `exists(txId)`, `getAfter(txId)`).
   - Seluruh evaluasi berada jauh di bawah batas 10 pembacaan dokumen per request.

---

### D. Audit Storage Security Rules

Rancangan Storage Rules untuk Task 3.3:

```firestore
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    match /{allPaths=**} {
      allow read, write: if false;
    }

    match /households/{hid}/receipts/{fileName} {
      // 1. Otorisasi Keanggotaan Household via Cross-Service Firestore Read
      allow read: if request.auth != null &&
        firestore.exists(/databases/(default)/documents/households/$(hid)/members/$(request.auth.uid));

      // 2. Pembatasan Upload Struk
      allow write: if request.auth != null &&
        firestore.exists(/databases/(default)/documents/households/$(hid)/members/$(request.auth.uid)) &&
        request.resource.size <= 512000 &&
        request.resource.contentType == 'image/jpeg' &&
        fileName.matches('^[a-zA-Z0-9_.-]+$');
    }
  }
}
```

#### Batasan Realistis Storage Rules:
1. **Ketiadaan Validasi Hubungan Struk-Transaksi:**  
   Karena file struk harus diunggah terlebih dahulu untuk memperoleh konfirmasi upload sebelum transaksi Firestore dibuat, dokumen transaksi **belum ada** di database saat upload Storage berlangsung. Storage Rules tidak dapat memvalidasi apakah file yang diunggah benar-benar akan dirujuk oleh transaksi.
2. **Ketiadaan Transaksi Atomik Lintas Layanan:**  
   Firebase Storage dan Cloud Firestore adalah dua sistem terpisah tanpa protokol Two-Phase Commit (2PC). Jika aplikasi terhenti mendadak (force-close, kehilangan daya) tepat setelah upload Storage berhasil tetapi sebelum batch Firestore dikirim, file struk akan tertinggal sebagai **orphan file**.
3. **Pembersihan Client Bersifat Best-Effort:**  
   Mekanisme penghapusan file di blok `catch` client (`storageRef.delete()`) hanya berjalan jika aplikasi masih aktif dan jaringan tersedia. Eliminasi file orphan secara absolut membutuhkan backend cleaner terjadwal atau Storage Lifecycle policy pasca-MVP.

---

## 3. PERBANDINGAN KOMPARATIF ARSITEKTUR

### Opsi A — Client Atomic Write
- **Alur Kerja:** Flutter client memvalidasi data via Domain Layer, menyusun `WriteBatch` (1 transaksi + $N$ debts), dan menulis langsung ke Firestore SDK.
- **Tingkat Perlindungan:** Mengandalkan Firestore Security Rules untuk integritas relasi dasar (payer sah, no self-debt, ID deterministik, timestamp server) dan Domain Layer Dart untuk validasi bisnis (total share, kelengkapan debt, nominal share).
- **Residual Risk:** Client yang dimodifikasi (modded APK / reverse engineering) dapat melewati validasi Domain Layer dan menulis transaksi dengan debt yang tidak lengkap atau nominal yang tidak seimbang.

### Opsi B — Server-Authoritative Write (Cloud Functions)
- **Alur Kerja:** Flutter client mengirimkan payload DTO ke Cloud Function HTTPS Callable (`createExpense`). Backend Node.js (Firebase Admin SDK) memvalidasi keanggotaan seluruh peserta, menjumlahkan share, memastikan integritas matematika, lalu menulis transaksi dan seluruh debt secara atomik.
- **Tingkat Perlindungan:** Sangat tinggi terhadap client manipulatif karena penulisan langsung dari client ke `transactions` dan `debts` dinonaktifkan total (`allow write: if false;`).
- **Prasyarat Efektivitas:** Keamanan backend tepercaya hanya terjamin jika:
  1. Implementasi logika server benar dan bebas celah logika.
  2. Seluruh parameter input divalidasi secara ketat di server.
  3. Pembuatan transaksi dan seluruh debt dieksekusi dalam satu transaksi atomik Admin SDK.
  4. Seluruh celah direct-write dari client di Rules ditutup rapat.
  5. Pengujian integrasi backend dan error-handling memadai.

---

## 4. MATRIKS PERBANDINGAN KEPUTUSAN ARSITEKTUR

| Aspek | Opsi A: Client Atomic Write | Opsi B: Server-Authoritative Write |
|---|---|---|
| **Integritas Total Share** | Ditegakkan di Domain Layer; Rules tidak dapat menjumlahkan array. | Ditegakkan terpusat di server sebelum dokumen ditulis. |
| **Validasi Seluruh Peserta** | Rules memvalidasi `payerUid`; peserta divalidasi di Domain Layer. | Seluruh peserta divalidasi keanggotaannya via Admin SDK. |
| **Validasi Nominal Debt** | Rules tidak dapat mencocokkan share dari list of maps ke debt. | Dihitung dan dipetakan langsung oleh server. |
| **Kelengkapan Debt (Completeness)** | Tidak dapat dijamin Rules (tidak ada reverse-count di database). | Dipastikan lengkap melalui loop transaksi di server. |
| **Ketahanan terhadap Rogue Client** | **Rentan**. Client yang dimodifikasi dapat menyuntikkan data cacat. | **Kuat**. Direct-write client ditolak total oleh Rules. |
| **Kompleksitas Implementasi** | **Rendah-Sedang**. Cukup kode Dart (Clean Architecture) + Unit tests. | **Tinggi**. Membutuhkan Cloud Function Node.js/TS, DTO, dan testing backend. |
| **Biaya Operasional & Kuota** | **Paket Spark (Gratis)** selama dalam kuota harian (50rb read, 20rb write/hari). | **Memerlukan Blaze (Pay-as-you-go)** untuk deploy Cloud Functions produksi. *(Lokal Emulator gratis)*. |
| **Kesesuaian Target MVP** | **Sesuai**. Memenuhi batasan waktu dan larangan aktivasi billing (`DEC-010`, `DEC-014`). | Kurang sesuai untuk batas MVP; disarankan untuk fase pasca-MVP. |

---

## 5. KLASIFIKASI PENILAIAN TEKNIS OPSI A

Untuk mencegah kesalahpahaman, disimpulkan secara tegas:
> **Client Atomic Write BUKAN arsitektur yang aman mutlak terhadap manipulasi client.**

Jika pemilik proyek memilih Opsi A untuk rilis MVP, keputusan tersebut merupakan **kompromi arsitektural sadar risiko** dengan rasional:
1. Target pengguna MVP adalah mahasiswa/anak kos yang tergabung dalam satu rumah kontrakan melalui kode undangan (lingkungan sosial saling kenal).
2. Transparansi pencatatan pada Beranda (`SCR-04`) dan Riwayat (`SCR-09`) memberikan kontrol sosial langsung jika ada nominal atau utang yang tidak wajar.
3. Menghindari aktivasi paket Firebase Blaze dan menjaga kompleksitas proyek tetap terkelola dalam batas waktu pengerjaan.

---

## 6. STATUS KEPUTUSAN PEMILIK PROYEK (RESOLVED PADA TASK 3.3-P6)

Keputusan resmi pemilik proyek telah ditetapkan pada Task 3.3-P6 (16 November 2026):

### 1. Pilihan Arsitektur Task 3.3 (`DEC-019`):
- **Ditetapkan: Opsi A (Client Atomic Write)** untuk MVP.
- Menggunakan Firestore `WriteBatch` atomik untuk transaksi induk dan seluruh dokumen debt terkait.
- Validasi bisnis penuh ditegakkan di Domain Layer.
- Firestore Security Rules memvalidasi otorisasi, pencegahan late debt injection (`!exists` & `existsAfter`), keunikan UID peserta, dan timestamp server.
- Risiko residual manipulasi client modifikasi diterima secara sadar sebagai kompromi MVP lingkungan kos tertutup.
- Pendekatan Server-Authoritative via Cloud Functions ditunda ke pasca-MVP tanpa aktivasi Firebase Blaze (`DEC-010`).

### 2. Keputusan `OPN-019` (`DEC-020`):
- **Ditetapkan: Opsi A**. Status `OPN-019` resmi `RESOLVED`.
- Pembayar utama diperbolehkan memiliki share Rp 0 pada custom split (murni menalangi / full reimbursement).
- Pembayar utama wajib selalu tercantum sebagai peserta (`participants`) dan sebagai `payerUid` di transaksi.
- Pada mode equal split, pembayar wajib ikut serta dalam pembagian.
- Akumulasi total seluruh share peserta wajib tepat sama dengan `amountTotal`.
- Peserta dengan share Rp 0 tidak dibuatkan dokumen debt. Dilarang membuat dokumen debt Rp 0.
- Pembayar utama tidak pernah memiliki utang kepada dirinya sendiri (*no self-debt*).
- Selisih pembulatan equal split dibebankan kepada pembayar utama.

---

## 7. KESIMPULAN & STATUS AKHIR

- Seluruh koreksi faktual dokumentasi Firebase telah diintegrasikan pada dokumen ini.
- Batasan kemampuan Firestore Rules dan Storage Rules telah dipaparkan secara presisi.
- Keputusan arsitektur dan OPN-019 telah dikunci secara resmi melalui `DEC-019` dan `DEC-020` di `DECISIONS.md`.
- Tidak ada modifikasi kode sumber aplikasi (`lib/`), `firestore.rules`, `storage.rules`, dependensi (`pubspec.yaml`), maupun konfigurasi proyek.

**STATUS: DOKUMENTASI FINAL SELESAI — IMPLEMENTASI BELUM DIMULAI (MENUNGGU PERSETUJUAN RESMI OWNER).**  
Coding agent BERHENTI dan menunggu persetujuan resmi pemilik proyek untuk memulai pengerjaan kode Task 3.3.
