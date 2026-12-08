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

*Starter service* `ExpeditionService` (tidak boleh dimodifikasi sesuai SRS) mengembalikan hadiah klaim ekspedisi (`FR-EKS-05`) dalam bentuk `Map<String, dynamic>`. Kontrak `ExpeditionRepository` perlu meneruskan hasil tersebut ke `ClaimRewardUseCase` tanpa melanggar isolasi layer domain (`NFR-ARS-02`, `NFR-ARS-06`). Selain itu, hasil hadiah yang bersifat acak perlu dipertahankan agar proses klaim ulang atau pemuatan ulang aplikasi tidak menghasilkan hadiah yang berbeda.

**Decision:**

Membuat model domain `ExpeditionRewardResult` (`coins`, `bonusItemId`, `hasBonusItem`) di `lib/domain/models/expedition_reward_result.dart` sebagai tipe kembalian `ExpeditionRepository.requestServerReward(String rewardId)`.

Seluruh pemetaan dari `Map<String, dynamic>` milik `ExpeditionService` diisolasi di `ExpeditionRepositoryImpl`.

Untuk menjaga konsistensi hasil hadiah, hasil klaim disimpan ke properti `rewardResult` pada model `PendingReward` sebelum dikembalikan kepada pemanggil. Jika hasil hadiah sudah tersedia, repository menggunakan hasil yang tersimpan tanpa meminta hadiah acak baru dari `ExpeditionService`. Data tersebut juga diserialisasi ke SharedPreferences sehingga dapat dipulihkan setelah aplikasi dimuat kembali.

**Rationale:**

Mengacu pada pola *Anti-Corruption Layer* (*DDD*) dan *Compile-Time Type Safety*, pemetaan di repository melindungi `ClaimRewardUseCase` dari ketergantungan terhadap nama key JSON mentah milik `ExpeditionService` dan mencegah kesalahan key saat runtime.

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
 
## ADR-8: Saldo Koin Dihitung dari Riwayat Transaksi (Persist Daftar, Cache Saldo di Memori)
Author: Mario Ekadharma P. Ladjo
 
**Context:**
`FR-TKO-06` mewajibkan saldo selalu sama dengan `100 + jumlah seluruh transaksi`, dan kelompok harus memilih apakah saldo disimpan atau dihitung dari riwayat. Data ini dimiliki `WalletRepository` (`NFR-ARS-07`), harus pulih setelah aplikasi ditutup (`NFR-DAT-01`), dan tidak boleh negatif (`FR-TKO-07`). `StorageService` sudah menyediakan `keyWalletBalance` dan `keyWalletTransactions`.
 
**Decision:**
`WalletRepositoryImpl` hanya menyimpan daftar `CoinTransaction` ke `keyWalletTransactions` dalam satu operasi tulis. Saldo dihitung `GameRules.initialCoins + sum(amount)` saat `load()`, lalu di-cache di field memori dan diperbarui setiap `addTransaction()`. `keyWalletBalance` tidak dipakai. Transaksi yang membuat saldo negatif ditolak dengan `StateError` sebagai pengaman terakhir; `use case` mengecek `canAfford()` lebih dulu.
 
**Rationale:**
Mengacu pada *Single Source of Truth* (Orlova et al., *Flutter Design Patterns and Best Practices*, Bab 6) dan *Official Flutter Architecture Guide* (satu pemilik data per jenis data), riwayat transaksi adalah satu-satunya sumber kebenaran. Saldo adalah turunan, sehingga `FR-TKO-06` dan TC-23 terpenuhi secara konstruksi dan tidak mungkin terjadi selisih akibat dua penulisan yang tidak atomik.
 
**Rejected alternative:**
1. **Menyimpan saldo dan riwayat sebagai dua key terpisah:** Ditolak karena dua operasi `setString` tidak atomik; jika satu gagal, saldo dan riwayat tidak lagi konsisten.
2. **Menghitung ulang `sum` pada setiap pembacaan `balance`:** Ditolak karena getter ini dipanggil pada setiap rebuild UI dan O(n) pada riwayat yang terus bertambah, padahal cache memori sudah cukup.
 
