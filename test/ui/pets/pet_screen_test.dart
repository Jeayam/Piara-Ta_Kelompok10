import 'package:flutter/material.dart';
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
import 'package:vp_piaraku_kelompok_10/ui/pets/pet_screen.dart';

import '../../helpers/fake_repositories.dart';

void main() {
  void setMobileViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  PetsViewModel createViewModel({
    required FakePetRepository petRepo,
    required FakeGameClockRepository clockRepo,
    required FakeWalletRepository walletRepo,
    required FakeInventoryRepository inventoryRepo,
  }) {
    final expeditionRepo = FakeExpeditionRepository();
    final achievementRepo = FakeAchievementRepository();
    final tracker = AchievementTracker(
      achievementRepository: achievementRepo,
      walletRepository: walletRepo,
    );

    return PetsViewModel(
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

  group('PetsScreen Widget Test', () {
    testWidgets('menampilkan EmptyStateView ketika belum ada peliharaan', (
      tester,
    ) async {
      setMobileViewport(tester);
      final vm = createViewModel(
        petRepo: FakePetRepository(initialPets: const []),
        clockRepo: FakeGameClockRepository(),
        walletRepo: FakeWalletRepository(),
        inventoryRepo: FakeInventoryRepository(),
      );

      await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: PetsScreen(viewModel: vm))),
      );

      expect(find.text('Belum Ada Peliharaan'), findsOneWidget);
      expect(find.text('Adopsi Gratis'), findsOneWidget);
    });

    testWidgets(
      'tombol Bermain, Tidur, dan Lewati 1 jam memanggil ViewModel dan memperbarui state',
      (tester) async {
        setMobileViewport(tester);
        final petRepo = FakePetRepository(
          initialPets: [makePet(id: 'pet_1', name: 'Mochi', energy: 50)],
        );
        final clockRepo = FakeGameClockRepository(initialHour: 0);
        final walletRepo = FakeWalletRepository(initialBalance: 100);
        final inventoryRepo = FakeInventoryRepository(
          initialItems: <InventoryItem>[TestItems.biskuit(quantity: 2)],
        );
        final vm = createViewModel(
          petRepo: petRepo,
          clockRepo: clockRepo,
          walletRepo: walletRepo,
          inventoryRepo: inventoryRepo,
        );

        await tester.pumpWidget(
          MaterialApp(home: Scaffold(body: PetsScreen(viewModel: vm))),
        );

        expect(find.text('Mochi'), findsWidgets);
        expect(find.text('Lapar'), findsOneWidget);
        expect(find.text('Bahagia'), findsOneWidget);
        expect(find.text('Energi'), findsOneWidget);

        // Tekan tombol Bermain
        await tester.ensureVisible(find.text('Bermain'));
        await tester.tap(find.text('Bermain'));
        await tester.pumpAndSettle();

        expect(walletRepo.balance, 100 + GameRules.playCoinsBaby);

        // Tekan tombol Tidur
        await tester.ensureVisible(find.text('Tidur'));
        await tester.tap(find.text('Tidur'));
        await tester.pumpAndSettle();

        expect(clockRepo.currentHour, GameRules.sleepDurationHours);

        // Tekan tombol Lewati 1 jam (+1)
        const skipLabel =
            'Lewati ${GameRules.skipDurationHours} jam (+${GameRules.skipDurationHours})';
        await tester.ensureVisible(find.text(skipLabel));
        await tester.tap(find.text(skipLabel));
        await tester.pumpAndSettle();

        expect(
          clockRepo.currentHour,
          GameRules.sleepDurationHours + GameRules.skipDurationHours,
        );
      },
    );

    testWidgets(
      'mengganti pet aktif lewat PetSwitcherRow dan memberi makan lewat FeedItemSheet',
      (tester) async {
        setMobileViewport(tester);
        final petRepo = FakePetRepository(
          initialPets: [
            makePet(id: 'pet_1', name: 'Mochi', hunger: 40),
            makePet(
              id: 'pet_2',
              name: 'Boba',
              species: PetSpecies.dog,
              hunger: 55,
            ),
          ],
        );
        final clockRepo = FakeGameClockRepository();
        final walletRepo = FakeWalletRepository();
        final inventoryRepo = FakeInventoryRepository(
          initialItems: <InventoryItem>[TestItems.biskuit(quantity: 2)],
        );
        final vm = createViewModel(
          petRepo: petRepo,
          clockRepo: clockRepo,
          walletRepo: walletRepo,
          inventoryRepo: inventoryRepo,
        );

        await tester.pumpWidget(
          MaterialApp(home: Scaffold(body: PetsScreen(viewModel: vm))),
        );

        // Pindah ke pet kedua ('Boba')
        await tester.tap(find.text('Boba'));
        await tester.pumpAndSettle();
        expect(petRepo.selectedPetId, 'pet_2');

        // Buka sheet Beri Makan lalu pilih Biskuit
        await tester.ensureVisible(find.text('Beri Makan'));
        await tester.tap(find.text('Beri Makan'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Biskuit'));
        await tester.pumpAndSettle();

        expect(petRepo.getById('pet_2')!.hunger, 40);
        expect(inventoryRepo.getQuantity(GameRules.biskuitItemId), 1);
      },
    );
  });
}