import '../models/achievement.dart';
import '../repositories/achievement_repository.dart';
import '../repositories/wallet_repository.dart';

class AchievementTracker {
  AchievementTracker({
    required this._achievementRepository,
    required this._walletRepository,
  });

  final AchievementRepository _achievementRepository;
  final WalletRepository _walletRepository;

  Future<Achievement?> unlockAchievement({
    required AchievementId id,
    required int currentHour,
  }) async {
    final achievement = await _achievementRepository.unlock(
      id: id,
      currentHour: currentHour,
    );

    if (achievement == null) {
      return null;
    }

    await _walletRepository.addTransaction(
      hour: currentHour,
      amount: achievement.rewardCoins,
      description: achievement.transactionDescription,
    );

    return achievement;
  }
}