**Consequences:**
- **Biaya:** `keyWalletBalance` di `StorageService` tidak terpakai. Data transaksi yang rusak membuat `load()` kembali ke kondisi awal S0 (100 koin, riwayat kosong) agar aplikasi tetap bisa dibuka.
- **Lebih mudah:** Invarian `FR-TKO-06` dapat diuji langsung (`balance == 100 + sum`), dan hanya ada satu titik tulis untuk koin.
- **Lebih sulit:** Riwayat tidak boleh dihapus atau dipangkas, karena saldo bergantung pada seluruh transaksi.
 
## ADR-9: Alur Pembelian Terkunci, Harga Dikunci Saat Tap, dan Urutan Tulis "Bayar Dulu"
Author: Mario Ekadharma P. Ladjo
 
**Context:**
`FR-TKO-03` menetapkan urutan cek (Bola, koin, tas, server) dan bahwa penolakan (1) sampai (3) tidak menghubungi server. `FR-TKO-08` dan TC-26 melarang satu pembelian terkirim dua kali walau tombol Buy ditekan berulang saat server lambat (1 detik). TW-08 dan TW-11 mensyaratkan harga yang dibayar sama dengan harga yang tampil saat Buy ditekan (`NFR-UX-01`, `NFR-ARS-09`).
 
**Decision:**
`BuyItemUseCase.execute()` memakai flag `_isProcessing`. Permintaan kedua yang masuk saat flag aktif langsung mengembalikan `BuyItemResult.fail(null)` (`isIgnored == true`, tanpa pesan SnackBar). `ShopViewModel` tetap menonaktifkan tombol Buy selama proses berjalan. Harga total dihitung satu kali di awal sebagai `item.effectivePrice(clockRepo.currentHour) * quantity` dan dipakai sampai selesai. Setelah `purchaseItem()` berhasil, saldo dan kapasitas tas dicek ulang, lalu urutan tulis adalah `WalletRepository.addTransaction()` kemudian `InventoryRepository.addItem()`. Exception dari service diubah menjadi `BuyItemResult.fail('Toko sedang sibuk, coba lagi')` di `use case`, bukan dilempar ke View. `SellItemUseCase` memakai pola yang sama dengan urutan `removeItem()` lalu `addTransaction()`.
 
**Rationale:**
Mengacu pada *Command pattern* di *Official Flutter Architecture Guide* (perintah yang sedang berjalan tidak dijalankan ulang) dan prinsip *Separation of Concerns* (aturan bisnis di `use case`, bukan di `View`), penjagaan di `use case` tetap melindungi `FR-TKO-08` walau tombol tidak dinonaktifkan (misalnya pada pemanggilan langsung saat sidang). Mengunci harga di awal menjaga TW-08 dan TW-11 ("harga dibayar = harga tampil") walau jam maju selama menunggu server. Urutan "bayar dulu" memastikan kegagalan penyimpanan di tengah jalan merugikan pemain paling banyak satu transaksi, bukan memberi barang atau koin gratis.
 
**Rejected alternative:**
1. **Hanya menonaktifkan tombol di `ViewModel`:** Ditolak karena tidak melindungi pemanggilan langsung ke `use case`, dan state tombol baru berubah setelah frame berikutnya.
2. **Menyimpan `quantity` dan `itemId` terakhir sebagai kunci idempoten:** Ditolak karena pemain sah membeli item yang sama dua kali berturut-turut (setelah pembelian pertama selesai), sehingga kunci itu terlalu rumit untuk kebutuhan ini.
 
