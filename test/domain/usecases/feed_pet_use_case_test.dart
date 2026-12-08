import 'package:flutter_test/flutter_test.dart';
import 'package:vp_piaraku_kelompok_10/domain/constants/game_rules.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/achievement.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/pet.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/running_expedition.dart';
import 'package:vp_piaraku_kelompok_10/domain/use_cases/achievement_tracker.dart';
import 'package:vp_piaraku_kelompok_10/domain/use_cases/feed_pet_use_case.dart';

import '../../helpers/fake_repositories.dart';

void main() {
  late FakePetRepository petRepo;
  late FakeInventoryRepository inventoryRepo;
  late FakeExpeditionRepository expeditionRepo;
  late FakeGameClockRepository clockRepo;
  late FakeWalletRepository walletRepo;
  late FakeAchievementRepository achievementRepo;
  late AchievementTracker achievementTracker;
  late FeedPetUseCase useCase;

  void buildUseCase({
    List<Pet>? pets,
    List<dynamic>? items,
    List<RunningExpedition>? runningExpeditions,
    int initialHour = 0,
    int initialBalance = GameRules.initialCoins,
    Set<AchievementId> preUnlocked = const {},
  }) {
    petRepo = FakePetRepository(initialPets: pets ?? [makePet(hunger: 40)]);
    inventoryRepo = FakeInventoryRepository(
      initialItems: items?.cast() ?? [TestItems.biskuit(quantity: 2)],
    );
    expeditionRepo = FakeExpeditionRepository(
      runningExpeditions: runningExpeditions,
    );
    clockRepo = FakeGameClockRepository(initialHour: initialHour);
    walletRepo = FakeWalletRepository(initialBalance: initialBalance);
    achievementRepo = FakeAchievementRepository(preUnlocked: preUnlocked);
    achievementTracker = AchievementTracker(
      achievementRepository: achievementRepo,
      walletRepository: walletRepo,
    );
    useCase = FeedPetUseCase(
      petRepo: petRepo,
      inventoryRepo: inventoryRepo,
      expeditionRepo: expeditionRepo,
      clockRepo: clockRepo,
      walletRepo: walletRepo,
      achievementTracker: achievementTracker,
    );
  }

  group('FeedPetUseCase', () {
    test('memberi Biskuit mengurangi hunger 15, menambah CP 1, dan membuka Sahabat Pertama sekali', () async {
      buildUseCase();

      final first = await useCase.execute(
        petId: 'pet_1',
        itemId: GameRules.biskuitItemId,
      );

      expect(first.isSuccess, isTrue);
      expect(first.updatedPet!.hunger, 25);
      expect(first.updatedPet!.cp, 1);
      expect(inventoryRepo.getQuantity(GameRules.biskuitItemId), 1);
      expect(
        first.unlockedAchievements.map((a) => a.id),
        contains(AchievementId.sahabatPertama),
      );
      expect(walletRepo.balance, 110);

      // Pemberian kedua tidak membuka Sahabat Pertama lagi
      final second = await useCase.execute(
        petId: 'pet_1',
        itemId: GameRules.biskuitItemId,
      );

      expect(second.isSuccess, isTrue);
      expect(second.updatedPet!.hunger, 10);
      expect(second.updatedPet!.cp, 2);
      expect(inventoryRepo.getItem(GameRules.biskuitItemId), isNull);
      expect(second.unlockedAchievements, isEmpty);
      expect(walletRepo.balance, 110);
    });

    test(
      'memberi Ikan Bakar mengurangi hunger 35 dan ter-clamp di 0',
      () async {
        buildUseCase(
          pets: [makePet(hunger: 20)],
          items: [TestItems.ikan(quantity: 1)],
          preUnlocked: {AchievementId.sahabatPertama},
        );

        final result = await useCase.execute(
          petId: 'pet_1',
          itemId: GameRules.ikanItemId,
        );

        expect(result.isSuccess, isTrue);
        expect(result.updatedPet!.hunger, 0);
        expect(result.updatedPet!.cp, 1);
        expect(inventoryRepo.getQuantity(GameRules.ikanItemId), 0);
      },
    );

    test('memberi Obat menyembuhkan pet Sakit, reset sickHours, dan membuka Dokter Hewan', () async {
      buildUseCase(
        pets: [makePet(hunger: 85, happiness: 5, sickHours: 12)],
        items: [TestItems.obat(quantity: 1)],
        preUnlocked: {AchievementId.sahabatPertama},
      );

      final result = await useCase.execute(
        petId: 'pet_1',
        itemId: GameRules.obatItemId,
      );

      expect(result.isSuccess, isTrue);
      expect(result.updatedPet!.hunger, 55);
      expect(result.updatedPet!.happiness, 35);
      expect(result.updatedPet!.status, isNot(PetStatus.sakit));
      expect(result.updatedPet!.sickHours, 0);
      expect(result.updatedPet!.cp, 1);
      expect(
        result.unlockedAchievements.map((a) => a.id),
        contains(AchievementId.dokterHewan),
      );
      expect(walletRepo.balance, 115);
    });

    test('Vitamin menambah energy 40 dan hanya bisa dipakai sekali per hari simulasi', () async {
      buildUseCase(
        pets: [makePet(energy: 50)],
        items: [TestItems.vitamin(quantity: 2)],
        initialHour: 5, // Day 1
        preUnlocked: {AchievementId.sahabatPertama},
      );

      final first = await useCase.execute(
        petId: 'pet_1',
        itemId: GameRules.vitaminItemId,
      );
      expect(first.isSuccess, isTrue);
      expect(first.updatedPet!.energy, 90);
      expect(first.updatedPet!.lastVitaminDay, 1);

      // Masih Day 1 (Hour 23) -> ditolak
      clockRepo.setHour(23);
      final sameDay = await useCase.execute(
        petId: 'pet_1',
        itemId: GameRules.vitaminItemId,
      );
      expect(sameDay.isSuccess, isFalse);
      expect(sameDay.errorMessage, 'Sudah minum vitamin hari ini');
      expect(inventoryRepo.getQuantity(GameRules.vitaminItemId), 1);

      // Masuk Day 2 (Hour 24) -> berhasil dan ter-clamp ke 100
      clockRepo.setHour(24);
      final nextDay = await useCase.execute(
        petId: 'pet_1',
        itemId: GameRules.vitaminItemId,
      );
      expect(nextDay.isSuccess, isTrue);
      expect(nextDay.updatedPet!.energy, 100);
      expect(nextDay.updatedPet!.lastVitaminDay, 2);
      expect(inventoryRepo.getQuantity(GameRules.vitaminItemId), 0);
    });

    test(
      'menolak seluruh kondisi tidak valid sesuai FR-PET-02 dan FR-PET-05',
      () async {
        // Pet tidak ditemukan
        buildUseCase();
        final missingPet = await useCase.execute(
          petId: 'unknown',
          itemId: GameRules.biskuitItemId,
        );
        expect(missingPet.isSuccess, isFalse);
        expect(missingPet.errorMessage, 'Peliharaan tidak ditemukan');

        // Pet sedang ekspedisi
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
        final onExp = await useCase.execute(
          petId: 'pet_1',
          itemId: GameRules.biskuitItemId,
        );
        expect(onExp.isSuccess, isFalse);
        expect(onExp.errorMessage, 'Sedang berekspedisi');

        // Barang habis
        buildUseCase(items: []);
        final emptyItem = await useCase.execute(
          petId: 'pet_1',
          itemId: GameRules.biskuitItemId,
        );
        expect(emptyItem.isSuccess, isFalse);
        expect(emptyItem.errorMessage, 'Barang habis');

        // Mainan (Bola) tidak bisa dipakai untuk Feed
        buildUseCase(items: [TestItems.bola()]);
        final toy = await useCase.execute(
          petId: 'pet_1',
          itemId: GameRules.ballItemId,
        );
        expect(toy.isSuccess, isFalse);
        expect(toy.errorMessage, 'Mainan hanya digunakan saat Bermain');

        // Pet Sakit diberi Makanan / Vitamin -> ditolak
        buildUseCase(
          pets: [makePet(hunger: 80)],
          items: [TestItems.biskuit(), TestItems.vitamin()],
        );
        final sickFood = await useCase.execute(
          petId: 'pet_1',
          itemId: GameRules.biskuitItemId,
        );
        expect(sickFood.isSuccess, isFalse);
        expect(sickFood.errorMessage, 'Sedang sakit, beri Obat dulu');

        final sickVit = await useCase.execute(
          petId: 'pet_1',
          itemId: GameRules.vitaminItemId,
        );
        expect(sickVit.isSuccess, isFalse);
        expect(sickVit.errorMessage, 'Sedang sakit, beri Obat dulu');

        // Pet tidak Sakit diberi Obat -> ditolak
        buildUseCase(
          pets: [makePet(hunger: 40, happiness: 80)],
          items: [TestItems.obat()],
        );
        final healthyMed = await useCase.execute(
          petId: 'pet_1',
          itemId: GameRules.obatItemId,
        );
        expect(healthyMed.isSuccess, isFalse);
        expect(healthyMed.errorMessage, 'Tidak sedang sakit');

        // Hunger < 10 diberi Makanan -> ditolak, tepat 10 -> berhasil
        buildUseCase(pets: [makePet(hunger: 9)], items: [TestItems.biskuit()]);
        final tooFull = await useCase.execute(
          petId: 'pet_1',
          itemId: GameRules.biskuitItemId,
        );
        expect(tooFull.isSuccess, isFalse);
        expect(tooFull.errorMessage, 'Masih kenyang');
      },
    );

    test('membuka Tumbuh Dewasa saat CP mencapai 30 pada Age >= 72 dan Juragan saat saldo >= 300', () async {
      buildUseCase(
        pets: [makePet(hunger: 30, age: 72, cp: 29)],
        items: [TestItems.biskuit()],
        initialBalance:
            250, // +10 Sahabat Pertama +40 Tumbuh Dewasa = 300 -> Juragan (+20)
      );

      final result = await useCase.execute(
        petId: 'pet_1',
        itemId: GameRules.biskuitItemId,
      );

      expect(result.isSuccess, isTrue);
      expect(result.updatedPet!.stage, PetStage.dewasa);
      expect(
        result.unlockedAchievements.map((a) => a.id),
        containsAll([
          AchievementId.sahabatPertama,
          AchievementId.tumbuhDewasa,
          AchievementId.juragan,
        ]),
      );
      expect(walletRepo.balance, 320);
    });
  });
}
