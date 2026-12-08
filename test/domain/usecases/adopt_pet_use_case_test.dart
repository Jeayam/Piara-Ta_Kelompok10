import 'package:flutter_test/flutter_test.dart';
import 'package:vp_piaraku_kelompok_10/domain/constants/game_rules.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/achievement.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/pet.dart';
import 'package:vp_piaraku_kelompok_10/domain/use_cases/achievement_tracker.dart';
import 'package:vp_piaraku_kelompok_10/domain/use_cases/adopt_pet_use_case.dart';

import '../../helpers/fake_repositories.dart';

void main() {
  late FakePetRepository petRepo;
  late FakeWalletRepository walletRepo;
  late FakeGameClockRepository clockRepo;
  late FakeAchievementRepository achievementRepo;
  late AdoptPetUseCase useCase;
  late int idCounter;

  void buildUseCase({
    List<Pet>? pets,
    int initialBalance = GameRules.initialCoins,
    int initialHour = 0,
  }) {
    idCounter = 0;
    petRepo = FakePetRepository(initialPets: pets ?? const []);
    walletRepo = FakeWalletRepository(initialBalance: initialBalance);
    clockRepo = FakeGameClockRepository(initialHour: initialHour);
    achievementRepo = FakeAchievementRepository();
    useCase = AdoptPetUseCase(
      petRepo: petRepo,
      walletRepo: walletRepo,
      clockRepo: clockRepo,
      achievementTracker: AchievementTracker(
        achievementRepository: achievementRepo,
        walletRepository: walletRepo,
      ),
      idGenerator: () => 'gen_pet_${++idCounter}',
    );
  }

  group('AdoptPetUseCase', () {
    test('adopsi gratis saat belum ada pet (meski saldo 0) dengan stat awal standar', () async {
      buildUseCase(pets: const [], initialBalance: 0);

      final result = await useCase.execute(
        name: '  Mochi  ',
        species: PetSpecies.dog,
      );

      expect(result.isSuccess, isTrue);
      expect(result.pet!.name, 'Mochi');
      expect(result.pet!.species, PetSpecies.dog);
      expect(result.pet!.hunger, GameRules.initialHunger);
      expect(result.pet!.happiness, GameRules.initialHappiness);
      expect(result.pet!.energy, GameRules.initialEnergy);
      expect(result.pet!.age, 0);
      expect(result.pet!.cp, 0);
      expect(petRepo.pets.length, 1);
      expect(walletRepo.balance, 0);
      expect(walletRepo.transactions, isEmpty);
    });

    test(
      'adopsi pet ke-2 membutuhkan pet Remaja/Dewasa dan memotong 150 koin',
      () async {
        buildUseCase(
          pets: [makePet(id: 'pet_1', name: 'Mochi', age: 24)],
          initialBalance: 150,
          initialHour: 24,
        );

        final result = await useCase.execute(name: 'Oreo');

        expect(result.isSuccess, isTrue);
        expect(petRepo.pets.length, 2);
        expect(walletRepo.balance, 0);
        expect(walletRepo.transactions.first.amount, -150);
        expect(walletRepo.transactions.first.description, 'Adopsi Oreo');
      },
    );

    test('adopsi pet ke-3 membuka Keluarga Besar (+50) dan dapat memicu Juragan (+20)', () async {
      buildUseCase(
        pets: [
          makePet(id: 'pet_1', name: 'Mochi', age: 24),
          makePet(id: 'pet_2', name: 'Oreo', age: 5),
        ],
        initialBalance:
            400, // 400 - 150 = 250 + 50 (Keluarga Besar) = 300 -> Juragan (+20)
      );

      final result = await useCase.execute(name: 'Boba');

      expect(result.isSuccess, isTrue);
      expect(petRepo.pets.length, 3);
      expect(
        result.unlockedAchievements.map((a) => a.id),
        containsAll([AchievementId.keluargaBesar, AchievementId.juragan]),
      );
      expect(walletRepo.balance, 320);
    });

    test(
      'validasi panjang nama (1..12 karakter) dan duplikasi case-insensitive',
      () async {
        buildUseCase(
          pets: [makePet(id: 'pet_1', name: 'Mochi', age: 24)],
          initialBalance: 300,
        );

        expect(
          (await useCase.execute(name: '   ')).errorMessage,
          'Nama peliharaan harus 1-12 karakter',
        );
        expect(
          (await useCase.execute(name: '1234567890123')).errorMessage,
          'Nama peliharaan harus 1-12 karakter',
        );
        expect(
          (await useCase.execute(name: 'mOcHi')).errorMessage,
          'Nama peliharaan sudah digunakan',
        );

        final exactly12 = await useCase.execute(name: '123456789012');
        expect(exactly12.isSuccess, isTrue);
      },
    );

    test('menolak adopsi jika sudah 3 pet, belum ada Remaja, atau koin kurang dari 150', () async {
      // Sudah maksimal 3 pet
      buildUseCase(
        pets: [
          makePet(id: '1', name: 'A', age: 24),
          makePet(id: '2', name: 'B', age: 24),
          makePet(id: '3', name: 'C', age: 24),
        ],
        initialBalance: 500,
      );
      expect(
        (await useCase.execute(name: 'D')).errorMessage,
        'Maksimal 3 peliharaan',
      );

      // Semua pet masih Bayi
      buildUseCase(
        pets: [makePet(id: '1', name: 'A', age: 23)],
        initialBalance: 500,
      );
      expect(
        (await useCase.execute(name: 'B')).errorMessage,
        'Butuh peliharaan Remaja',
      );

      // Koin tidak cukup
      buildUseCase(
        pets: [makePet(id: '1', name: 'A', age: 24)],
        initialBalance: 149,
      );
      expect(
        (await useCase.execute(name: 'B')).errorMessage,
        'Koin tidak cukup',
      );
    });
  });
}
