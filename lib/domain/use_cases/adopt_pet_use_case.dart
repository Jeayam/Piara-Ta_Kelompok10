import '../constants/game_rules.dart';
import '../models/achievement.dart';
import '../models/pet.dart';
import '../repositories/game_clock_repository.dart';
import '../repositories/pet_repository.dart';
import '../repositories/wallet_repository.dart';
import 'achievement_tracker.dart';
import 'game_action_lock.dart';

class AdoptPetResult {
  final bool isSuccess;
  final String? errorMessage;
  final Pet? pet;
  final List<Achievement> unlockedAchievements;

  const AdoptPetResult({
    this.isSuccess = true,
    this.errorMessage,
    this.pet,
    this.unlockedAchievements = const [],
  });

  const AdoptPetResult.fail(this.errorMessage)
    : isSuccess = false,
      pet = null,
      unlockedAchievements = const [];
}

class AdoptPetUseCase {
  final PetRepository petRepo;
  final WalletRepository walletRepo;
  final GameClockRepository clockRepo;
  final AchievementTracker achievementTracker;
  final GameActionLock actionLock;
  final String Function() idGenerator;

  AdoptPetUseCase({
    required this.petRepo,
    required this.walletRepo,
    required this.clockRepo,
    required this.achievementTracker,
    GameActionLock? actionLock,
    String Function()? idGenerator,
  }) : actionLock = actionLock ?? GameActionLock(),
       idGenerator =
           idGenerator ??
           (() => 'pet_${DateTime.now().microsecondsSinceEpoch}');

  Future<AdoptPetResult> execute({
    required String name,
    PetSpecies species = PetSpecies.cat,
  }) {
    return actionLock.run(() async {
      final trimmedName = name.trim();
      if (trimmedName.length < GameRules.minPetNameLength ||
          trimmedName.length > GameRules.maxPetNameLength) {
        return const AdoptPetResult.fail(
          'Nama peliharaan harus ${GameRules.minPetNameLength}-${GameRules.maxPetNameLength} karakter',
        );
      }
      if (petRepo.isNameTaken(trimmedName)) {
        return const AdoptPetResult.fail('Nama peliharaan sudah digunakan');
      }

      // FR-PET-08: Jika belum ada / tidak ada pet tersisa, adopsi gratis tanpa syarat.
      final isFreeAdoption = petRepo.pets.isEmpty;

      if (!isFreeAdoption) {
        if (petRepo.pets.length >= GameRules.maxPets) {
          return const AdoptPetResult.fail(
            'Maksimal ${GameRules.maxPets} peliharaan',
          );
        }
        final hasTeenOrAdult = petRepo.pets.any(
          (p) => p.stage == PetStage.remaja || p.stage == PetStage.dewasa,
        );
        if (!hasTeenOrAdult) {
          return const AdoptPetResult.fail('Butuh peliharaan Remaja');
        }
        if (!walletRepo.canAfford(GameRules.adoptCostCoins)) {
          return const AdoptPetResult.fail('Koin tidak cukup');
        }
      }

      final hour = clockRepo.currentHour;
      final newPet = Pet(
        id: idGenerator(),
        name: trimmedName,
        species: species,
        hunger: GameRules.initialHunger,
        happiness: GameRules.initialHappiness,
        energy: GameRules.initialEnergy,
        age: GameRules.initialAge,
        cp: GameRules.initialCarePoints,
      );

      if (!isFreeAdoption) {
        await walletRepo.addTransaction(
          hour: hour,
          amount: -GameRules.adoptCostCoins,
          description: 'Adopsi $trimmedName',
        );
      }

      try {
        await petRepo.addPet(newPet);
      } catch (_) {
        if (!isFreeAdoption) {
          try {
            await walletRepo.addTransaction(
              hour: hour,
              amount: GameRules.adoptCostCoins,
              description: 'Batal adopsi $trimmedName',
            );
          } catch (_) {
            // Abaikan kegagalan kompensasi agar exception utama tetap dilempar.
          }
        }
        rethrow;
      }

      final unlocked = <Achievement>[];
      try {
        if (petRepo.pets.length >= GameRules.achievementKeluargaBesarTarget) {
          final a = await achievementTracker.unlockAchievement(
            id: AchievementId.keluargaBesar,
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
        // Kegagalan penyimpanan achievement tidak membatalkan adopsi yang sudah tersimpan.
      }

      return AdoptPetResult(pet: newPet, unlockedAchievements: unlocked);
    });
  }
}