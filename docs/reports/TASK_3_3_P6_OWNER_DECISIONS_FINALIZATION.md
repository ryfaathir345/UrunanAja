# LAPORAN FINALISASI DOKUMENTASI & KEPUTUSAN PEMILIK PROYEK (TASK 3.3-P6)

**Proyek:** UrunanAja (`com.urunanaja.app`)  
**Task:** 3.3 — Expense Management  
**Tahap:** Task 3.3-P6 — Owner Decisions Documentation & Plan Finalization  
**Tanggal:** 16 November 2026  
**Status:** **DOKUMENTASI FINAL SELESAI — READY FOR IMPLEMENTATION APPROVAL**  
**Agent:** Antigravity  
**Mode Operasi:** **DOCUMENTATION ONLY — STRICTLY NO IMPLEMENTATION**

---

## 1. RINGKASAN EKSEKUTIF

Berdasarkan penetapan resmi dari Pemilik Proyek (Owner) pada tahap Task 3.3-P6, coding agent telah merampungkan sinkronisasi dan pembekuan seluruh dokumen tata kelola proyek tanpa melakukan modifikasi apa pun pada kode sumber aplikasi (`lib/`), berkas Firebase Security Rules (`firestore.rules`, `storage.rules`), dependensi proyek (`pubspec.yaml`), maupun konfigurasi environment.

Dokumen ini mendokumentasikan secara formal penguncian dua keputusan strategis:
1. **Decision A (Arsitektur Transaksi MVP):** Mengadopsi **Option A: Client Atomic Write** (Firestore `WriteBatch`) dengan validasi bisnis penuh pada Domain Layer dan penerimaan risiko residual secara eksplisit untuk MVP kos tertutup.
2. **Decision B (Resolusi OPN-019):** Mengadopsi **Option A**: Pembayar utama diperbolehkan memiliki share **Rp 0** pada mode custom split (kasus murni menalangi belanjaan), wajib tetap tercantum di `participants` dan `payerUid`, equal split wajib mengikutsertakan pembayar, akumulasi share wajib tepat sama dengan total pengeluaran, share Rp 0 tidak menghasilkan dokumen debt, tidak ada utang Rp 0, dan tidak ada self-debt.

---

## 2. KEPUTUSAN RESMI PEMILIK PROYEK YANG DITETAPKAN

### A. Decision A — Arsitektur Transaksi MVP (Opsi A: Client Atomic Write)
- **Mekanisme Penulisan:** Transaksi induk (`households/{hid}/transactions/{txId}`) dan seluruh dokumen utang anak (`households/{hid}/debts/{debtId}`) ditulis secara atomik melalui Firestore `WriteBatch`.
- **Lokasi Validasi Bisnis Utama:** Integritas finansial penuh (pencocokan jumlah share terhadap `amountTotal`, kesesuaian nominal setiap debt terhadap share peserta, dan jaminan pembuatan seluruh debt tanpa omisi) ditegakkan secara ketat pada **Domain Layer** aplikasi Flutter sebelum batch Firestore dikirimkan.
- **Peran Firestore Security Rules:** Rules memvalidasi otorisasi keanggotaan household (`isMember`), keabsahan pencatat (`createdBy == auth.uid`), keabsahan pembayar (`payerUid` anggota sah), keunikan UID peserta (`toSet().size()`), pencegahan injeksi utang susulan (*late debt injection* melalui `!exists` & `existsAfter`), serta integritas server timestamp (`request.time`).
- **Penundaan Komponen Backend:** Pendekatan Server-Authoritative via Cloud Functions secara sadar ditunda ke fase pasca-MVP.
- **Batasan Operasional:** Tidak mengaktifkan Firebase Blaze atau billing cloud pada rilis MVP (`DEC-010`).

### B. Decision B — Resolusi OPN-019 (Opsi A: Fleksibilitas Custom Split)
- **Custom Split (Pilih Anggota):** Pembayar utama (`payerUid`) diperbolehkan memiliki share **Rp 0**. Hal ini mengakomodasi skenario realistis anak kos di mana satu orang menalangi belanjaan kebutuhan pribadi anggota lain secara penuh (misalnya titip belanja makanan/barang).
- **Keanggotaan Peserta Transaksi:** Pembayar utama **wajib selalu tercantum** di dalam daftar `participants` dan sebagai `payerUid` pada dokumen transaksi induk untuk menjaga jejak audit yang transparan.
- **Equal Split (Bagi Rata):** Pada mode bagi rata kos bersama, pembayar utama **wajib selalu ikut serta** sebagai peserta aktif pembagian tagihan.
- **Keseimbangan Finansial:** Total akumulasi nilai share seluruh peserta wajib tepat sama $100\%$ dengan total transaksi (`amountTotal`):
  $$\sum_{i=1}^{n} \text{share}_i = \text{amountTotal}$$
