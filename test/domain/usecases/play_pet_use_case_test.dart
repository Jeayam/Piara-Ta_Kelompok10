import 'package:flutter_test/flutter_test.dart';
import 'package:vp_piaraku_kelompok_10/domain/constants/game_rules.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/achievement.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/pet.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/running_expedition.dart';
import 'package:vp_piaraku_kelompok_10/domain/use_cases/achievement_tracker.dart';
import 'package:vp_piaraku_kelompok_10/domain/use_cases/play_pet_use_case.dart';

import '../../helpers/fake_repositories.dart';

void main() {
  late FakePetRepository petRepo;
  late FakeInventoryRepository inventoryRepo;
  late FakeExpeditionRepository expeditionRepo;
  late FakeGameClockRepository clockRepo;
  late FakeWalletRepository walletRepo;
  late FakeAchievementRepository achievementRepo;
  late PlayPetUseCase useCase;

  void buildUseCase({
    List<Pet>? pets,
    bool withBall = false,
    List<RunningExpedition>? runningExpeditions,
    int initialHour = 4,
    int initialBalance = GameRules.initialCoins,
  }) {
    petRepo = FakePetRepository(initialPets: pets ?? [makePet(happiness: 60)]);
    inventoryRepo = FakeInventoryRepository(
      initialItems: withBall ? [TestItems.bola()] : const [],
    );
    expeditionRepo = FakeExpeditionRepository(
      runningExpeditions: runningExpeditions,
    );
    clockRepo = FakeGameClockRepository(initialHour: initialHour);
    walletRepo = FakeWalletRepository(initialBalance: initialBalance);
    achievementRepo = FakeAchievementRepository();
    useCase = PlayPetUseCase(
      petRepo: petRepo,
      inventoryRepo: inventoryRepo,
      expeditionRepo: expeditionRepo,
      clockRepo: clockRepo,
      walletRepo: walletRepo,
      achievementTracker: AchievementTracker(
        achievementRepository: achievementRepo,
        walletRepository: walletRepo,
      ),
    );
  }

  group('PlayPetUseCase', () {
    test('bermain tanpa Bola menambah happiness 15, energy -10, hunger +5, CP +1, dan koin Bayi +3', () async {
      buildUseCase(pets: [makePet(happiness: 60, energy: 80, hunger: 20)]);

      final result = await useCase.execute(petId: 'pet_1');

      expect(result.isSuccess, isTrue);
      expect(result.usedBall, isFalse);
      expect(result.coinsEarned, 3);
      expect(result.updatedPet!.happiness, 75);
      expect(result.updatedPet!.energy, 70);
      expect(result.updatedPet!.hunger, 25);
      expect(result.updatedPet!.cp, 1);
      expect(walletRepo.balance, 103);
      expect(walletRepo.transactions.first.description, 'Main');
      expect(walletRepo.transactions.first.amount, 3);
    });

    test('bermain dengan Bola memberi bonus happiness +25 dan Bola bersifat permanen', () async {
      buildUseCase(
        pets: [makePet(happiness: 60, energy: 80, hunger: 20)],
        withBall: true,
      );

      final result = await useCase.execute(petId: 'pet_1');

      expect(result.isSuccess, isTrue);
      expect(result.usedBall, isTrue);
      expect(result.updatedPet!.happiness, 85);
      expect(inventoryRepo.hasBall, isTrue);
      expect(inventoryRepo.getQuantity(GameRules.ballItemId), 1);
    });

    test(
      'reward koin bermain menyesuaikan tahap Remaja (+5) dan Dewasa (+8)',
      () async {
        buildUseCase(pets: [makePet(id: 'remaja', age: 24, cp: 5)]);
        final remajaResult = await useCase.execute(petId: 'remaja');
        expect(remajaResult.coinsEarned, 5);
        expect(walletRepo.balance, 105);

        buildUseCase(pets: [makePet(id: 'dewasa', age: 72, cp: 30)]);
        final dewasaResult = await useCase.execute(petId: 'dewasa');
        expect(dewasaResult.coinsEarned, 8);
        // 100 awal + 8 main Dewasa + 40 achievement Tumbuh Dewasa
        expect(walletRepo.balance, 148);
      },
    );

    test(
      'batas energi bermain: energy 15 berhasil, energy 14 ditolak',
      () async {
        buildUseCase(pets: [makePet(energy: 15)]);
        final ok = await useCase.execute(petId: 'pet_1');
        expect(ok.isSuccess, isTrue);
        expect(ok.updatedPet!.energy, 5);

        buildUseCase(pets: [makePet(energy: 14)]);
        final fail = await useCase.execute(petId: 'pet_1');
        expect(fail.isSuccess, isFalse);
        expect(fail.errorMessage, 'Terlalu lelah');
      },
    );

    test('menolak bermain jika pet tidak ditemukan, sedang ekspedisi, atau sedang sakit', () async {
      buildUseCase();
      expect(
        (await useCase.execute(petId: 'ghost')).errorMessage,
        'Peliharaan tidak ditemukan',
      );

      buildUseCase(
        runningExpeditions: const [
          RunningExpedition(
            id: 'exp_1',
            petId: 'pet_1',
            petName: 'Mochi',
            destinationId: 'taman',
            destinationName: 'Taman',
            startHour: 0,
            endHour: 2,
          ),
        ],
      );
      expect(
        (await useCase.execute(petId: 'pet_1')).errorMessage,
        'Sedang berekspedisi',
      );

      buildUseCase(pets: [makePet(happiness: 10)]);
      expect(
        (await useCase.execute(petId: 'pet_1')).errorMessage,
        'Sedang sakit',
      );
    });

    test('membuka Tumbuh Dewasa dan Juragan saat syarat terpenuhi', () async {
      buildUseCase(
        pets: [makePet(age: 72, cp: 29)],
        initialBalance:
            255, // +5 Main (Remaja) +40 Tumbuh Dewasa = 300 -> Juragan (+20)
      );

      final result = await useCase.execute(petId: 'pet_1');

      expect(result.isSuccess, isTrue);
      expect(result.coinsEarned, 5);
      expect(result.updatedPet!.stage, PetStage.dewasa);
      expect(
        result.unlockedAchievements.map((a) => a.id),
        containsAll([AchievementId.tumbuhDewasa, AchievementId.juragan]),
      );
      expect(walletRepo.balance, 320);
    });
  });
}
