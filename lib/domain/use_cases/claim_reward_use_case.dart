import '../constants/game_rules.dart';
import '../models/achievement.dart';
import '../models/expedition_reward_result.dart';
import '../models/inventory_item.dart';
import '../models/pending_reward.dart';
import '../repositories/expedition_repository.dart';
import '../repositories/inventory_repository.dart';
import '../repositories/shop_repository.dart';
import '../repositories/wallet_repository.dart';
import 'achievement_tracker.dart';

class ClaimRewardUseCase {
  ClaimRewardUseCase({
    required this.expeditionRepository,
    required this.walletRepository,
    required this.inventoryRepository,
    required this.shopRepository,
    required this.achievementTracker,
  });

  final ExpeditionRepository expeditionRepository;
  final WalletRepository walletRepository;
  final InventoryRepository inventoryRepository;
  final ShopRepository shopRepository;
  final AchievementTracker achievementTracker;

  Future<ExpeditionRewardResult> call({
    required String rewardId,
    required int currentHour,
  }) async {
    PendingReward? pendingReward;

    for (final reward in expeditionRepository.pendingRewards) {
      if (reward.id == rewardId) {
        pendingReward = reward;
        break;
      }
    }

    if (pendingReward == null) {
      throw StateError('Hadiah ekspedisi tidak ditemukan.');
    }

    final result = await expeditionRepository.requestServerReward(
      pendingReward.destinationId,
    );

    InventoryItem? bonusItem;

    if (result.bonusItemId != null) {
      final shopItem = shopRepository.getCatalogItem(result.bonusItemId!);

      if (shopItem == null) {
        throw StateError(
          'Item bonus ${result.bonusItemId} tidak ditemukan di katalog.',
        );
      }

      bonusItem = InventoryItem(
        itemId: shopItem.id,
        name: shopItem.name,
        type: shopItem.type,
        quantity: 1,
        basePrice: shopItem.basePrice,
      );
    }

    await walletRepository.addTransaction(
      hour: currentHour,
      amount: result.coins,
      description: 'Hadiah ekspedisi: ${pendingReward.destinationName}',
    );

    if (bonusItem != null) {
      await inventoryRepository.addItem(bonusItem);
    }

    await expeditionRepository.removePendingReward(rewardId);

    if (expeditionRepository.claimedRewardsCount >=
        GameRules.achievementPenjelajahTarget) {
      await achievementTracker.unlockAchievement(
        id: AchievementId.penjelajah,
        currentHour: currentHour,
      );
    }

    return result;
  }
}