**Consequences:**
- **Biaya:** Dua `use case` memegang state kecil (`_isProcessing`), sehingga instance harus tunggal (`NFR-ARS-04`). Ada pengecekan ulang saldo dan tas setelah `await`.
- **Lebih mudah:** TC-12, TC-13, dan TC-26 dapat diuji tanpa UI, dan `ViewModel` cukup memetakan `BuyItemResult` ke SnackBar.
- **Lebih sulit:** Jika `addItem()` gagal setelah `addTransaction()` berhasil, koin sudah terpotong tanpa barang (pemain diberi pesan "Gagal menyimpan pembelian, coba lagi"). Transaksi ini tidak atomik karena `RepositoryImpl` tidak boleh saling memanggil (`NFR-ARS-05`).
 
## ADR-10: Fluktuasi Harga TW-11 di ShopRepositoryImpl dengan Random Terinjeksi
Author: Mario Ekadharma P. Ladjo
 
**Context:**
TW-11 (*Floating Prices*) mengharuskan harga berubah acak ±10% (dibulatkan) setiap katalog dimuat. `ShopService` tidak boleh dimodifikasi (`Section 2.3`) dan `Random`-nya privat. Pengujian wajib repeatable (`NFR-TST-02`). Harga jual dan kompensasi tas penuh tetap memakai harga dasar (`FR-TKO-04`, ADR-7).
 
**Decision:**
`ShopRepositoryImpl` menerima `Random? random` lewat konstruktor, terpisah dari `Random` milik `ShopService`. Pada setiap `fetchCatalog()`, `catalogPrice = (basePrice * factor).round()` dengan `factor = floatingPriceMinFactor + random.nextDouble() * (floatingPriceMaxFactor - floatingPriceMinFactor)`. `basePrice` diambil dari `'price'` milik service, dan `hungerDelta` dibentuk dengan menegasikan `'hunger'` milik service. Katalog tidak disimpan ke storage, sehingga setiap pemuatan ulang (termasuk Retry) mengacak harga lagi. Repository tidak menghitung diskon TW-08.
 
**Rationale:**
Mengacu pada *Dependency Injection* via konstruktor (*Official Flutter Architecture Guide*) dan *Anti-Corruption Layer* (*DDD*, sama dengan ADR-6), `Random` yang disuntikkan membuat hasil acak dapat diulang dengan `Random(42)`, dan pemetaan data mentah service dikurung di repository. Mengisolasi TW-11 di repository dan TW-08 di `ShopItem.effectivePrice` mempertahankan pemisahan dua twist yang ditetapkan ADR-7.
 
**Rejected alternative:**
1. **Memakai `Random()` langsung di dalam repository:** Ditolak karena hasil tidak repeatable sehingga sulit diuji dan diperiksa saat sidang.
2. **Mengacak harga di `ShopViewModel`:** Ditolak karena melanggar `NFR-ARS-01` dan `NFR-ARS-10` (aturan harga tersebar di layer UI), dan harga menjadi berbeda antar layar.
 
**Consequences:**
- **Biaya:** Ada dua sumber acak (service dan repository) yang keduanya perlu diberi seed pada pengujian.
- **Lebih mudah:** Uji rentang ±10% dan uji seed-sama-hasil-sama tanpa jaringan.
- **Lebih sulit:** Katalog kosong sampai tab Shop pertama kali dibuka atau katalog gagal dimuat, sehingga kode lain yang memanggil `getCatalogItem()` harus siap menerima `null`.

## ADR-11: Serialisasi Mutasi Lintas UseCase Menggunakan `GameActionLock` Terinjeksi
Author: Jonathan Adriel Livanno

**Context:**
Pemajuan waktu (`+1 Jam`) dapat dipicu dari bilah atas global melalui `MainShellViewModel`, sedangkan aksi perawatan (`Beri Makan`, `Bermain`, `Tidur 3 Jam`, `Adopsi`) dipicu melalui `PetsViewModel`. Masing-masing ViewModel hanya memiliki penjagaan `_isBusy` lokal yang tidak saling mengunci. Tanpa penguncian bersama, `AdvanceTimeUseCase` dapat berjalan bersamaan dengan aksi perawatan, membaca *snapshot* `Pet` atau `_currentHour` yang sama, lalu saling menimpa hasil penyimpanan (`FR-WKT-01`–`04`, `FR-PET-03`–`08`).