- **Kebijakan Dokumen Utang (`debts`):** Peserta dengan share Rp 0 **tidak menghasilkan dokumen utang (`debts`)**. Dilarang keras membuat dokumen utang bernilai Rp 0 di Firestore.
- **Pencegahan Utang Diri Sendiri (*Anti Self-Debt*):** Dokumen utang tidak pernah dibuat untuk pembayar utama (`fromUid != toUid`).
- **Aturan Pembulatan Equal Split:** Selisih pembagian bulat integer ($\text{remainder}$) selalu dibebankan kepada pembayar utama:
  $$\text{share}_{\text{payer}} = \text{base} + \text{remainder}, \quad \text{share}_{\text{others}} = \text{base}$$

#### Contoh Kasus Custom Split Resmi:
- **Total Transaksi:** Rp 150.000
- **Pembayar Utama:** Anggota A
- **Daftar Peserta:**
  - Anggota A: share Rp 0
  - Anggota B: share Rp 75.000
  - Anggota C: share Rp 75.000
- **Verifikasi Total:** $0 + 75.000 + 75.000 = 150.000$ (Valid, sama persis dengan `amountTotal`).
- **Dokumen Debts yang Terbentuk dalam Batch:**
  1. `debts/{txId}_B`: `fromUid` = B, `toUid` = A, `amount` = 75.000, `status` = 'belum_bayar'
  2. `debts/{txId}_C`: `fromUid` = C, `toUid` = A, `amount` = 75.000, `status` = 'belum_bayar'
- **Catatan:** Dokumen debt untuk Anggota A tidak dibuat.

---

## 3. IDENTIFIKATOR DECISION LOG & STATUS KEPUTUSAN

