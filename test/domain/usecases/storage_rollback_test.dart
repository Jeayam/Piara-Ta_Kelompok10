import 'package:flutter_test/flutter_test.dart';
import 'package:vp_piaraku_kelompok_10/domain/constants/game_rules.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/achievement.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/inventory_item.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/pet.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/running_expedition.dart';
import 'package:vp_piaraku_kelompok_10/domain/use_cases/achievement_tracker.dart';
import 'package:vp_piaraku_kelompok_10/domain/use_cases/adopt_pet_use_case.dart';
import 'package:vp_piaraku_kelompok_10/domain/use_cases/advance_time_use_case.dart';
import 'package:vp_piaraku_kelompok_10/domain/use_cases/feed_pet_use_case.dart';
import 'package:vp_piaraku_kelompok_10/domain/use_cases/game_action_lock.dart';
import 'package:vp_piaraku_kelompok_10/domain/use_cases/play_pet_use_case.dart';

import '../../helpers/fake_repositories.dart';

class _ThrowingPetRepository extends FakePetRepository {
  _ThrowingPetRepository({super.initialPets});

  bool throwOnAddPet = false;
  bool throwOnUpdatePet = false;
  Duration updateDelay = Duration.zero;

  @override
  Future<void> addPet(Pet pet) async {
    if (throwOnAddPet) {
      throw StateError('Simulasi gagal menyimpan pet baru');
    }
    await super.addPet(pet);
  }

  @override
  Future<void> updatePet(Pet updatedPet) async {
    if (updateDelay > Duration.zero) {
      await Future<void>.delayed(updateDelay);
    }
    if (throwOnUpdatePet) {
      throw StateError('Simulasi gagal menyimpan pet');
    }
    await super.updatePet(updatedPet);
  }
}

class _ThrowingWalletRepository extends FakeWalletRepository {
  _ThrowingWalletRepository({super.initialBalance});

  bool throwOnAddTransaction = false;

  @override
  Future<void> addTransaction({
    required int hour,
    required int amount,
    required String description,
  }) async {
    if (throwOnAddTransaction) {
      throw StateError('Simulasi gagal menyimpan transaksi koin');
    }
    await super.addTransaction(
      hour: hour,
      amount: amount,
      description: description,
    );
  }
}

class _ThrowingClockRepository extends FakeGameClockRepository {
  _ThrowingClockRepository({super.initialHour});

  bool throwOnAdvanceHour = false;

  @override
  Future<void> advanceHourByOne() async {
    if (throwOnAdvanceHour) {
      throw StateError('Simulasi gagal menyimpan jam game');
    }
    await super.advanceHourByOne();
  }
}

class _ThrowingAchievementRepository extends FakeAchievementRepository {
  @override
  Future<Achievement?> unlock({
    required AchievementId id,
    required int currentHour,
  }) async {
    throw StateError('Simulasi gagal menyimpan achievement');
  }
}