**Decision:**
Membuat kelas `GameActionLock` berbasis antrean `Future` berantai (`Completer`) dan menyuntikkannya lewat konstruktor (`GameActionLock? actionLock`) ke `AdvanceTimeUseCase`, `FeedPetUseCase`, `PlayPetUseCase`, dan `AdoptPetUseCase`. Seluruh operasi mutasi pada keempat *UseCase* tersebut dibungkus di dalam `actionLock.run(...)` dengan satu *instance* `GameActionLock` bersama yang dirangkai pada *composition root* (`dependencies.dart`).

**Rationale:**
Mengacu pada *Dependency Injection* via konstruktor (*Official Flutter Architecture Guide*) dan pola *Mutex / Serialized Execution*, penyuntikan satu *instance* lock bersama menjamin seluruh mutasi *state* inti dieksekusi secara sekuensial tanpa bergantung pada koordinasi antar ViewModel, sekaligus menjaga agar antrean tetap terisolasi dan dapat diuji secara deterministik pada pengujian konkurensi (`NFR-TST-02`).

**Rejected alternative:**
1. **Mengandalkan flag `_isBusy` pada masing-masing ViewModel:** Ditolak karena `_isBusy` bersifat lokal per ViewModel sehingga tombol `+1` di `MainShellScreen` tetap dapat berjalan paralel dengan tombol aksi di `PetsScreen`.
2. **Menjadikan antrean lock sebagai variabel `static` di dalam setiap UseCase:** Ditolak karena menyembunyikan dependensi antar-komponen dan berisiko membuat *state* antrean bocor antar skenario pengujian.

**Consequences:**
- **Biaya:** Setiap *UseCase* mutasi memiliki parameter konstruktor tambahan (`GameActionLock? actionLock`) yang wajib disuntikkan dengan *instance* yang sama saat aplikasi dirangkai.
- **Lebih mudah:** Pengujian skenario konkurensi (`Future.wait`) dapat membuktikan aksi lintas *UseCase* tidak saling menimpa perubahan *state* peliharaan tanpa memerlukan simulasi UI.
- **Lebih sulit:** Permintaan aksi berikutnya harus mengantre hingga operasi penyimpanan sebelumnya selesai, sehingga respons terasa sedikit berurutan jika dua tombol ditekan dalam waktu bersamaan.

---

## ADR-12: Kompensasi Rollback Lintas Repository dan Urutan Komit pada UseCase
Author: Jonathan Adriel Livanno

**Context:**
`StorageService` memakai `SharedPreferences` yang menyimpan `keyPets`, `keySelectedPetId`, `keyCurrentHour`, dompet, inventaris, dan ekspedisi secara terpisah tanpa dukungan transaksi atomik multi-*key*. Kegagalan penulisan di tengah alur dapat meninggalkan *state* inkonsisten—seperti stok item berkurang padahal stat peliharaan gagal disimpan, atau hadiah ekspedisi terbentuk ketika kenaikan jam gagal disimpan (`FR-PET-05`, `FR-PET-08`, `FR-WKT-02`, `FR-EKS-04`).

**Decision:**
Menerapkan pola *compensating rollback* berbasis blok `try/catch` pada lapisan *UseCase* dan `PetRepositoryImpl`: `FeedPetUseCase` memulihkan `Pet` jika `inventoryRepo.removeItem()` gagal; `PlayPetUseCase` memulihkan `Pet` jika `walletRepo.addTransaction()` gagal; `AdoptPetUseCase` mengembalikan koin adopsi jika `petRepo.addPet()` gagal; `OnboardingViewModel` menghapus peliharaan yang baru dibuat jika `selectPet()` atau `startGame()` gagal; dan `PetRepositoryImpl._persistAndCommit()` memulihkan `keyPets` jika penyimpanan `keySelectedPetId` gagal. Pada `AdvanceTimeUseCase`, `clockRepo.advanceHourByOne()` dikomit sebelum `expeditionRepo.completeFinishedExpeditions()`, serta pemanggilan `AchievementTracker` diisolasi dalam blok `try/catch` terpisah (*non-fatal*).

