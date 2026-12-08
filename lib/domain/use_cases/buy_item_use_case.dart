
import '../constants/game_rules.dart';
import '../models/achievement.dart';
import '../models/inventory_item.dart';
import '../repositories/game_clock_repository.dart';
import '../repositories/inventory_repository.dart';
import '../repositories/shop_repository.dart';
import '../repositories/wallet_repository.dart';
import 'achievement_tracker.dart';

class BuyItemResult {
  final bool isSuccess;

  /// Pesan SnackBar (Bahasa Indonesia). Bernilai null pada hasil "diabaikan"
  /// (tap ganda), sehingga ViewModel tidak menampilkan apa pun.
  final String? errorMessage;
  final int totalPrice;
  final List<Achievement> unlockedAchievements;

  const BuyItemResult.success({
    required this.totalPrice,
    this.unlockedAchievements = const [],
  }) : isSuccess = true,
       errorMessage = null;

  const BuyItemResult.fail(this.errorMessage)
    : isSuccess = false,
      totalPrice = 0,
      unlockedAchievements = const [];

  /// True jika permintaan diabaikan karena pembelian lain masih berjalan.
  bool get isIgnored => !isSuccess && errorMessage == null;
}

/// FR-TKO-03, FR-TKO-08, TW-08, TW-11 (lihat ADR-9).
class BuyItemUseCase {
  BuyItemUseCase({
    required this.shopRepo,
    required this.walletRepo,
    required this.inventoryRepo,
    required this.clockRepo,
    required this.achievementTracker,
  });

  final ShopRepository shopRepo;
  final WalletRepository walletRepo;
  final InventoryRepository inventoryRepo;
  final GameClockRepository clockRepo;
  final AchievementTracker achievementTracker;

  bool _isProcessing = false;

  Future<BuyItemResult> execute({
    required String itemId,
    required int quantity,
  }) async {
    // FR-TKO-08: pembelian yang sedang berjalan tidak boleh terkirim dua kali.
    if (_isProcessing) return const BuyItemResult.fail(null);
    _isProcessing = true;
    try {
      return await _buy(itemId, quantity);
    } finally {
      _isProcessing = false;
    }
  }

  Future<BuyItemResult> _buy(String itemId, int quantity) async {
    final item = shopRepo.getCatalogItem(itemId);
    if (item == null) {
      return const BuyItemResult.fail('Barang tidak ditemukan di katalog');
    }
    if (quantity < GameRules.minBuyQuantity ||
        quantity > GameRules.maxBuyQuantity) {
      return const BuyItemResult.fail('Jumlah pembelian harus 1-5');
    }

    // (1) Bola: maksimal 1 dan hanya boleh beli 1.
    if (item.id == GameRules.ballItemId &&
        (quantity > GameRules.maxBallOwned || inventoryRepo.hasBall)) {
      return const BuyItemResult.fail('Bola maksimal 1');
    }

    // Harga dikunci saat tombol Buy ditekan: harga yang tampil = harga yang
    // dibayar (TW-08 dan TW-11).
    final totalPrice =
        item.effectivePrice(clockRepo.currentHour) * quantity;

    // (2) Koin cukup?
    if (!walletRepo.canAfford(totalPrice)) {
      return const BuyItemResult.fail('Koin tidak cukup');
    }

    // (3) Tas cukup?
    if (inventoryRepo.totalItemCount + quantity >
        GameRules.maxInventoryCapacity) {
      return const BuyItemResult.fail('Tas penuh');
    }

    // (4) Hubungi server. Saldo, tas, dan riwayat belum berubah sampai sini.
    try {
      await shopRepo.purchaseItem(itemId: itemId, quantity: quantity);
    } catch (_) {
      return const BuyItemResult.fail('Toko sedang sibuk, coba lagi');
    }

    // Selama menunggu server, state lain bisa berubah (misalnya pemain
    // menjual barang di tab lain). Cek ulang sebelum menulis.
    if (!walletRepo.canAfford(totalPrice)) {
      return const BuyItemResult.fail('Koin tidak cukup');
    }
    if (inventoryRepo.totalItemCount + quantity >
        GameRules.maxInventoryCapacity) {
      return const BuyItemResult.fail('Tas penuh');
    }

    // (5) Sukses: satu transaksi + item masuk tas.
    final hour = clockRepo.currentHour;
    try {
      await walletRepo.addTransaction(
        hour: hour,
        amount: -totalPrice,
        description: 'Beli ${item.name} ×$quantity',
      );
      await inventoryRepo.addItem(
        InventoryItem(
          itemId: item.id,
          name: item.name,
          type: item.type,
          quantity: quantity,
          basePrice: item.basePrice,
        ),
      );
    } on StateError catch (_) {
      return const BuyItemResult.fail('Gagal menyimpan pembelian, coba lagi');
    }

    // FR-PCP-02: Juragan dievaluasi setelah setiap transaksi.
    final unlocked = <Achievement>[];
    if (walletRepo.balance >= GameRules.achievementJuraganBalanceTarget) {
      final achievement = await achievementTracker.unlockAchievement(
        id: AchievementId.juragan,
        currentHour: hour,
      );
      if (achievement != null) unlocked.add(achievement);
    }

    return BuyItemResult.success(
      totalPrice: totalPrice,
      unlockedAchievements: unlocked,
    );
  }
}
