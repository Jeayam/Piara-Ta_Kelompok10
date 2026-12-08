import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vp_piaraku_kelompok_10/domain/constants/game_rules.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/achievement.dart';
import 'package:vp_piaraku_kelompok_10/domain/use_cases/achievement_tracker.dart';
import 'package:vp_piaraku_kelompok_10/domain/use_cases/advance_time_use_case.dart';
import 'package:vp_piaraku_kelompok_10/domain/use_cases/game_action_lock.dart';
import 'package:vp_piaraku_kelompok_10/ui/shared/navigation/main_shell_screen.dart';
import 'package:vp_piaraku_kelompok_10/ui/shared/navigation/main_shell_view_model.dart';
import 'package:vp_piaraku_kelompok_10/ui/shared/widgets/achievement_banner.dart';

import '../../../helpers/fake_repositories.dart';

class _ErrorClockRepository extends FakeGameClockRepository {
  @override
  Future<void> advanceHourByOne() async {
    throw StateError('Gagal simpan jam');
  }
}

void main() {
  group('MainShellViewModel', () {
    test('skipOneHour memajukan jam dan melaporkan pesan Hari Pasar di Jam 48', () async {
      final petRepo = FakePetRepository(initialPets: [makePet()]);
      final walletRepo = FakeWalletRepository();
      final clockRepo = FakeGameClockRepository(
        initialHour: GameRules.marketDayStartHour - 1,
      );
      final expeditionRepo = FakeExpeditionRepository();
      final achievementRepo = FakeAchievementRepository();
      final tracker = AchievementTracker(
        achievementRepository: achievementRepo,
        walletRepository: walletRepo,
      );
      final vm = MainShellViewModel(
        walletRepo: walletRepo,
        clockRepo: clockRepo,
        achievementRepo: achievementRepo,
        advanceTimeUseCase: AdvanceTimeUseCase(
          clockRepo: clockRepo,
          petRepo: petRepo,
          expeditionRepo: expeditionRepo,
          walletRepo: walletRepo,
          achievementTracker: tracker,
          actionLock: GameActionLock(),
        ),
      );
      addTearDown(vm.dispose);

      await vm.skipOneHour();

      expect(vm.currentHour, GameRules.marketDayStartHour);
      expect(vm.isFeedbackError, isFalse);
      expect(vm.feedbackMessage, contains('Hari Pasar'));
      expect(vm.isBusy, isFalse);
    });

    test('menangkap exception penyimpanan jam dan mereset status sibuk', () async {
      final petRepo = FakePetRepository(initialPets: [makePet()]);
      final walletRepo = FakeWalletRepository();
      final clockRepo = _ErrorClockRepository();
      final expeditionRepo = FakeExpeditionRepository();
      final achievementRepo = FakeAchievementRepository();
      final tracker = AchievementTracker(
        achievementRepository: achievementRepo,
        walletRepository: walletRepo,
      );
      final vm = MainShellViewModel(
        walletRepo: walletRepo,
        clockRepo: clockRepo,
        achievementRepo: achievementRepo,
        advanceTimeUseCase: AdvanceTimeUseCase(
          clockRepo: clockRepo,
          petRepo: petRepo,
          expeditionRepo: expeditionRepo,
          walletRepo: walletRepo,
          achievementTracker: tracker,
        ),
      );
      addTearDown(vm.dispose);

      await vm.skipOneHour();

      expect(vm.isBusy, isFalse);
      expect(vm.isFeedbackError, isTrue);
      expect(vm.feedbackMessage, 'Terjadi kesalahan saat menyimpan data.');
    });
  });

  group('MainShellScreen Widget Test', () {
    testWidgets(
      'berpindah antar 4 tab berbahasa Indonesia dan menampilkan banner pencapaian',
      (tester) async {
        final petRepo = FakePetRepository(initialPets: [makePet()]);
        final walletRepo = FakeWalletRepository();
        final clockRepo = FakeGameClockRepository();
        final expeditionRepo = FakeExpeditionRepository();
        final achievementRepo = FakeAchievementRepository();
        final tracker = AchievementTracker(
          achievementRepository: achievementRepo,
          walletRepository: walletRepo,
        );
        final vm = MainShellViewModel(
          walletRepo: walletRepo,
          clockRepo: clockRepo,
          achievementRepo: achievementRepo,
          advanceTimeUseCase: AdvanceTimeUseCase(
            clockRepo: clockRepo,
            petRepo: petRepo,
            expeditionRepo: expeditionRepo,
            walletRepo: walletRepo,
            achievementTracker: tracker,
          ),
        );
        addTearDown(vm.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: MainShellScreen(
              viewModel: vm,
              onOpenWallet: () {},
              petsTab: const Center(child: Text('Konten Peliharaan')),
              shopTab: const Center(child: Text('Konten Toko')),
              expeditionsTab: const Center(child: Text('Konten Ekspedisi')),
              achievementsTab: const Center(child: Text('Konten Pencapaian')), 
              shellListenable: vm,
              getCoinBalance: () => vm.coinBalance,
              getCurrentHour: () => vm.currentHour,
              getActiveBanner: () => vm.activeBanner,
              onDismissBanner: vm.dismissBanner,
              onSkipHour: vm.skipOneHour,
            ),
          ),
        );

        expect(find.text('Konten Peliharaan'), findsOneWidget);

        await tester.tap(find.text('Toko'));
        await tester.pumpAndSettle();
        expect(vm.selectedIndex, 1);

        await tester.tap(find.text('Ekspedisi'));
        await tester.pumpAndSettle();
        expect(vm.selectedIndex, 2);

        await tester.tap(find.text('Pencapaian'));
        await tester.pumpAndSettle();
        expect(vm.selectedIndex, 3);

        // Banner pencapaian tampil saat achievement terbuka dan hilang saat ditutup
        await achievementRepo.unlock(
          id: AchievementId.sahabatPertama,
          currentHour: 1,
        );
        await tester.pump();
        expect(find.byType(AchievementBanner), findsOneWidget);

        vm.dismissBanner();
        await tester.pump();
        expect(find.byType(AchievementBanner), findsNothing);
      },
    );
  });
}