**Rationale:**
Mengacu pada pola *Compensating Transaction / Saga* pada penyimpanan non-transaksional, setiap operasi lintas repository harus menyediakan langkah pemulihan eksplisit agar memori dan penyimpanan lokal tetap konsisten saat terjadi kegagalan penulisan parsial. Menyimpan jam sebelum menyelesaikan ekspedisi serta mengisolasi kegagalan pencapaian memastikan pengguna tidak menerima hadiah yang tidak valid maupun notifikasi gagal palsu ketika aksi utama sudah terkomit.

**Rejected alternative:**
1. **Menyatukan seluruh data permainan ke dalam satu JSON tunggal di `SharedPreferences`:** Ditolak karena melanggar pemisahan kontrak repository antar Modul A, B, dan C (`Section 2.3`) serta meningkatkan risiko korupsi seluruh *save data* akibat satu kegagalan serialisasi.
2. **Membiarkan exception langsung naik ke ViewModel tanpa aksi pemulihan:** Ditolak karena meninggalkan mutasi parsial (koin terpotong atau item hilang) dan memicu duplikasi aksi saat pemain mencoba ulang.

**Consequences:**
- **Biaya:** Alur kode pada *UseCase* dan `PetRepositoryImpl` menjadi lebih kompleks dan memerlukan pengujian khusus berbasis simulasi kegagalan penyimpanan (*fault injection*).
- **Lebih mudah:** Konsistensi *state* lintas repository saat storage gagal dapat diverifikasi secara terisolasi menggunakan *throwing fake repositories*.
- **Lebih sulit:** Penambahan langkah mutasi baru pada *UseCase* di masa depan wajib memperhatikan urutan komit dan blok kompensasinya agar tidak membuka celah inkonsistensi baru.

---

## ADR-13: Arsitektur MVVM Berbasis `ChangeNotifier` dengan Repository sebagai *Single Source of Truth*
Author: Jonathan Adriel Livanno

**Context:**
Antarmuka pengguna Modul A (`PetScreen`, `OnboardingScreen`, `MainShellScreen`) harus terpisah dari logika aturan permainan (`NFR-ARS-01`), tidak menggunakan pustaka *state management* pihak ketiga di luar standar proyek, dan wajib menyinkronkan perubahan saldo koin, jam permainan, serta daftar peliharaan antar layar secara reaktif (`UI-01`–`UI-03`).

**Decision:**
Menerapkan pola arsitektur MVVM menggunakan primitif bawaan Flutter (`ChangeNotifier` dan `ListenableBuilder`). `PetRepositoryImpl` dan `GameClockRepositoryImpl` mewarisi `ChangeNotifier` serta menyimpan *state* aktif di memori setelah pemanggilan `load()`. ViewModel (`PetsViewModel`, `OnboardingViewModel`, `MainShellViewModel`) mendengarkan perubahan repository terkait melalui *listener*, mengeksekusi *UseCase*, dan mengelola *state* transien UI (`isBusy`, `feedbackMessage`, `showNameError`), sementara *Widget* hanya membaca *getter* ViewModel di dalam `ListenableBuilder`.

**Rationale:**
Mengacu pada *Official Flutter Architecture Guide* (*Unidirectional Data Flow* dan *Single Source of Truth*), menjadikan repository sebagai sumber kebenaran tunggal mencegah duplikasi *state* `Pet` dan `currentHour` antara `MainShellViewModel` dan `PetsViewModel` tanpa menambah dependensi eksternal.