void main() {
  group('Rollback penyimpanan lintas repository & serialisasi aksi', () {
    test(
      'AdoptPetUseCase mengembalikan koin adopsi jika penyimpanan pet baru gagal',
      () async {
        final petRepo = _ThrowingPetRepository(
          initialPets: [makePet(id: 'pet_1', age: GameRules.teenMinAge)],
        )..throwOnAddPet = true;
        final walletRepo = FakeWalletRepository(initialBalance: 200);
        final clockRepo = FakeGameClockRepository(initialHour: 4);
        final achievementRepo = FakeAchievementRepository();
        final tracker = AchievementTracker(
          achievementRepository: achievementRepo,
          walletRepository: walletRepo,
        );
        final useCase = AdoptPetUseCase(
          petRepo: petRepo,
          walletRepo: walletRepo,
          clockRepo: clockRepo,
          achievementTracker: tracker,
        );

        await expectLater(
          () => useCase.execute(name: 'Boba', species: PetSpecies.dog),
          throwsStateError,
        );

        expect(petRepo.pets.length, 1);
        expect(petRepo.pets.single.name, 'Mochi');
        expect(walletRepo.balance, 200);
      },
    );

    test(
      'FeedPetUseCase mengembalikan stok item jika penyimpanan status pet gagal',
      () async {
        final petRepo = _ThrowingPetRepository(
          initialPets: [makePet(hunger: 40, cp: 0)],
        )..throwOnUpdatePet = true;
        final inventoryRepo = FakeInventoryRepository(
          initialItems: <InventoryItem>[TestItems.biskuit(quantity: 2)],
        );
        final expeditionRepo = FakeExpeditionRepository();
        final clockRepo = FakeGameClockRepository();
        final walletRepo = FakeWalletRepository();
        final achievementRepo = FakeAchievementRepository();
        final tracker = AchievementTracker(
          achievementRepository: achievementRepo,
          walletRepository: walletRepo,
        );
        final useCase = FeedPetUseCase(
          petRepo: petRepo,
          inventoryRepo: inventoryRepo,
          expeditionRepo: expeditionRepo,
          clockRepo: clockRepo,
          walletRepo: walletRepo,
          achievementTracker: tracker,
        );

        await expectLater(
          () => useCase.execute(
            petId: 'pet_1',
            itemId: GameRules.biskuitItemId,
          ),
          throwsStateError,
        );

        expect(inventoryRepo.getQuantity(GameRules.biskuitItemId), 2);
        expect(petRepo.getById('pet_1')!.hunger, 40);
        expect(petRepo.getById('pet_1')!.cp, 0);
      },
    );

    test(
      'PlayPetUseCase memulihkan status pet jika penambahan koin bermain gagal',
      () async {
        final petRepo = FakePetRepository(
          initialPets: [makePet(hunger: 20, happiness: 50, energy: 60, cp: 2)],
        );
        final inventoryRepo = FakeInventoryRepository();
        final expeditionRepo = FakeExpeditionRepository();
        final walletRepo = _ThrowingWalletRepository(initialBalance: 100)
          ..throwOnAddTransaction = true;
        final clockRepo = FakeGameClockRepository();
        final achievementRepo = FakeAchievementRepository();
        final tracker = AchievementTracker(
          achievementRepository: achievementRepo,
          walletRepository: walletRepo,
        );
        final useCase = PlayPetUseCase(
          petRepo: petRepo,
          inventoryRepo: inventoryRepo,
          expeditionRepo: expeditionRepo,
          walletRepo: walletRepo,
          clockRepo: clockRepo,
          achievementTracker: tracker,
        );

        await expectLater(
          () => useCase.execute(petId: 'pet_1'),
          throwsStateError,
        );

        final pet = petRepo.getById('pet_1')!;
        expect(pet.hunger, 20);
        expect(pet.happiness, 50);
        expect(pet.energy, 60);
        expect(pet.cp, 2);
        expect(walletRepo.balance, 100);
      },
    );

    test(
      'AdvanceTimeUseCase memulihkan pet, uang saku, dan tidak menyelesaikan ekspedisi jika simpan jam gagal',
      () async {
        final petRepo = FakePetRepository(
          initialPets: [makePet(hunger: 20, happiness: 80, energy: 80, age: 23)],
        );
        final expeditionRepo = FakeExpeditionRepository(
          runningExpeditions: const [
            RunningExpedition(
              id: 'exp_1',
              petId: 'pet_1',
              petName: 'Mochi',
              destinationId: 'taman',
              destinationName: 'Taman',
              startHour: 22,
              endHour: 24,
            ),
          ],
        );
        final walletRepo = FakeWalletRepository(initialBalance: 100);
        final clockRepo = _ThrowingClockRepository(initialHour: 23)
          ..throwOnAdvanceHour = true;
        final achievementRepo = FakeAchievementRepository();
        final tracker = AchievementTracker(
          achievementRepository: achievementRepo,
          walletRepository: walletRepo,
        );
        final useCase = AdvanceTimeUseCase(
          clockRepo: clockRepo,
          petRepo: petRepo,
          expeditionRepo: expeditionRepo,
          walletRepo: walletRepo,
          achievementTracker: tracker,
        );

        await expectLater(() => useCase.skipOneHour(), throwsStateError);

        final pet = petRepo.getById('pet_1')!;
        expect(clockRepo.currentHour, 23);
        expect(pet.hunger, 20);
        expect(pet.happiness, 80);
        expect(pet.energy, 80);
        expect(pet.age, 23);
        expect(walletRepo.balance, 100);
        expect(expeditionRepo.isPetOnExpedition('pet_1'), isTrue);
        expect(expeditionRepo.pendingRewards, isEmpty);
      },
    );

    test(
      'kegagalan penyimpanan achievement tidak menggagalkan hasil utama FeedPetUseCase',
      () async {
        final petRepo = FakePetRepository(
          initialPets: [makePet(hunger: 40, cp: 0)],
        );
        final inventoryRepo = FakeInventoryRepository(
          initialItems: <InventoryItem>[TestItems.biskuit(quantity: 2)],
        );
        final expeditionRepo = FakeExpeditionRepository();
        final clockRepo = FakeGameClockRepository();
        final walletRepo = FakeWalletRepository();
        final tracker = AchievementTracker(
          achievementRepository: _ThrowingAchievementRepository(),
          walletRepository: walletRepo,
        );
        final useCase = FeedPetUseCase(
          petRepo: petRepo,
          inventoryRepo: inventoryRepo,
          expeditionRepo: expeditionRepo,
          clockRepo: clockRepo,
          walletRepo: walletRepo,
          achievementTracker: tracker,
        );

        final result = await useCase.execute(
          petId: 'pet_1',
          itemId: GameRules.biskuitItemId,
        );

        expect(result.isSuccess, isTrue);
        expect(result.updatedPet!.hunger, 25);
        expect(inventoryRepo.getQuantity(GameRules.biskuitItemId), 1);
      },
    );

    test(
      'AdvanceTimeUseCase mengeksekusi pemajuan waktu bersamaan secara serial tanpa kehilangan jam',
      () async {
        final petRepo = FakePetRepository(
          initialPets: [makePet(hunger: 10, happiness: 80, energy: 30, age: 0)],
        );
        final expeditionRepo = FakeExpeditionRepository();
        final walletRepo = FakeWalletRepository();
        final clockRepo = FakeGameClockRepository(initialHour: 0);
        final achievementRepo = FakeAchievementRepository();
        final tracker = AchievementTracker(
          achievementRepository: achievementRepo,
          walletRepository: walletRepo,
        );
        final useCase = AdvanceTimeUseCase(
          clockRepo: clockRepo,
          petRepo: petRepo,
          expeditionRepo: expeditionRepo,
          walletRepo: walletRepo,
          achievementTracker: tracker,
        );

        final results = await Future.wait([
          useCase.sleepPet('pet_1'),
          useCase.skipOneHour(),
        ]);

        expect(results[0].isSuccess, isTrue);
        expect(results[1].isSuccess, isTrue);
        expect(
          clockRepo.currentHour,
          GameRules.sleepDurationHours + GameRules.skipDurationHours,
        );
        expect(
          petRepo.getById('pet_1')!.age,
          GameRules.sleepDurationHours + GameRules.skipDurationHours,
        );
      },
    );

    test(
      'GameActionLock bersama mencegah FeedPetUseCase dan AdvanceTimeUseCase saling menimpa state pet',
      () async {
        final sharedLock = GameActionLock();
        final petRepo = _ThrowingPetRepository(
          initialPets: [
            makePet(hunger: 40, happiness: 80, energy: 80, age: 0, cp: 0),
          ],
        )..updateDelay = const Duration(milliseconds: 20);
        final inventoryRepo = FakeInventoryRepository(
          initialItems: <InventoryItem>[TestItems.biskuit(quantity: 1)],
        );
        final expeditionRepo = FakeExpeditionRepository();
        final walletRepo = FakeWalletRepository();
        final clockRepo = FakeGameClockRepository(initialHour: 0);
        final achievementRepo = FakeAchievementRepository();
        final tracker = AchievementTracker(
          achievementRepository: achievementRepo,
          walletRepository: walletRepo,
        );
        final feedUseCase = FeedPetUseCase(
          petRepo: petRepo,
          inventoryRepo: inventoryRepo,
          expeditionRepo: expeditionRepo,
          clockRepo: clockRepo,
          walletRepo: walletRepo,
          achievementTracker: tracker,
          actionLock: sharedLock,
        );
        final advanceUseCase = AdvanceTimeUseCase(
          clockRepo: clockRepo,
          petRepo: petRepo,
          expeditionRepo: expeditionRepo,
          walletRepo: walletRepo,
          achievementTracker: tracker,
          actionLock: sharedLock,
        );

        await Future.wait([
          feedUseCase.execute(petId: 'pet_1', itemId: GameRules.biskuitItemId),
          advanceUseCase.skipOneHour(),
        ]);

        final pet = petRepo.getById('pet_1')!;
        // Feed (-15 hunger, +1 cp) lalu Skip (+10 hunger, -5 happiness, -5 energy, +1 age)
        expect(pet.hunger, 35);
        expect(pet.happiness, 75);
        expect(pet.energy, 75);
        expect(pet.age, 1);
        expect(pet.cp, 1);
        expect(clockRepo.currentHour, 1);
        expect(inventoryRepo.getQuantity(GameRules.biskuitItemId), 0);
      },
    );
  });
}