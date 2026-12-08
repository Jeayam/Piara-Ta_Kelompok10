import 'package:flutter_test/flutter_test.dart';
import 'package:vp_piaraku_kelompok_10/domain/constants/game_rules.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/achievement.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/pet.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/running_expedition.dart';
import 'package:vp_piaraku_kelompok_10/domain/use_cases/achievement_tracker.dart';
import 'package:vp_piaraku_kelompok_10/domain/use_cases/advance_time_use_case.dart';

import '../../helpers/fake_repositories.dart';

void main() {
  late FakeGameClockRepository clockRepo;
  late FakePetRepository petRepo;
  late FakeExpeditionRepository expeditionRepo;
  late FakeWalletRepository walletRepo;
  late FakeAchievementRepository achievementRepo;
  late AdvanceTimeUseCase useCase;

  void buildUseCase({
    int initialHour = 0,
    List<Pet>? pets,
    List<RunningExpedition>? runningExpeditions,
    int initialBalance = GameRules.initialCoins,
  }) {
    clockRepo = FakeGameClockRepository(initialHour: initialHour);
    petRepo = FakePetRepository(initialPets: pets ?? [makePet()]);
    expeditionRepo = FakeExpeditionRepository(
      runningExpeditions: runningExpeditions,
    );
    walletRepo = FakeWalletRepository(initialBalance: initialBalance);
    achievementRepo = FakeAchievementRepository();
    useCase = AdvanceTimeUseCase(
      clockRepo: clockRepo,
      petRepo: petRepo,
      expeditionRepo: expeditionRepo,
      walletRepo: walletRepo,
      achievementTracker: AchievementTracker(
        achievementRepository: achievementRepo,
        walletRepository: walletRepo,
      ),
    );
  }

  group('AdvanceTimeUseCase', () {
    test('skipOneHour memperbarui stat pet di rumah dan pet ekspedisi sesuai FR-WKT-03', () async {
      buildUseCase(
        pets: [
          makePet(
            id: 'home',
            name: 'Mochi',
            hunger: 20,
            happiness: 80,
            energy: 80,
            age: 5,
          ),
          makePet(
            id: 'exp',
            name: 'Oreo',
            hunger: 20,
            happiness: 80,
            energy: 80,
            age: 5,
          ),
        ],
        runningExpeditions: const [
          RunningExpedition(
            id: 'e1',
            petId: 'exp',
            petName: 'Oreo',
            destinationId: 'taman',
            destinationName: 'Taman',
            startHour: 0,
            endHour: 4,
          ),
        ],
      );

      final result = await useCase.skipOneHour();

      expect(result.isSuccess, isTrue);
      expect(result.newHour, 1);
      expect(result.hoursAdvanced, 1);

      final homePet = petRepo.getById('home')!;
      expect(homePet.hunger, 30);
      expect(homePet.happiness, 75);
      expect(homePet.energy, 75);
      expect(homePet.age, 6);

      final expPet = petRepo.getById('exp')!;
      expect(expPet.hunger, 25);
      expect(expPet.happiness, 80);
      expect(expPet.energy, 80);
      expect(expPet.age, 6);
    });

    test('sleepPet memajukan 3 jam: pet tidur pulih energi, pet lain di rumah tetap decay', () async {
      buildUseCase(
        pets: [
          makePet(
            id: 'sleeper',
            name: 'Mochi',
            hunger: 20,
            happiness: 80,
            energy: 30,
            age: 10,
          ),
          makePet(
            id: 'awake',
            name: 'Oreo',
            hunger: 20,
            happiness: 80,
            energy: 80,
            age: 10,
          ),
        ],
      );

      final result = await useCase.sleepPet('sleeper');

      expect(result.isSuccess, isTrue);
      expect(result.newHour, 3);
      expect(result.hoursAdvanced, 3);

      final sleeper = petRepo.getById('sleeper')!;
      expect(sleeper.energy, 90); // 30 + 3*20
      expect(sleeper.hunger, 35); // 20 + 3*5
      expect(sleeper.happiness, 80);
      expect(sleeper.age, 13);

      final awake = petRepo.getById('awake')!;
      expect(awake.hunger, 50); // 20 + 3*10
      expect(awake.happiness, 65); // 80 - 3*5
      expect(awake.energy, 65); // 80 - 3*5
      expect(awake.age, 13);
    });

    test('sleepPet menolak pet tidak ditemukan, sedang ekspedisi, dan energy >= 90', () async {
      buildUseCase(pets: [makePet(energy: 90)]);
      expect(
        (await useCase.sleepPet('unknown')).errorMessage,
        'Peliharaan tidak ditemukan',
      );
      expect((await useCase.sleepPet('pet_1')).errorMessage, 'Belum mengantuk');

      // Boundary: energy 89 diizinkan tidur
      buildUseCase(pets: [makePet(energy: 89)]);
      final ok = await useCase.sleepPet('pet_1');
      expect(ok.isSuccess, isTrue);
      expect(petRepo.getById('pet_1')!.energy, 100);

      // Pet ekspedisi ditolak
      buildUseCase(
        pets: [makePet(energy: 50)],
        runningExpeditions: const [
          RunningExpedition(
            id: 'e1',
            petId: 'pet_1',
            petName: 'Mochi',
            destinationId: 'taman',
            destinationName: 'Taman',
            startHour: 0,
            endHour: 3,
          ),
        ],
      );
      expect(
        (await useCase.sleepPet('pet_1')).errorMessage,
        'Sedang berekspedisi',
      );
    });

    test('memberikan uang saku +20 tepat pada kelipatan jam 24 termasuk saat melintasi lewat Tidur', () async {
      buildUseCase(
        initialHour: 22,
        pets: [makePet(energy: 40)],
        initialBalance: 280, // +20 di jam 24 -> 300 -> membuka Juragan (+20)
      );

      final result = await useCase.sleepPet('pet_1');

      expect(result.isSuccess, isTrue);
      expect(result.newHour, 25);
      expect(result.dailyAllowanceCoins, 20);
      expect(
        result.unlockedAchievements.map((a) => a.id),
        contains(AchievementId.juragan),
      );
      expect(walletRepo.balance, 320);

      final allowanceTx = walletRepo.transactions.firstWhere(
        (t) => t.description == 'Uang saku',
      );
      expect(allowanceTx.hour, 24);
      expect(allowanceTx.amount, 20);
    });

    test(
      'pet kabur setelah 24 jam sakit berturut-turut tanpa mengganggu pet lain',
      () async {
        buildUseCase(
          pets: [
            makePet(id: 'sick_pet', name: 'Mochi', hunger: 90, sickHours: 22),
            makePet(
              id: 'safe_pet',
              name: 'Oreo',
              hunger: 10,
              happiness: 90,
              energy: 90,
            ),
          ],
        );

        // Jam ke-23 sakit -> belum kabur
        final step1 = await useCase.skipOneHour();
        expect(step1.runawayPets, isEmpty);
        expect(petRepo.getById('sick_pet')!.sickHours, 23);

        // Jam ke-24 sakit -> kabur dan dihapus dari repository
        final step2 = await useCase.skipOneHour();
        expect(step2.runawayPets.length, 1);
        expect(step2.runawayPets.first.id, 'sick_pet');
        expect(petRepo.getById('sick_pet'), isNull);
        expect(petRepo.pets.length, 1);
        expect(petRepo.getById('safe_pet'), isNotNull);
      },
    );

    test(
      'jam sakit tidak bertambah dan pet tidak kabur selama ekspedisi',
      () async {
        buildUseCase(
          pets: [makePet(id: 'exp', hunger: 90, sickHours: 23)],
          runningExpeditions: const [
            RunningExpedition(
              id: 'e1',
              petId: 'exp',
              petName: 'Mochi',
              destinationId: 'hutan',
              destinationName: 'Hutan',
              startHour: 0,
              endHour: 5,
            ),
          ],
        );

        final result = await useCase.skipOneHour();
        expect(result.runawayPets, isEmpty);
        expect(petRepo.getById('exp')!.sickHours, 23);
      },
    );

    test('menyelesaikan ekspedisi tepat di endHour lalu menerapkan decay rumah pada jam berikutnya', () async {
      buildUseCase(
        initialHour: 4,
        pets: [
          makePet(id: 'sleeper', name: 'Mochi', energy: 30),
          makePet(
            id: 'explorer',
            name: 'Oreo',
            hunger: 20,
            happiness: 80,
            energy: 80,
            age: 10,
          ),
        ],
        runningExpeditions: const [
          RunningExpedition(
            id: 'e1',
            petId: 'explorer',
            petName: 'Oreo',
            destinationId: 'taman',
            destinationName: 'Taman',
            startHour: 3,
            endHour: 5,
          ),
        ],
      );

      // Tidur 3 jam (Hour 4 -> 5 -> 6 -> 7)
      final result = await useCase.sleepPet('sleeper');

      expect(result.completedExpeditionsCount, 1);
      expect(expeditionRepo.isPetOnExpedition('explorer'), isFalse);
      expect(expeditionRepo.pendingRewards.length, 1);
      expect(expeditionRepo.pendingRewards.first.completedHour, 5);

      // Jam 5: ekspedisi (+5 hunger) -> selesai; Jam 6 & 7: rumah (2x: +10 hunger, -5 happy, -5 energy)
      final explorer = petRepo.getById('explorer')!;
      expect(explorer.hunger, 45);
      expect(explorer.happiness, 70);
      expect(explorer.energy, 70);
      expect(explorer.age, 13);
    });

    test(
      'membuka pencapaian Tumbuh Dewasa saat usia mencapai 72 dengan CP >= 30',
      () async {
        buildUseCase(pets: [makePet(age: 71, cp: 30)]);

        final result = await useCase.skipOneHour();

        expect(petRepo.getById('pet_1')!.stage, PetStage.dewasa);
        expect(
          result.unlockedAchievements.map((a) => a.id),
          contains(AchievementId.tumbuhDewasa),
        );
        expect(walletRepo.balance, 140);
      },
    );
  });
}
