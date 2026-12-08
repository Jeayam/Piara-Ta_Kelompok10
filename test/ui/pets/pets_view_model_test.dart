import 'package:flutter_test/flutter_test.dart';
import 'package:vp_piaraku_kelompok_10/domain/constants/game_rules.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/inventory_item.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/pet.dart';
import 'package:vp_piaraku_kelompok_10/domain/use_cases/achievement_tracker.dart';
import 'package:vp_piaraku_kelompok_10/domain/use_cases/adopt_pet_use_case.dart';
import 'package:vp_piaraku_kelompok_10/domain/use_cases/advance_time_use_case.dart';
import 'package:vp_piaraku_kelompok_10/domain/use_cases/feed_pet_use_case.dart';
import 'package:vp_piaraku_kelompok_10/domain/use_cases/play_pet_use_case.dart';
import 'package:vp_piaraku_kelompok_10/ui/pets/pet_view_model.dart';

import '../../helpers/fake_repositories.dart';

class _ErrorOnUpdatePetRepository extends FakePetRepository {
  _ErrorOnUpdatePetRepository({super.initialPets});

  bool shouldThrow = false;

  @override
  Future<void> updatePet(Pet updatedPet) async {
    if (shouldThrow) {
      throw StateError('Disk penuh');
    }
    await super.updatePet(updatedPet);
  }
}

void main() {
  late _ErrorOnUpdatePetRepository petRepo;
  late FakeGameClockRepository clockRepo;
  late FakeWalletRepository walletRepo;
  late FakeInventoryRepository inventoryRepo;
  late FakeExpeditionRepository expeditionRepo;
  late FakeAchievementRepository achievementRepo;
  late PetsViewModel viewModel;

  void setUpViewModel({
    List<Pet>? pets,
    List<InventoryItem>? items,
    int initialBalance = GameRules.initialCoins,
  }) {
    petRepo = _ErrorOnUpdatePetRepository(
      initialPets: pets ?? [makePet(id: 'pet_1', name: 'Mochi', hunger: 40)],
    );
    clockRepo = FakeGameClockRepository(initialHour: 0);
    walletRepo = FakeWalletRepository(initialBalance: initialBalance);
    inventoryRepo = FakeInventoryRepository(
      initialItems: items ?? <InventoryItem>[TestItems.biskuit(quantity: 2)],
    );
    expeditionRepo = FakeExpeditionRepository();
    achievementRepo = FakeAchievementRepository();
    final tracker = AchievementTracker(
      achievementRepository: achievementRepo,
      walletRepository: walletRepo,
    );

    viewModel = PetsViewModel(
      petRepo: petRepo,
      clockRepo: clockRepo,
      walletRepo: walletRepo,
      inventoryRepo: inventoryRepo,
      expeditionRepo: expeditionRepo,
      achievementRepo: achievementRepo,
      feedPetUseCase: FeedPetUseCase(
        petRepo: petRepo,
        inventoryRepo: inventoryRepo,
        expeditionRepo: expeditionRepo,
        clockRepo: clockRepo,
        walletRepo: walletRepo,
        achievementTracker: tracker,
      ),
      playPetUseCase: PlayPetUseCase(
        petRepo: petRepo,
        inventoryRepo: inventoryRepo,
        expeditionRepo: expeditionRepo,
        walletRepo: walletRepo,
        clockRepo: clockRepo,
        achievementTracker: tracker,
      ),
      adoptPetUseCase: AdoptPetUseCase(
        petRepo: petRepo,
        walletRepo: walletRepo,
        clockRepo: clockRepo,
        achievementTracker: tracker,
      ),
      advanceTimeUseCase: AdvanceTimeUseCase(
        clockRepo: clockRepo,
        petRepo: petRepo,
        expeditionRepo: expeditionRepo,
        walletRepo: walletRepo,
        achievementTracker: tracker,
      ),
    );
  }

  group('PetsViewModel', () {
    test(
      'feedSelectedPet memperbarui stat pet dan mengirim feedback sukses',
      () async {
        setUpViewModel();

        await viewModel.feedSelectedPet(GameRules.biskuitItemId);

        expect(viewModel.selectedPet!.hunger, 25);
        expect(viewModel.isFeedbackError, isFalse);
        expect(viewModel.feedbackMessage, contains('Mochi'));
        expect(viewModel.isBusy, isFalse);
      },
    );

    test(
      'playWithSelectedPet menambah koin sesuai stage dan menampilkan bonus bola',
      () async {
        setUpViewModel(
          items: <InventoryItem>[TestItems.bola(quantity: 1)],
          initialBalance: 100,
        );

        await viewModel.playWithSelectedPet();

        expect(viewModel.coinBalance, 100 + GameRules.playCoinsBaby);
        expect(viewModel.isFeedbackError, isFalse);
        expect(viewModel.feedbackMessage, contains('Bonus Bola'));
      },
    );

    test('sleepSelectedPet dan skipOneHour memajukan jam dengan benar', () async {
      setUpViewModel(pets: [makePet(energy: 40)]);

      await viewModel.sleepSelectedPet();
      expect(viewModel.currentHour, GameRules.sleepDurationHours);
      expect(viewModel.selectedPet!.energy, 100);

      await viewModel.skipOneHour();
      expect(
        viewModel.currentHour,
        GameRules.sleepDurationHours + GameRules.skipDurationHours,
      );
    });

    test(
      'adoptPet menambah pet kedua dan otomatis memilihnya sebagai pet aktif',
      () async {
        setUpViewModel(
          pets: [
            makePet(
              id: 'pet_1',
              name: 'Mochi',
              age: GameRules.teenMinAge,
            ),
          ],
          initialBalance: 200,
        );

        expect(viewModel.canAdoptMore, isTrue);
        expect(viewModel.adoptCost, GameRules.adoptCostCoins);

        final ok = await viewModel.adoptPet(
          name: 'Boba',
          species: PetSpecies.dog,
        );

        expect(ok, isTrue);
        expect(viewModel.pets.length, 2);
        expect(viewModel.selectedPet!.name, 'Boba');
        expect(viewModel.coinBalance, 50);
      },
    );

    test(
      'menangkap exception repository menjadi feedback error tanpa terjebak busy',
      () async {
        setUpViewModel();
        petRepo.shouldThrow = true;

        await viewModel.feedSelectedPet(GameRules.biskuitItemId);

        expect(viewModel.isBusy, isFalse);
        expect(viewModel.isFeedbackError, isTrue);
        expect(
          viewModel.feedbackMessage,
          'Terjadi kesalahan saat menyimpan data.',
        );
      },
    );
  });
}