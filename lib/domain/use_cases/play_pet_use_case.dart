import '../constants/game_rules.dart';
import '../models/achievement.dart';
import '../models/pet.dart';
import '../repositories/expedition_repository.dart';
import '../repositories/game_clock_repository.dart';
import '../repositories/inventory_repository.dart';
import '../repositories/pet_repository.dart';
import '../repositories/wallet_repository.dart';
import 'achievement_tracker.dart';
import 'game_action_lock.dart';

class PlayPetResult {
  final bool isSuccess;
  final String? errorMessage;
  final Pet? updatedPet;
  final int coinsEarned;
  final bool usedBall;
  final List<Achievement> unlockedAchievements;

  const PlayPetResult({
    this.isSuccess = true,
    this.errorMessage,
    this.updatedPet,
    this.coinsEarned = 0,
    this.usedBall = false,
    this.unlockedAchievements = const [],
  });

  const PlayPetResult.fail(this.errorMessage)
    : isSuccess = false,
      updatedPet = null,
      coinsEarned = 0,
      usedBall = false,
      unlockedAchievements = const [];
}

class PlayPetUseCase {
  final PetRepository petRepo;
  final InventoryRepository inventoryRepo;
  final ExpeditionRepository expeditionRepo;
  final GameClockRepository clockRepo;
  final WalletRepository walletRepo;
  final AchievementTracker achievementTracker;
  final GameActionLock actionLock;

  PlayPetUseCase({
    required this.petRepo,
    required this.inventoryRepo,
    required this.expeditionRepo,
    required this.clockRepo,
    required this.walletRepo,
    required this.achievementTracker,
    GameActionLock? actionLock,
  }) : actionLock = actionLock ?? GameActionLock();

  Future<PlayPetResult> execute({required String petId}) {
    return actionLock.run(() async {
      final pet = petRepo.getById(petId);
      if (pet == null) {
        return const PlayPetResult.fail('Peliharaan tidak ditemukan');
      }
      if (expeditionRepo.isPetOnExpedition(petId)) {
        return const PlayPetResult.fail('Sedang berekspedisi');
      }
      if (pet.status == PetStatus.sakit) {
        return const PlayPetResult.fail('Sedang sakit');
      }
      if (pet.energy < GameRules.playMinEnergy) {
        return const PlayPetResult.fail('Terlalu lelah');
      }

      final hour = clockRepo.currentHour;
      final hasBall = inventoryRepo.hasBall;
      final happinessGain = hasBall
          ? GameRules.playHappinessWithBall
          : GameRules.playHappinessBase;
      final coinReward = pet.playCoinReward;

      final updated = pet.copyWith(
        happiness: pet.happiness + happinessGain,
        energy: pet.energy - GameRules.playEnergyCost,
        hunger: pet.hunger + GameRules.playHungerGain,
        cp: pet.cp + GameRules.playCpGain,
      );

      await petRepo.updatePet(updated);
      try {
        await walletRepo.addTransaction(
          hour: hour,
          amount: coinReward,
          description: 'Main',
        );
      } catch (_) {
        try {
          await petRepo.updatePet(pet);
        } catch (_) {
          // Abaikan kegagalan kompensasi agar exception utama tetap dilempar.
        }
        rethrow;
      }

      final unlocked = <Achievement>[];
      try {
        if (updated.stage == PetStage.dewasa) {
          final a = await achievementTracker.unlockAchievement(
            id: AchievementId.tumbuhDewasa,
            currentHour: hour,
          );
          if (a != null) {
            unlocked.add(a);
          }
        }
        if (walletRepo.balance >= GameRules.achievementJuraganBalanceTarget) {
          final a = await achievementTracker.unlockAchievement(
            id: AchievementId.juragan,
            currentHour: hour,
          );
          if (a != null) {
            unlocked.add(a);
          }
        }
      } catch (_) {
        // Kegagalan penyimpanan achievement tidak membatalkan aksi utama yang sudah tersimpan.
      }

      return PlayPetResult(
        updatedPet: updated,
        coinsEarned: coinReward,
        usedBall: hasBall,
        unlockedAchievements: unlocked,
      );
    });
  }
}