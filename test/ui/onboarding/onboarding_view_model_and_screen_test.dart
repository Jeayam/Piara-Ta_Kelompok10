import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vp_piaraku_kelompok_10/domain/constants/game_rules.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/pet.dart';
import 'package:vp_piaraku_kelompok_10/domain/use_cases/achievement_tracker.dart';
import 'package:vp_piaraku_kelompok_10/domain/use_cases/adopt_pet_use_case.dart';
import 'package:vp_piaraku_kelompok_10/ui/onboarding/onboarding_screen.dart';
import 'package:vp_piaraku_kelompok_10/ui/onboarding/onboarding_view_model.dart';

import '../../helpers/fake_repositories.dart';

class _FailingAdoptPetRepository extends FakePetRepository {
  @override
  Future<void> addPet(Pet pet) async {
    throw StateError('Storage rusak');
  }
}

void main() {
  group('OnboardingViewModel', () {
    test('menolak nama kosong dan menandai showNameError', () async {
      final petRepo = FakePetRepository();
      final walletRepo = FakeWalletRepository();
      final clockRepo = FakeGameClockRepository(isGameStarted: false);
      final achievementRepo = FakeAchievementRepository();
      final adoptUseCase = AdoptPetUseCase(
        petRepo: petRepo,
        walletRepo: walletRepo,
        clockRepo: clockRepo,
        achievementTracker: AchievementTracker(
          achievementRepository: achievementRepo,
          walletRepository: walletRepo,
        ),
      );
      final vm = OnboardingViewModel(
        adoptPetUseCase: adoptUseCase,
        petRepo: petRepo,
        clockRepo: clockRepo,
      );

      final ok = await vm.submitAdoption('   ');

      expect(ok, isFalse);
      expect(vm.showNameError, isTrue);
      expect(vm.isSubmitting, isFalse);
      expect(petRepo.pets, isEmpty);
      expect(clockRepo.isGameStarted, isFalse);
    });

    test(
      'mengadopsi pet pertama gratis, menyimpannya sebagai pet aktif, dan menyetel isGameStarted',
      () async {
        final petRepo = FakePetRepository();
        final walletRepo = FakeWalletRepository(initialBalance: 100);
        final clockRepo = FakeGameClockRepository(isGameStarted: false);
        final achievementRepo = FakeAchievementRepository();
        final adoptUseCase = AdoptPetUseCase(
          petRepo: petRepo,
          walletRepo: walletRepo,
          clockRepo: clockRepo,
          achievementTracker: AchievementTracker(
            achievementRepository: achievementRepo,
            walletRepository: walletRepo,
          ),
        );
        final vm = OnboardingViewModel(
          adoptPetUseCase: adoptUseCase,
          petRepo: petRepo,
          clockRepo: clockRepo,
        );

        vm.selectSpecies(PetSpecies.dog);
        vm.onNameChanged('Kiko');
        final ok = await vm.submitAdoption('Kiko');

        expect(ok, isTrue);
        expect(vm.isSubmitting, isFalse);
        expect(vm.errorMessage, isNull);
        expect(petRepo.pets.length, 1);
        expect(petRepo.selectedPet?.name, 'Kiko');
        expect(petRepo.selectedPet?.species, PetSpecies.dog);
        expect(walletRepo.balance, 100);
        expect(clockRepo.isGameStarted, isTrue);
      },
    );

    test(
      'mereset isSubmitting dan mengisi errorMessage saat storage melempar exception',
      () async {
        final petRepo = _FailingAdoptPetRepository();
        final walletRepo = FakeWalletRepository();
        final clockRepo = FakeGameClockRepository(isGameStarted: false);
        final achievementRepo = FakeAchievementRepository();
        final adoptUseCase = AdoptPetUseCase(
          petRepo: petRepo,
          walletRepo: walletRepo,
          clockRepo: clockRepo,
          achievementTracker: AchievementTracker(
            achievementRepository: achievementRepo,
            walletRepository: walletRepo,
          ),
        );
        final vm = OnboardingViewModel(
          adoptPetUseCase: adoptUseCase,
          petRepo: petRepo,
          clockRepo: clockRepo,
        );

        final ok = await vm.submitAdoption('Mochi');

        expect(ok, isFalse);
        expect(vm.isSubmitting, isFalse);
        expect(vm.errorMessage, isNotNull);
        expect(clockRepo.isGameStarted, isFalse);
      },
    );
  });

  group('OnboardingScreen Widget Test', () {
    testWidgets(
      'menampilkan validasi saat submit kosong lalu berhasil adopsi saat nama diisi',
      (tester) async {
        final petRepo = FakePetRepository();
        final walletRepo = FakeWalletRepository();
        final clockRepo = FakeGameClockRepository(isGameStarted: false);
        final achievementRepo = FakeAchievementRepository();
        final adoptUseCase = AdoptPetUseCase(
          petRepo: petRepo,
          walletRepo: walletRepo,
          clockRepo: clockRepo,
          achievementTracker: AchievementTracker(
            achievementRepository: achievementRepo,
            walletRepository: walletRepo,
          ),
        );
        final vm = OnboardingViewModel(
          adoptPetUseCase: adoptUseCase,
          petRepo: petRepo,
          clockRepo: clockRepo,
        );
        var completed = false;

        await tester.pumpWidget(
          MaterialApp(
            home: OnboardingScreen(
              viewModel: vm,
              onAdoptionSuccess: () => completed = true,
            ),
          ),
        );

        // Submit dalam kondisi kosong -> muncul pesan validasi
        await tester.ensureVisible(find.text('Mulai Merawat'));
        await tester.tap(find.text('Mulai Merawat'));
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Masukkan nama ${GameRules.minPetNameLength}-${GameRules.maxPetNameLength} karakter',
          ),
          findsOneWidget,
        );
        expect(completed, isFalse);

        // Isi nama lalu submit -> adopsi berhasil
        await tester.enterText(find.byType(TextField), 'Mochi');
        await tester.pump();
        expect(find.text('5/${GameRules.maxPetNameLength}'), findsOneWidget);

        await tester.ensureVisible(find.text('Mulai Merawat'));
        await tester.tap(find.text('Mulai Merawat'));
        await tester.pumpAndSettle();

        expect(completed, isTrue);
        expect(petRepo.pets.single.name, 'Mochi');
        expect(clockRepo.isGameStarted, isTrue);
      },
    );
  });
}