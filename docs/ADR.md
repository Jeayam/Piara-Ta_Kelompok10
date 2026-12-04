## ADR-1: Struktur Direktori Proyek
Author: Jonathan Adriel Livanno

**Context:** Menentukan susunan folder dan penempatan file proyek Flutter **PiaraKu** untuk pengerjaan oleh 3 anggota tim (`NFR-GIT-01`). Struktur folder yang telah dibuat menggunakan arsitektur MVVM satu arah (`NFR-ARS-01`), isolasi layer UI dari Data/UseCase (`NFR-ARS-02`), perakitan *single-instance* terpusat (`NFR-ARS-04`), pemisahan kontrak dan implementasi repository (`NFR-ARS-05`, `NFR-ARS-06`), pemusatan konstanta (`NFR-ARS-10`), serta isolasi pengujian unit (`NFR-TST-01`).

**Decision:**
Menggunakan struktur **Hybrid Layer-First** di bawah `lib/` (pemisahan layer arsitektur di tingkat atas, pengelompokan fitur di dalam `lib/ui/`) dan `test/`.

**Rationale:**
Mengacu pada *Official Flutter Architecture Guide* (*Separation of Concerns*) dan *Dependency Inversion Principle* (Robert C. Martin), pemisahan layer di tingkat atas (`domain`, `data`, `ui`) menjaga lapisan bisnis terpusat tanpa *import* silang dan mudah diaudit (`NFR-ARS-02`), sementara pemecahan fitur di dalam `lib/ui/` menyatukan pasangan `Screen`–`ViewModel` dan mencegah konflik *merge* Git (`NFR-GIT-01`).

**Rejected alternative:**
1. **Full Feature-First (`lib/features/<fitur>/{ui,domain,data}`):** Ditolak karena aturan PiaraKu banyak melintasi modul (misal ekspedisi mengakses pet, jam, dompet, tas), memicu *import* silang yang rumit dan menyulitkan isolasi *fake repository*.
2. **Pure Layer-First (`lib/ui/screens/`, `lib/ui/view_models/`):** Ditolak karena file 3 anggota menumpuk di satu folder (rawan bentrok Git) dan memisahkan `Screen` dari pasangan `ViewModel`-nya.

**Consequences:**
* **Biaya:** Jumlah folder dan file *boilerplate* bertambah (`abstract` + `*_impl.dart`).
* **Lebih mudah:** Audit dependensi (`NFR-ARS-02`), pembagian wilayah kerja Git (`NFR-GIT-01`), navigasi pasangan `Screen`–`ViewModel`, serta pembuatan *fake repository* terpusat di `test/`.
* **Lebih sulit:** Menambah satu fitur baru membutuhkan navigasi lintas beberapa folder dibanding satu folder tunggal.

## ADR-2: Pemusatan Konstanta Aturan & Metadata Item di Domain
Author: Jonathan Adriel Livanno

**Context:**
Menentukan penyimpanan seluruh angka aturan game, parameter twist (`TW-08`, `TW-11`), serta referensi ID dan harga dasar item untuk inisialisasi awal (`S0`) dan kompensasi tas penuh (`FR-EKS-05`), tanpa melanggar batas layer (`NFR-ARS-01`), larangan modifikasi service (`Section 2.3`), dan definisi tunggal aturan (`NFR-ARS-10`).

**Decision:**
Membuat kelas `GameRules` (`lib/domain/constants/game_rules.dart`) berkonstruktor privat (`GameRules._()`) berisi konstanta `static const` dengan satuan waktu seragam berbasis per jam (`agePerHour = 1`, efek rumah/tidur/ekspedisi per jam sesuai `FR-WKT-03`), konvensi tanda eksplisit (`+/-`) untuk perubahan stat, serta mendefinisikan ulang ID dan harga dasar ke-5 item dari `ShopService`.

**Rationale:**
Mengacu pada *Official Flutter Architecture Guide* (*Separation of Concerns*) dan *Single Source of Truth* (Orlova et al., *Flutter Design Patterns and Best Practices*, Bab 6), lapisan `domain` harus bebas dari ketergantungan lapisan `data` (`ShopService`) dan seluruh aturan harus terpusat dalam satuan waktu yang konsisten agar bebas latensi serta risiko gagal jaringan 10%.

**Rejected alternative:**
Mengambil harga dasar item langsung dari `ShopService.fetchCatalog()` atau memuat aturan dari konfigurasi/API luar, ditolak karena melanggar arah dependensi (`NFR-ARS-01`), bertentangan dengan sifat aplikasi lokal luring (`Section 2.1`), serta berisiko gagal 10% saat klaim hadiah ekspedisi (`FR-EKS-05`).

**Consequences:**
* **Biaya:** Duplikasi kecil 5 ID dan harga dasar item antara `GameRules` dan `ShopService`.
* **Lebih mudah:** Ubah aturan cukup di satu baris, bebas *magic number*, loop waktu per jam berjalan seragam, serta operasi `S0` dan `FR-EKS-05` berjalan instan tanpa risiko gagal jaringan.
* **Lebih sulit:** Jika harga dasar di `ShopService` berubah, konstanta di `GameRules` harus diperbarui manual.

---

## ADR-3: Model Pet Immutable dengan Derived Getters dan Auto-Clamping
Author: Jonathan Adriel Livanno

**Context:**
Merancang entitas `Pet` (`lib/domain/models/pet.dart`) agar stat selalu terkunci di `0–100` (`Section 3.3`), `status` dan `stage` tidak disimpan sebagai field (`NFR-ARS-08`), model bersifat *immutable* (`NFR-ARS-11`), serta `sickHours` (`FR-PET-09`) dan `lastVitaminDay` (`FR-PET-05`) ikut tersimpan saat aplikasi ditutup (`NFR-DAT-01`).

**Decision:**
Membuat kelas `Pet` beserta enum `PetStage` dan `PetStatus` dengan seluruh field `final`, metode `copyWith()` yang menerapkan `.clamp(0, 100)` pada `hunger`, `happiness`, dan `energy`, *computed getter* untuk `status` (evaluasi ketat berurutan dari atas ke bawah: `Sakit` $\rightarrow$ `Lapar` $\rightarrow$ `Lelah` $\rightarrow$ `Sehat` dengan `happiness < 10`), `stage`, dan `playCoinReward` (tanpa masuk `toJson()`), serta menyimpan `sickHours` dan `lastVitaminDay` langsung di objek `Pet`.

**Rationale:**
Berdasarkan *Official Flutter Architecture Guide* (*Immutable Data Models*) dan Bab 6 *Flutter Design Patterns and Best Practices* (Orlova et al., 2024), model *immutable* mencegah mutasi state tak terduga dan menghitung nilai turunan lewat *getter* menjamin *Single Source of Truth* tanpa risiko status usang (*stale state*).

**Rejected alternative:**
Menyimpan `status` dan `stage` sebagai field yang diperbarui manual di tiap `UseCase`, ditolak karena melanggar `NFR-ARS-08` dan rawan tidak sinkron saat stat berubah.

**Consequences:**
* **Biaya:** Setiap perubahan stat mengalokasikan objek `Pet` baru dan getter mengevaluasi syarat tiap kali diakses.
* **Lebih mudah:** Status, stage, dan hadiah koin bermain selalu sinkron dengan stat, angka stat mustahil keluar dari `0–100`, serta penghapusan pet kabur (`FR-PET-09`) otomatis membersihkan seluruh data terkait pet tersebut.
* **Lebih sulit:** Semua pembaruan data pet wajib melewati `copyWith()` (termasuk flag `clearLastVitaminDay` untuk mereset field nullable).