Sesuai tata kelola proyek pada [DECISIONS.md](file:///d:/Tugas%20Kuliah/Mobile/UruranAja/DECISIONS.md), dua entri keputusan resmi baru telah dicatat dengan penomoran berurutan non-duplikat:

| ID Keputusan | Area | Status | Judul Keputusan |
|---|---|:---:|---|
| **DEC-019** | Arsitektur Transaksi MVP | `APPROVED` | Client Atomic Write dengan Kompromi Risiko Residual untuk MVP |
| **DEC-020** | Pembagian Tagihan (Split Bill) | `APPROVED` | Resolusi OPN-019: Relasi Pembayar dan Peserta Pembagian Pengeluaran |

### Status Akhir OPN-019
- **Status Sebelumnya:** `OPEN` (Menunggu Keputusan Resmi Pemilik Proyek).
- **Status Akhir:** **`RESOLVED` (oleh `DEC-020` pada 16 November 2026)**.
- **Rasional:** Opsi A dipilih karena memberikan fleksibilitas fungsional tertinggi bagi kebutuhan nyata mahasiswa perantau tanpa mengorbankan konsistensi skema Firestore.

---

## 4. DAFTAR DOKUMEN YANG DIPERIKSA DAN DIPERBARUI

Seluruh dokumen hierarki tata kelola proyek telah diperiksa dan diselaraskan:

1. **[DECISIONS.md](file:///d:/Tugas%20Kuliah/Mobile/UruranAja/DECISIONS.md):**
   - Dinaikkan ke **Versi 1.3.0** (Tanggal Rilis: 16 November 2026).
   - Menambahkan **`DEC-019`** (Arsitektur Transaksi Client Atomic Write MVP).
   - Menambahkan **`DEC-020`** (Resolusi OPN-019 Opsi A).
   - Memperbarui tabel Bagian 4: Menandai **`OPN-019`** sebagai `RESOLVED (oleh DEC-020)`.
   - Menambahkan catatan riwayat perubahan pada Bagian 7 (Changelog v1.3.0).

2. **[PRD.md](file:///d:/Tugas%20Kuliah/Mobile/UruranAja/PRD.md):**
   - **Tabel Fitur Layar (`SCR-07`):** Menyelaraskan teks aksi pelunasan 2-langkah (`Saya Sudah Bayar` $\rightarrow$ `Konfirmasi Diterima` sesuai `DEC-007` tanpa alur tolak/rollback pada MVP).
   - **Bab 6.C (Split Bill: P0-3):** Menambahkan aturan formal `DEC-020`, validasi equal split vs custom split, contoh resmi Rp 150.000, serta penolakan pembuatan debt Rp 0.
   - **Bab 6.E (Konfirmasi Pelunasan & Saldo: P0-5, P0-6):** Mempertegas alur 2 transisi sah (`belum_bayar` $\rightarrow$ `menunggu_konfirmasi` $\rightarrow$ `lunas`), menghapus referensi transisi rollback "Tolak" pada Rules MVP, mempertegas penghitungan saldo dinamis dari stream `debts`, dan mencatat arsitektur `DEC-019`.
   - **Bab 10 (Skema Database & Rules):** Menyelaraskan catatan arsitektur transaksi Firestore dengan `DEC-019` dan `DEC-020`.

3. **[TASK_3_3_PLAN_REVISION.md](file:///d:/Tugas%20Kuliah/Mobile/UruranAja/docs/reports/TASK_3_3_PLAN_REVISION.md):**
   - Memperbarui Bagian 6 (OPN-019) dari status `OPEN` menjadi `RESOLVED` dengan deskripsi resmi Opsi A dan contoh kasus Rp 150.000.
   - Menyelaraskan Bagian 12 (Kesimpulan & Status Akhir) dengan pengesahan `DEC-019` dan `DEC-020`.

4. **[TASK_3_3_FINAL_SECURITY_ARCHITECTURE_REVIEW.md](file:///d:/Tugas%20Kuliah/Mobile/UruranAja/docs/reports/TASK_3_3_FINAL_SECURITY_ARCHITECTURE_REVIEW.md):**
   - Memperbarui Bagian 6 dan Bagian 7 untuk mencatat penetapan resmi `DEC-019` dan `DEC-020`.

---

## 5. HASIL AUDIT KONSISTENSI LOGIKA BISNIS & ATURAN

Pemeriksaan konsistensi komprehensif dilakukan lintas dokumen untuk menjamin tidak ada kontradiksi aturan:

| Parameter Logika Bisnis | Status Konsistensi | Penjelasan Penegakan |
|---|:---:|---|
| **Pembayar Tercantum di Participants** | **KONSISTEN** | Pada dokumen transaksi induk, `payerUid` wajib selalu ada di daftar array `participants` (`DEC-020`). |
| **Share Rp 0 pada Custom Split** | **KONSISTEN** | Diizinkan khusus untuk pembayar utama pada custom split. Peserta lain wajib memiliki share positif (`DEC-020`). |
| **Pembayar Ikut Serta pada Equal Split** | **KONSISTEN** | Pada equal split, pembayar wajib selalu menjadi peserta aktif pembagian tagihan (`DEC-020`). |
| **Total Share == AmountTotal** | **KONSISTEN** | $\sum \text{share} == \text{amountTotal}$ divalidasi ketat di Domain Layer (`DEC-019`, `DEC-020`). |
| **Share Rp 0 Tidak Menghasilkan Debt** | **KONSISTEN** | Peserta dengan share 0 dilewati saat pembentukan dokumen debt (`DEC-020`). |
| **Dilarang Ada Debt Bernilai Rp 0** | **KONSISTEN** | Seluruh dokumen debt wajib memiliki `amount > 0` (`DEC-020`, Security Rules). |
| **Pencegahan Self-Debt** | **KONSISTEN** | Tidak ada debt dengan `fromUid == toUid` (`DEC-020`, Security Rules). |
| **Sisa Pembulatan Integer** | **KONSISTEN** | Sisa pembagian integer pada equal split selalu dibebankan kepada pembayar utama (`PRD.md`, `DEC-020`). |
| **Kalkulasi Saldo Dinamis** | **KONSISTEN** | Saldo utang-piutang dihitung secara reaktif dari agregasi koleksi `debts` (`status != 'lunas'`), bukan saldo statis (`PRD.md` Bab 6.E). |
| **Settlement Dua Transisi Sah** | **KONSISTEN** | Alur dikunci murni: `belum_bayar` $\rightarrow$ `menunggu_konfirmasi` $\rightarrow$ `lunas`. Tidak ada transisi tolak/rollback di Security Rules MVP. |

---

## 6. ANALISIS RISIKO RESIDUAL OPTION A (CLIENT ATOMIC WRITE)

Mengacu pada [TASK_3_3_FINAL_SECURITY_ARCHITECTURE_REVIEW.md](file:///d:/Tugas%20Kuliah/Mobile/UruranAja/docs/reports/TASK_3_3_FINAL_SECURITY_ARCHITECTURE_REVIEW.md), adopsi Option A membawa kompromi risiko residual yang disetujui secara sadar oleh pemilik proyek:

1. **Manipulasi oleh Modified/Rogue Client:**
   - **Karakteristik:** Firestore Security Rules tidak dapat melakukan agregasi matematis ($\sum \text{debts} == \text{amountTotal}$) atau iterasi dinamis pada subkoleksi.
   - **Risiko:** Pengguna teknis jahat yang membongkar APK dan mem-bypass Domain Layer dapat mengirim batch transaksi yang sengaja menghilangkan (*omit*) dokumen debt untuk rekan tertentu, atau menyuntikkan nominal debt yang tidak sesuai share.
   - **Mitigasi MVP:** Transparansi penuh pada UI Beranda dan Laporan di mana seluruh anggota dapat melihat rincian transaksi induk dan daftar peserta. Manipulasi data akan langsung terdeteksi secara sosial dalam lingkup rumah kontrakan tertutup (closed circle).
   - **Rencana Pasca-MVP:** Migrasi ke Server-Authoritative Cloud Functions setelah aktivasi paket Blaze disetujui (`DEC-010`).

2. **Risiko Orphan File di Firebase Storage:**
   - **Karakteristik:** Firebase Storage dan Cloud Firestore adalah dua sistem terpisah tanpa protokol two-phase commit (2PC) atomik lintas-layanan di sisi client.
   - **Risiko:** Jika aplikasi mengalami crash atau kehilangan daya baterai tepat setelah unggah foto struk berhasil tetapi sebelum batch Firestore tersimpan, berkas gambar akan tertinggal sebagai orphan di Storage.
   - **Mitigasi MVP:** Client menerapkan mekanisme *best-effort cleanup* (`storageRef.delete()`) saat menangkap exception penulisan Firestore.
   - **Rencana Pasca-MVP:** Implementasi Cloud Storage Object Lifecycle atau Cloud Function garbage collection harian.

---

## 7. DAFTAR FILE YANG DIUBAH / DIBUAT

Seluruh perubahan terbatas secara eksklusif pada berkas dokumentasi:

| No | Path Berkas | Status | Deskripsi Perubahan |
|---|---|:---:|---|
| 1 | `DECISIONS.md` | **MODIFIED** | Versi 1.3.0: Menambahkan `DEC-019` & `DEC-020`, menandai `OPN-019` sebagai `RESOLVED`, dan memperbarui changelog. |
| 2 | `PRD.md` | **MODIFIED** | Menyelaraskan alur split bill (`DEC-020`), alur settlement 2-tahap tanpa tolak, skema database, dan catatan arsitektur `DEC-019`. |
| 3 | `docs/reports/TASK_3_3_PLAN_REVISION.md` | **MODIFIED** | Memperbarui Bagian 6 (resolusi OPN-019 Opsi A) dan Bagian 12 (pengesahan `DEC-019` & `DEC-020`). |
| 4 | `docs/reports/TASK_3_3_FINAL_SECURITY_ARCHITECTURE_REVIEW.md` | **MODIFIED** | Memperbarui Bagian 6 dan Bagian 7 mencatat pengesahan `DEC-019` dan `DEC-020`. |
| 5 | `docs/reports/TASK_3_3_P6_OWNER_DECISIONS_FINALIZATION.md` | **CREATED** | Berkas laporan ini: Rekapitulasi final keputusan pemilik proyek dan kesiapan implementasi. |

---

## 8. KONFIRMASI KESELAMATAN KODE & ATURAN

Coding agent mengonfirmasi secara absolut bahwa selama pelaksanaan Task 3.3-P6:
- **TIDAK ADA** perubahan pada kode sumber aplikasi di folder `lib/`.
- **TIDAK ADA** perubahan pada berkas `firestore.rules`.
- **TIDAK ADA** perubahan pada berkas `storage.rules`.
- **TIDAK ADA** penambahan atau modifikasi dependensi pada `pubspec.yaml` atau `pubspec.lock`.
- **TIDAK ADA** pembuatan berkas Cloud Functions.
- **TIDAK ADA** aktivasi Firebase Blaze atau modifikasi konfigurasi cloud.
- **TIDAK ADA** eksekusi perintah `git commit` maupun `git push`.

---

## 9. STATUS TASK 3.3 SETELAH FINALISASI DOKUMENTASI

**STATUS: READY FOR IMPLEMENTATION APPROVAL**

Seluruh aspek perencanaan teknis, audit baseline, rancangan Security Rules, skema data transaksi-debt, otorisasi settlement dua tahap, penanganan foto struk, dan resolusi keputusan produk telah 100% tuntas, konsisten, dan terdokumentasi secara resmi.

---

## 10. HAL-HAL YANG MEMERLUKAN PERSETUJUAN RESMI PEMILIK PROYEK

Sebelum coding agent mulai menulis kode implementasi, pemilik proyek diminta memberikan konfirmasi tertulis untuk:
1. **Pemberian Persetujuan Resmi Implementasi (Implementation Approval):**  
   Memberikan izin eksplisit kepada coding agent untuk memulai penulisan kode Task 3.3 (dimulai dari pembaruan `firestore.rules`, model/DTO, repository, isolasi kompresi foto struk, domain usecase, provider Riverpod, hingga antarmuka pengguna Flutter Material Design 3).

---
*(Sesuai aturan kerja AGENTS.md dan batasan mutlak Task 3.3-P6, coding agent BERHENTI di sini dan menunggu instruksi persetujuan resmi implementasi dari pemilik proyek).*