**Rejected alternative:**
1. **Menyimpan salinan daftar `Pet` dan `currentHour` di masing-masing ViewModel:** Ditolak karena berisiko menyebabkan tampilan `GlobalAppBar` tidak sinkron dengan `PetScreen` setelah aksi perawatan atau pemajuan waktu.
2. **Memanggil UseCase langsung dari `StatefulWidget` menggunakan `setState`:** Ditolak karena mencampurkan logika orkestrasi dan penanganan *error* ke lapisan UI sehingga sulit diuji secara unit tanpa merender *widget tree*.

**Consequences:**
- **Biaya:** Setiap ViewModel wajib mendaftarkan dan melepas seluruh *listener* repository pada metode `dispose()` agar tidak terjadi kebocoran memori (*memory leak*).
- **Lebih mudah:** Pengujian unit ViewModel dan *widget test* berjalan cepat menggunakan *fake repository* berbasis memori.
- **Lebih sulit:** Pengembang harus disiplin memanggil `notifyListeners()` setiap kali *state* internal repository atau ViewModel berubah agar tampilan tidak tertinggal.

---

## ADR-14: Sentralisasi Konstanta pada `GameRules` dan *Graceful Degradation* Pemuatan Data
Author: Jonathan Adriel Livanno

**Context:**
Parameter mekanik permainan—seperti batas maksimal 3 peliharaan, biaya adopsi 150 koin, durasi tidur 3 jam, perubahan stat per jam, batas sakit 24 jam, dan awal Hari Pasar jam ke-48—digunakan bersama oleh lapisan *domain* dan tampilan UI (`NFR-ARS-11`). Selain itu, daftar peliharaan dimuat dari serialisasi JSON di `StorageService` yang berpotensi mengalami kerusakan format sebagian maupun menyeluruh saat aplikasi dibuka (`FR-SAV-01`).

**Decision:**
Memusatkan seluruh konstanta aturan permainan dan batas validasi UI ke dalam kelas `GameRules` (`lib/domain/constants/game_rules.dart`) sehingga tidak ada nilai literal aturan permainan di *UseCase*, ViewModel, maupun *Widget*. Pada `PetRepositoryImpl.load()`, proses *parsing* JSON dibungkus dengan penanganan *exception* dua lapis: kerusakan format JSON utama di-*fallback* ke daftar kosong, sedangkan kerusakan satu entri `Pet` dilewati per elemen dengan pencatatan `debugPrint` tanpa menggagalkan pemuatan entri lainnya.

**Rationale:**
Mengacu pada prinsip *Single Point of Truth* untuk konfigurasi domain (`NFR-ARS-11`) dan pola *Graceful Degradation* pada lapisan data, sentralisasi konstanta menjamin keselarasan aturan antara perhitungan logika dan label UI, sementara isolasi *parsing* mencegah aplikasi *crash* saat *startup* akibat korupsi data parsial.

**Rejected alternative:**
1. **Menulis nilai batas aturan secara literal di Widget UI (seperti batas karakter nama atau durasi jam pada label):** Ditolak karena melanggar `NFR-ARS-11` dan berisiko menimbulkan ketidaksesuaian informasi saat parameter *game balancing* diubah.
2. **Membiarkan `Pet.fromJson()` melempar `FormatException` keluar dari `load()`:** Ditolak karena satu entri peliharaan yang rusak akan memblokir seluruh alur *startup* dan mencegah pemain masuk ke permainan.

**Consequences:**
- **Biaya:** Lapisan UI memiliki ketergantungan impor langsung ke berkas `GameRules` di lapisan *domain*, dan `PetRepositoryImpl.load()` memerlukan skenario pengujian khusus untuk simulasi JSON korup.
- **Lebih mudah:** Penyesuaian *game balancing* cukup diubah pada satu berkas dan langsung berlaku di seluruh logika permainan, antarmuka pengguna, serta pengujian.
- **Lebih sulit:** Entri peliharaan yang korup di penyimpanan lokal akan diabaikan secara diam-diam saat *startup* sehingga tidak ada pemulihan otomatis untuk entri yang rusak tersebut.