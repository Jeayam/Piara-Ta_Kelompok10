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

## ADR-3: Pola Rich Domain Model pada Layer Domain
Author: Mario Ekadharma P. Ladjo

**Context:** Menentukan penempatan logika bisnis murni entitas (`Pet.status`, `Pet.stage`, `InventoryItem.sellPrice`, `ShopItem.effectivePrice`, `RunningExpedition.remainingHours`) dalam arsitektur MVVM satu arah (`NFR-ARS-01`, `NFR-ARS-02`) yang dikerjakan 3 anggota lintas modul.

**Decision:**
Mengadopsi **Rich Domain Model** di `lib/domain/models/` untuk aturan bisnis murni (sinkron, deterministik, tanpa efek samping, dan hanya bergantung pada properti objek serta `GameRules`). Orkestrasi asinkron lintas repository tetap di `UseCase`, sedangkan state tampilan dan interaksi UI tetap di `ViewModel`.

**Rationale:**
Mengacu pada *Dependency Rule* (*Clean Architecture*), layer `domain` (`UseCase`) dilarang mengimpor `ViewModel`. Menempatkan aturan bisnis inti di Model menjadikannya *Single Source of Truth* yang langsung bisa dipakai seluruh `UseCase` dan `ViewModel` dari 3 modul tanpa duplikasi rumus.

**Rejected alternative:**
1. **Anemic Domain Model (Logika di `ViewModel`):** Ditolak karena `AdvanceTimeUseCase`, `StartExpeditionUseCase`, dan `BuyItemUseCase` tidak dapat mengakses `ViewModel`, memaksa penulisan ulang aturan yang sama di banyak tempat.
2. **Pemisahan DTO di `lib/data/dtos/`:** Ditolak karena menambah 8 file pemetaan (*boilerplate*) yang berlebihan untuk penyimpanan lokal `shared_preferences`.

**Consequences:**
- **Biaya:** Model di `lib/domain/models/` memuat serialisasi JSON (`toJson`/`fromJson`) sekaligus aturan bisnis murni.
- **Lebih mudah:** Menjaga konsistensi aturan bisnis lintas modul dan menguji logika entitas lewat unit test tanpa membuat `ViewModel` atau widget.
- **Lebih sulit:** Memerlukan disiplin tim agar model tetap steril dari operasi `async`, pemanggilan repository, maupun dependensi UI Flutter (`Color`, `BuildContext`).

## ADR-4: Penegakan Domain Invariant dan Deserialisasi Ketat pada Model Pet
Author: Mario Ekadharma P. Ladjo

**Context:** Menjamin integritas entitas `Pet` sesuai SRS: stat `0–100`, status `Sakit` (`hunger >= 80 || happiness <= 10`) dengan prioritas `Sakit -> Lapar -> Lelah -> Sehat`, serta kepemilikan spesies (`PetSpecies`) baik saat instansiasi baru maupun pemuatan save lokal (`NFR-DAT-01`).

**Decision:**
Menerapkan *clamping* `0–100` (`GameRules`) untuk `hunger`, `happiness`, dan `energy` langsung pada *initializer list* konstruktor `const Pet`. Field `species` (`enum PetSpecies`) bersifat `required` di konstruktor, sementara `Pet.fromJson()` memberi fallback `PetSpecies.cat` khusus jika key `'species'` bernilai `null` (save lama) dan melempar `FormatException` jika nilainya tidak dikenal atau bertipe invalid.

**Rationale:**
Mengacu pada prinsip *Always-Valid Domain Model* dan *Fail-Fast*, *clamping* di konstruktor menjamin stat legal dari semua jalur (`copyWith()`, `fromJson()`, maupun instansiasi langsung). Validasi ketat pada `fromJson()` mencegah data korup lolos secara diam-diam (*silent corruption*).

**Rejected alternative:**
1. **Clamping hanya di `copyWith()`/`UseCase`:** Ditolak karena stat ilegal masih bisa lolos lewat konstruktor langsung atau hasil deserialisasi.
2. **Fallback `orElse: () => PetSpecies.cat` untuk semua nilai di `fromJson()`:** Ditolak karena menyembunyikan save rusak atau typo key alih-alih mendeteksinya sejak awal.

**Consequences:**
- **Biaya:** `PetRepositoryImpl` wajib membungkus `Pet.fromJson()` dengan `try/catch` untuk menangani `FormatException`.
- **Lebih mudah:** Stat `0–100` terjamin otomatis di seluruh aplikasi, `copyWith()` lebih ringkas, dan compiler memaksa penentuan `species` saat membuat `Pet` baru.
- **Lebih sulit:** Pembuatan objek `Pet` di unit test wajib selalu mengisi parameter `species`.

