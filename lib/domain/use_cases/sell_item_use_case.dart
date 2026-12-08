import '../constants/game_rules.dart';
import '../models/achievement.dart';
import '../repositories/game_clock_repository.dart';
import '../repositories/inventory_repository.dart';
import '../repositories/wallet_repository.dart';
import 'achievement_tracker.dart';

class SellItemResult {
  final bool isSuccess;

  /// Pesan SnackBar. Null pada hasil "diabaikan" (tap ganda).
  final String? errorMessage;
  final int earnedCoins;
  final List<Achievement> unlockedAchievements;

  const SellItemResult.success({
    required this.earnedCoins,
    this.unlockedAchievements = const [],
  }) : isSuccess = true,
       errorMessage = null;

  const SellItemResult.fail(this.errorMessage)
    : isSuccess = false,
      earnedCoins = 0,
      unlockedAchievements = const [];

  bool get isIgnored => !isSuccess && errorMessage == null;
}

/// FR-TKO-04: jual 1 item seharga 50% harga dasar (dibulatkan ke bawah).
/// Tidak menghubungi server. Harga jual selalu dari `basePrice`, jadi
/// TW-08 dan TW-11 tidak memengaruhinya.
class SellItemUseCase {
  SellItemUseCase({
    required this.inventoryRepo,
    required this.walletRepo,
    required this.clockRepo,
    required this.achievementTracker,
  });

  final InventoryRepository inventoryRepo;
  final WalletRepository walletRepo;
  final GameClockRepository clockRepo;
  final AchievementTracker achievementTracker;

  bool _isProcessing = false;

  Future<SellItemResult> execute({required String itemId}) async {
    if (_isProcessing) return const SellItemResult.fail(null);
    _isProcessing = true;
    try {
      return await _sell(itemId);
    } finally {
      _isProcessing = false;
    }
  }

  Future<SellItemResult> _sell(String itemId) async {
    final item = inventoryRepo.getItem(itemId);
    if (item == null || item.quantity <= 0) {
      return const SellItemResult.fail('Barang habis');
    }

    final price = item.sellPrice;
    final hour = clockRepo.currentHour;

    try {
      // Item diambil dulu, baru koin diberikan: jika penyimpanan gagal di
      // tengah jalan, pemain tidak mendapat koin gratis (ADR-9).
      await inventoryRepo.removeItem(itemId);
      await walletRepo.addTransaction(
        hour: hour,
        amount: price,
        description: 'Jual ${item.name}',
      );
    } on StateError catch (_) {
      return const SellItemResult.fail('Gagal menyimpan penjualan, coba lagi');
    }

    final unlocked = <Achievement>[];
    if (walletRepo.balance >= GameRules.achievementJuraganBalanceTarget) {
      final achievement = await achievementTracker.unlockAchievement(
        id: AchievementId.juragan,
        currentHour: hour,
      );
      if (achievement != null) unlocked.add(achievement);
    }

    return SellItemResult.success(
      earnedCoins: price,
      unlockedAchievements: unlocked,
    );
  }
}