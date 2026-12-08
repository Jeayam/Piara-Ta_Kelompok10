import '../constants/game_rules.dart';
import '../models/achievement.dart';
import '../models/pet.dart';
import '../repositories/expedition_repository.dart';
import '../repositories/game_clock_repository.dart';
import '../repositories/pet_repository.dart';
import '../repositories/wallet_repository.dart';
import 'achievement_tracker.dart';

class AdvanceTimeResult {
  final bool isSuccess;
  final String? errorMessage;
  final int newHour;
  final int hoursAdvanced;
  final int completedExpeditionsCount;
  final int dailyAllowanceCoins;
  final List<Pet> runawayPets;
  final List<Achievement> unlockedAchievements;

  const AdvanceTimeResult({
    this.isSuccess = true,
    this.errorMessage,
    this.newHour = 0,
    this.hoursAdvanced = 0,
    this.completedExpeditionsCount = 0,
    this.dailyAllowanceCoins = 0,
    this.runawayPets = const [],
    this.unlockedAchievements = const [],
  });

  const AdvanceTimeResult.fail(this.errorMessage)
    : isSuccess = false,
      newHour = 0,
      hoursAdvanced = 0,
      completedExpeditionsCount = 0,
      dailyAllowanceCoins = 0,
      runawayPets = const [],
      unlockedAchievements = const [];
}

class AdvanceTimeUseCase {
  final GameClockRepository clockRepo;
  final PetRepository petRepo;
  final ExpeditionRepository expeditionRepo;
  final WalletRepository walletRepo;
  final AchievementTracker achievementTracker;

  AdvanceTimeUseCase({
    required this.clockRepo,
    required this.petRepo,
    required this.expeditionRepo,
    required this.walletRepo,
    required this.achievementTracker,
  });

  /// FR-WKT-01: Skip 1 jam.
  Future<AdvanceTimeResult> skipOneHour() {
    return _advanceHours(hours: GameRules.skipDurationHours);
  }

  /// FR-PET-04: Tidur 3 jam untuk pet yang dipilih.
  Future<AdvanceTimeResult> sleepPet(String petId) async {
    final pet = petRepo.getById(petId);
    if (pet == null) {
      return const AdvanceTimeResult.fail('Peliharaan tidak ditemukan');
    }
    if (expeditionRepo.isPetOnExpedition(petId)) {
      return const AdvanceTimeResult.fail('Sedang berekspedisi');
    }
    if (pet.energy >= GameRules.sleepRejectEnergyThreshold) {
      return const AdvanceTimeResult.fail('Belum mengantuk');
    }

    return _advanceHours(
      hours: GameRules.sleepDurationHours,
      sleepingPetId: petId,
    );
  }

  Future<AdvanceTimeResult> _advanceHours({
    required int hours,
    String? sleepingPetId,
  }) async {
    var totalCompletedExpeditions = 0;
    var totalDailyAllowance = 0;
    final runawayPets = <Pet>[];
    final unlocked = <Achievement>[];

    for (var step = 0; step < hours; step++) {
      await clockRepo.advanceHourByOne();
      final hour = clockRepo.currentHour;

      final survivingPets = <Pet>[];

      for (final pet in List<Pet>.of(petRepo.pets)) {
        final isSleeping = pet.id == sleepingPetId;
        final isOnExpedition = expeditionRepo.isPetOnExpedition(pet.id);

        // (1) Update stat setiap pet per FR-WKT-03
        Pet updated;
        if (isSleeping) {
          updated = pet.copyWith(
            energy: pet.energy + GameRules.sleepEnergyPerHour,
            hunger: pet.hunger + GameRules.sleepHungerPerHour,
            age: pet.age + GameRules.agePerHour,
          );
        } else if (isOnExpedition) {
          updated = pet.copyWith(
            hunger: pet.hunger + GameRules.expeditionHungerPerHour,
            age: pet.age + GameRules.agePerHour,
          );
        } else {
          updated = pet.copyWith(
            hunger: pet.hunger + GameRules.homeHungerPerHour,
            happiness: pet.happiness + GameRules.homeHappinessPerHour,
            energy: pet.energy + GameRules.homeEnergyPerHour,
            age: pet.age + GameRules.agePerHour,
          );
        }

        // (2) Update counter jam sakit; pet ekspedisi tidak dihitung (FR-PET-09)
        final nextSickHours = isOnExpedition
            ? pet.sickHours
            : (updated.status == PetStatus.sakit ? pet.sickHours + 1 : 0);
        updated = updated.copyWith(sickHours: nextSickHours);

        // (3) Proses pet kabur saat jam sakit mencapai 24 (FR-PET-09)
        if (!isOnExpedition && nextSickHours >= GameRules.runawaySickHours) {
          await petRepo.removePet(pet.id);
          runawayPets.add(updated);
          continue;
        }

        survivingPets.add(updated);
      }

      if (survivingPets.isNotEmpty) {
        await petRepo.updateAllPets(survivingPets);
      }

      // (4) Uang saku pada kelipatan jam 24 (FR-WKT-04)
      if (hour > 0 && hour % GameRules.hoursPerDay == 0) {
        await walletRepo.addTransaction(
          hour: hour,
          amount: GameRules.dailyAllowanceCoins,
          description: 'Uang saku',
        );
        totalDailyAllowance += GameRules.dailyAllowanceCoins;
      }

      // (5) Tandai ekspedisi selesai pada jam ini (FR-EKS-04)
      totalCompletedExpeditions += await expeditionRepo
          .completeFinishedExpeditions(hour);

      // (6) Evaluasi pencapaian (FR-PCP-02)
      if (survivingPets.any((p) => p.stage == PetStage.dewasa)) {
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
    }

    return AdvanceTimeResult(
      newHour: clockRepo.currentHour,
      hoursAdvanced: hours,
      completedExpeditionsCount: totalCompletedExpeditions,
      dailyAllowanceCoins: totalDailyAllowance,
      runawayPets: runawayPets,
      unlockedAchievements: unlocked,
    );
  }
}