## ADR-5: Enkapsulasi Persistensi Lokal via StorageService dengan Key Terisolasi
Author: Jevlin Misael Chandra

**Context:** Seluruh 7 repository memerlukan penyimpanan lokal via `shared_preferences` (`NFR-DAT-01`), termasuk fitur reset game. Pengerjaan paralel 3 anggota berisiko memicu bentrok nama key, kegagalan simpan diam-diam (*silent failure*), serta terhapusnya data di luar cakupan aplikasi saat reset.

**Decision:**
Membungkus `SharedPreferences` di `lib/data/services/storage_service.dart` dengan konstanta key terpusat (`allKeys`). Method `clearAll()` menghapus hanya daftar `allKeys` secara iteratif via `_prefs.remove(key)`. Semua operasi tulis mengembalikan `Future<bool>`, dan mutasi persisten (termasuk `PetRepository.selectPet()`) dibuat `Future<void>` dengan pengecekan `bool` di `RepositoryImpl` sebelum memperbarui memori dan memanggil `notifyListeners()`.

**Rationale:**
Mengacu pada prinsip *Encapsulation* dan *Single Responsibility Principle*, sentralisasi key mencegah typo dan tabrakan antar-modul, penghapusan selektif menjaga data non-PiaraKu tetap aman, dan validasi `bool` memastikan state memori serta UI (`Listenable`) selalu sinkron dengan disk.

**Rejected alternative:**
1. **Akses `SharedPreferences` langsung di tiap `RepositoryImpl`:** Ditolak karena menyebar string key di 7 file berbeda dan mempersulit *mocking* saat unit test.
2. **Menggunakan `_prefs.clear()` untuk reset game:** Ditolak karena bersifat destruktif terhadap preferensi lain di luar PiaraKu.

**Consequences:**
- **Biaya:** Menambah satu kelas *wrapper* `StorageService` dan mewajibkan `await` pada aksi persisten lokal seperti `selectPet()`.
- **Lebih mudah:** Mencegah bentrokan key antar-anggota, mengamankan operasi reset, dan mendeteksi kegagalan tulis sejak di layer repository.
- **Lebih sulit:** Setiap penambahan key baru wajib didaftarkan terlebih dahulu ke `StorageService` dan `allKeys`.

## ADR-6: Isolasi Service Eksternal dengan Model Domain Bertipe (ExpeditionRewardResult)
Author: Jevlin Misael Chandra

**Context:**
*Starter service* `ExpeditionService` (tidak boleh dimodifikasi sesuai SRS) mengembalikan hadiah klaim ekspedisi (`FR-EKS-05`) dalam bentuk `Map<String, dynamic>`. Kontrak `ExpeditionRepository` perlu meneruskan hasil tersebut ke `ClaimRewardUseCase` tanpa melanggar isolasi layer domain (`NFR-ARS-02`, `NFR-ARS-06`). Selain itu, hasil hadiah yang bersifat acak perlu dipertahankan agar proses klaim ulang setelah kegagalan atau aplikasi dimuat kembali tidak menghasilkan hadiah yang berbeda.

**Decision:**
Membuat model domain `ExpeditionRewardResult` (`coins`, `bonusItemId`, `hasBonusItem`) di `lib/domain/models/expedition_reward_result.dart` sebagai tipe kembalian `ExpeditionRepository.requestServerReward(String rewardId)`.

Seluruh pemetaan dari `Map<String, dynamic>` milik `ExpeditionService` diisolasi di `ExpeditionRepositoryImpl`.

Untuk menjaga konsistensi hasil klaim, hasil hadiah disimpan ke dalam properti `rewardResult` pada model `PendingReward` sebelum dikembalikan kepada pemanggil. Jika hasil hadiah sudah tersedia, repository menggunakan hasil yang tersimpan tanpa meminta hadiah acak baru dari `ExpeditionService`. Data tersebut juga diserialisasi ke SharedPreferences sehingga dapat dipulihkan setelah aplikasi dimuat kembali.

**Rationale:**
Mengacu pada pola *Anti-Corruption Layer* (*DDD*) dan *Compile-Time Type Safety*, pemetaan di repository melindungi `ClaimRewardUseCase` dari ketergantungan nama key JSON mentah milik `ExpeditionService` dan mencegah kesalahan key saat runtime.

Penyimpanan hasil hadiah pada `PendingReward` memastikan hasil acak tetap konsisten ketika proses klaim dicoba kembali atau aplikasi mengalami restart. Pemisahan ini juga mempertahankan tanggung jawab setiap layer: service menghasilkan hadiah, repository memetakan dan menyimpan hasil, sedangkan use case mengatur proses klaim.

