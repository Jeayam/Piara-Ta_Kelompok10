import 'dart:async';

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
  final bool enteredMarketDay;
  final List<Pet> runawayPets;
  final List<Achievement> unlockedAchievements;

  const AdvanceTimeResult({
    this.isSuccess = true,
    this.errorMessage,
    this.newHour = 0,
    this.hoursAdvanced = 0,
    this.completedExpeditionsCount = 0,
    this.dailyAllowanceCoins = 0,
    this.enteredMarketDay = false,
    this.runawayPets = const [],
    this.unlockedAchievements = const [],
  });

  const AdvanceTimeResult.fail(this.errorMessage)
    : isSuccess = false,
      newHour = 0,
      hoursAdvanced = 0,
      completedExpeditionsCount = 0,
      dailyAllowanceCoins = 0,
      enteredMarketDay = false,
      runawayPets = const [],
      unlockedAchievements = const [];
}

class AdvanceTimeUseCase {
  final GameClockRepository clockRepo;
  final PetRepository petRepo;
  final ExpeditionRepository expeditionRepo;
  final WalletRepository walletRepo;
  final AchievementTracker achievementTracker;

  Future<void> _pendingOperation = Future<void>.value();

  AdvanceTimeUseCase({
    required this.clockRepo,
    required this.petRepo,
    required this.expeditionRepo,
    required this.walletRepo,
    required this.achievementTracker,
  });

  /// Memastikan pemajuan waktu dari ViewModel mana pun dieksekusi secara berurutan
  /// sehingga tidak terjadi race condition pada jam maupun stat pet.
  Future<T> _runSerialized<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _pendingOperation = _pendingOperation.then((_) async {
      try {
        final result = await action();
        completer.complete(result);
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  /// FR-WKT-01: Skip 1 jam.
  Future<AdvanceTimeResult> skipOneHour() {
    return _runSerialized(
      () => _advanceHours(hours: GameRules.skipDurationHours),
    );
  }

  /// FR-PET-04: Tidur 3 jam untuk pet yang dipilih.
  Future<AdvanceTimeResult> sleepPet(String petId) {
    return _runSerialized(() async {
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
    });
  }

  Future<AdvanceTimeResult> _advanceHours({
    required int hours,
    String? sleepingPetId,
  }) async {
    var totalCompletedExpeditions = 0;
    var totalDailyAllowance = 0;
    var enteredMarketDay = false;
    final runawayPets = <Pet>[];
    final unlocked = <Achievement>[];

    for (var step = 0; step < hours; step++) {
      final nextHour = clockRepo.currentHour + 1;
      final originalPets = List<Pet>.of(petRepo.pets);

      final survivingPets = <Pet>[];
      final stepRunawayOriginals = <Pet>[];
      final stepRunawayUpdated = <Pet>[];

      for (final pet in originalPets) {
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

        // (3) Pisahkan pet kabur saat jam sakit mencapai 24 (FR-PET-09)
        if (!isOnExpedition && nextSickHours >= GameRules.runawaySickHours) {
          stepRunawayOriginals.add(pet);
          stepRunawayUpdated.add(updated);
          continue;
        }

        survivingPets.add(updated);
      }

      final removedPets = <Pet>[];
      var petsUpdated = false;
      var allowanceAdded = false;

      Future<void> rollbackStep() async {
        if (allowanceAdded) {
          await walletRepo.addTransaction(
            hour: nextHour,
            amount: -GameRules.dailyAllowanceCoins,
            description: 'Batal uang saku',
          );
        }
        for (final removed in removedPets) {
          await petRepo.addPet(removed);
        }
        if (petsUpdated && originalPets.isNotEmpty) {
          await petRepo.updateAllPets(originalPets);
        }
      }

      try {
        for (final runaway in stepRunawayOriginals) {
          await petRepo.removePet(runaway.id);
          removedPets.add(runaway);
        }

        if (survivingPets.isNotEmpty) {
          await petRepo.updateAllPets(survivingPets);
          petsUpdated = true;
        }

        // (4) Uang saku pada kelipatan jam 24 (FR-WKT-04)
        if (nextHour > 0 && nextHour % GameRules.hoursPerDay == 0) {
          await walletRepo.addTransaction(
            hour: nextHour,
            amount: GameRules.dailyAllowanceCoins,
            description: 'Uang saku',
          );
          allowanceAdded = true;
        }

        // (5) Tandai ekspedisi selesai pada jam ini (FR-EKS-04)
        final completedInStep = await expeditionRepo
            .completeFinishedExpeditions(nextHour);

        // (6) Simpan jam baru setelah seluruh mutasi pet & transaksi selesai
        await clockRepo.advanceHourByOne();

        runawayPets.addAll(stepRunawayUpdated);
        if (allowanceAdded) {
          totalDailyAllowance += GameRules.dailyAllowanceCoins;
        }
        totalCompletedExpeditions += completedInStep;
      } catch (_) {
        await rollbackStep();
        rethrow;
      }

      if (nextHour == GameRules.marketDayStartHour) {
        enteredMarketDay = true;
      }

      // (7) Evaluasi pencapaian (FR-PCP-02) - non-fatal agar tidak menggagalkan waktu yang sudah maju
      try {
        if (survivingPets.any((p) => p.stage == PetStage.dewasa)) {
          final a = await achievementTracker.unlockAchievement(
            id: AchievementId.tumbuhDewasa,
            currentHour: nextHour,
          );
          if (a != null) {
            unlocked.add(a);
          }
        }
        if (walletRepo.balance >= GameRules.achievementJuraganBalanceTarget) {
          final a = await achievementTracker.unlockAchievement(
            id: AchievementId.juragan,
            currentHour: nextHour,
          );
          if (a != null) {
            unlocked.add(a);
          }
        }
      } catch (_) {
        // Kegagalan penyimpanan achievement tidak membatalkan progres waktu yang sudah tersimpan.
      }
    }

    return AdvanceTimeResult(
      newHour: clockRepo.currentHour,
      hoursAdvanced: hours,
      completedExpeditionsCount: totalCompletedExpeditions,
      dailyAllowanceCoins: totalDailyAllowance,
      enteredMarketDay: enteredMarketDay,
      runawayPets: runawayPets,
      unlockedAchievements: unlocked,
    );
  }
}