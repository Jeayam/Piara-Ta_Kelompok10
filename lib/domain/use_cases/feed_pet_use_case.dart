import '../constants/game_rules.dart';
import '../models/achievement.dart';
import '../models/pet.dart';
import '../models/shop_item.dart';
import '../repositories/expedition_repository.dart';
import '../repositories/game_clock_repository.dart';
import '../repositories/inventory_repository.dart';
import '../repositories/pet_repository.dart';
import '../repositories/wallet_repository.dart';
import 'achievement_tracker.dart';
import 'game_action_lock.dart';

class FeedPetResult {
  final bool isSuccess;
  final String? errorMessage;
  final Pet? updatedPet;
  final List<Achievement> unlockedAchievements;

  const FeedPetResult({
    this.isSuccess = true,
    this.errorMessage,
    this.updatedPet,
    this.unlockedAchievements = const [],
  });

  const FeedPetResult.fail(this.errorMessage)
    : isSuccess = false,
      updatedPet = null,
      unlockedAchievements = const [];
}

class FeedPetUseCase {
  final PetRepository petRepo;
  final InventoryRepository inventoryRepo;
  final ExpeditionRepository expeditionRepo;
  final GameClockRepository clockRepo;
  final WalletRepository walletRepo;
  final AchievementTracker achievementTracker;
  final GameActionLock actionLock;

  FeedPetUseCase({
    required this.petRepo,
    required this.inventoryRepo,
    required this.expeditionRepo,
    required this.clockRepo,
    required this.walletRepo,
    required this.achievementTracker,
    GameActionLock? actionLock,
  }) : actionLock = actionLock ?? GameActionLock();

  Future<FeedPetResult> execute({
    required String petId,
    required String itemId,
  }) {
    return actionLock.run(() async {
      final pet = petRepo.getById(petId);
      if (pet == null) {
        return const FeedPetResult.fail('Peliharaan tidak ditemukan');
      }

      // FR-PET-02
      if (expeditionRepo.isPetOnExpedition(petId)) {
        return const FeedPetResult.fail('Sedang berekspedisi');
      }

      // FR-PET-05 (1): Item tidak ada di inventory
      final item = inventoryRepo.getItem(itemId);
      if (item == null || item.quantity <= 0) {
        return const FeedPetResult.fail('Barang habis');
      }

      if (item.type == ItemType.toy) {
        return const FeedPetResult.fail('Mainan hanya digunakan saat Bermain');
      }

      final hour = clockRepo.currentHour;
      final day = clockRepo.currentDay;
      final wasSick = pet.status == PetStatus.sakit;

      // FR-PET-05 (2): Sakit dan item bukan Obat
      if (wasSick && item.type != ItemType.medicine) {
        return const FeedPetResult.fail('Sedang sakit, beri Obat dulu');
      }

      Pet updated;
      switch (item.type) {
        case ItemType.toy:
          return const FeedPetResult.fail(
            'Mainan hanya digunakan saat Bermain',
          );

        case ItemType.food:
          // FR-PET-05 (4): Makanan dan Hunger < 10
          if (pet.hunger < GameRules.foodRejectHungerThreshold) {
            return const FeedPetResult.fail('Masih kenyang');
          }
          final delta = itemId == GameRules.ikanItemId
              ? GameRules.ikanBakarHungerDelta
              : GameRules.biskuitHungerDelta;
          updated = pet.copyWith(
            hunger: pet.hunger + delta,
            cp: pet.cp + GameRules.feedCpGain,
          );

        case ItemType.medicine:
          // FR-PET-05 (3): Tidak Sakit dan item adalah Obat
          if (!wasSick) {
            return const FeedPetResult.fail('Tidak sedang sakit');
          }
          updated = pet.copyWith(
            hunger: pet.hunger + GameRules.obatHungerDelta,
            happiness: pet.happiness + GameRules.obatHappinessDelta,
            cp: pet.cp + GameRules.feedCpGain,
          );

        case ItemType.supplement:
          // FR-PET-05 (5): Vitamin sudah diminum hari yang sama
          if (pet.lastVitaminDay == day) {
            return const FeedPetResult.fail('Sudah minum vitamin hari ini');
          }
          updated = pet.copyWith(
            energy: pet.energy + GameRules.vitaminEnergyDelta,
            cp: pet.cp + GameRules.feedCpGain,
            lastVitaminDay: day,
          );
      }

      if (wasSick && updated.status != PetStatus.sakit) {
        updated = updated.copyWith(sickHours: 0);
      }

      await petRepo.updatePet(updated);
      try {
        await inventoryRepo.removeItem(itemId, quantity: 1);
      } catch (_) {
        try {
          await petRepo.updatePet(pet);
        } catch (_) {
          // Abaikan kegagalan kompensasi agar exception utama tetap dilempar.
        }
        rethrow;
      }

      final unlocked = <Achievement>[];
      Future<void> unlock(AchievementId id) async {
        final a = await achievementTracker.unlockAchievement(
          id: id,
          currentHour: hour,
        );
        if (a != null) {
          unlocked.add(a);
        }
      }

      try {
        await unlock(AchievementId.sahabatPertama);

        if (item.type == ItemType.medicine &&
            wasSick &&
            updated.status != PetStatus.sakit) {
          await unlock(AchievementId.dokterHewan);
        }
        if (updated.stage == PetStage.dewasa) {
          await unlock(AchievementId.tumbuhDewasa);
        }
        if (walletRepo.balance >= GameRules.achievementJuraganBalanceTarget) {
          await unlock(AchievementId.juragan);
        }
      } catch (_) {
        // Kegagalan penyimpanan achievement tidak membatalkan aksi utama yang sudah tersimpan.
      }

      return FeedPetResult(updatedPet: updated, unlockedAchievements: unlocked);
    });
  }
}