**Rejected alternative:**
1. **Mengembalikan `Future<Map<String, dynamic>>` di kontrak repository:** Ditolak karena membocorkan struktur data mentah ke layer domain dan menghilangkan pengecekan tipe oleh compiler.
2. **Memodifikasi `ExpeditionService` langsung:** Ditolak karena melanggar batasan SRS terhadap file service bawaan.
3. **Menghasilkan ulang hadiah setiap kali klaim dicoba:** Ditolak karena dapat menghasilkan nilai hadiah berbeda ketika proses klaim diulang setelah kegagalan atau aplikasi dimuat kembali.

**Consequences:**
- **Biaya:** Menambah model domain `ExpeditionRewardResult`, properti `rewardResult` pada `PendingReward`, serta logika pemetaan dan persistensi hasil hadiah di `ExpeditionRepositoryImpl`.
- **Lebih mudah:** `ClaimRewardUseCase` tetap bersih, *type-safe*, dan mudah diuji menggunakan *fake repository*. Hasil hadiah juga konsisten ketika klaim dicoba kembali atau aplikasi dimuat ulang.
- **Lebih sulit:** Perubahan struktur respons `ExpeditionService` mengharuskan pembaruan kode pemetaan di `ExpeditionRepositoryImpl`.
- **Batasan:** Persistensi hasil hadiah belum menjamin seluruh proses pemberian koin dan item bersifat atomik atau idempotent. Kegagalan setelah pemberian koin atau item tetapi sebelum pending reward dihapus masih berpotensi menyebabkan efek samping duplikat ketika klaim diulang. Penanganan tersebut memerlukan koordinasi lebih lanjut dengan kontrak Wallet dan Inventory.


## ADR-7: Strategi Harga 3 Lapis pada ShopItem untuk Twist TW-08 dan TW-11
Author: Jonathan Adriel Livanno

**Context:** Modul B menerapkan dua *Group Twist* sekaligus—**TW-08** (*Market Day* jam 48–71, diskon 20% dibulatkan ke bawah) dan **TW-11** (*Floating Prices* ±10% setiap reload katalog)—sambil menjaga acuan harga jual 50% (`FR-TKO-04`) dan kompensasi tas penuh tetap pada harga dasar asli.

**Decision:**
Menerapkan 3 lapis harga pada `ShopItem` dan menghapus parameter `currentHour` dari `ShopRepository.fetchCatalog()`:
1. `basePrice`: harga dasar tetap (`GameRules`) sebagai acuan jual 50% dan kompensasi tas penuh.
2. `catalogPrice`: harga hasil fluktuasi TW-11 (±10%) yang dikunci saat `fetchCatalog()`.
3. `effectivePrice(int currentHour)`: menghitung diskon TW-08 secara dinamis dengan pembagian integer `(catalogPrice * GameRules.marketDayPriceMultiplierPercent) ~/ 100` saat `GameRules.isMarketDay(currentHour)` bernilai `true`.

**Rationale:**
Memisahkan waktu evaluasi TW-11 (per reload katalog) dari TW-08 (dinamis per jam) mencegah harga menjadi *stale* saat jam berganti melewati batas 48/71 tanpa reload ulang. Aritmetika integer `~/ 100` dipilih menggantikan perkalian `double` untuk menghindari galat presisi *floating-point* saat pembulatan ke bawah.

**Rejected alternative:**
1. **Model 2 lapis (`basePrice` & `currentPrice`) lewat `fetchCatalog(currentHour)`:** Ditolak karena harga diskon tidak ikut berubah saat jam maju melewati batas Market Day, atau memaksa reload ulang yang memicu pengacakan ulang TW-11.
2. **Rumus `(catalogPrice * 0.8).floor()`:** Ditolak karena presisi *floating-point* dapat menghasilkan nilai seperti `19.999999999999996` yang keliru dibulatkan menjadi `19` alih-alih `20`.

**Consequences:**
- **Biaya:** Pemanggil harga beli aktual (`ShopViewModel` dan `BuyItemUseCase`) wajib meneruskan `currentHour` dari `GameClockRepository` ke `effectivePrice(currentHour)`.
- **Lebih mudah:** Efek TW-08 dan TW-11 terpisah bersih, harga tampilan dan pemotongan saldo selalu sinkron dengan jam aktif, serta hasil pembulatan ke bawah akurat.
- **Lebih sulit:** Penambahan *twist* harga baru yang bergantung pada kondisi di luar jam game memerlukan perluasan parameter pada `effectivePrice`.