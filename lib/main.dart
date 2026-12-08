
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'dependencies.dart';

import 'ui/onboarding/onboarding_screen.dart';
import 'ui/shop/shop_screen.dart';
import 'ui/pets/pet_screen.dart';
import 'ui/wallet/wallet_screen.dart';

import 'ui/expeditions/expedition_view_model.dart';
import 'ui/achievements/achievement_view_model.dart';
import 'ui/shared/navigation/main_shell_screen.dart';
import 'ui/shared/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final dependencies = await AppDependencies.create();

  runApp(
    PiaraKuApp(dependencies: dependencies),
  );
}

class PiaraKuApp extends StatelessWidget {
  const PiaraKuApp({
    super.key,
    required this.dependencies,
  });

  final AppDependencies dependencies;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: dependencies.providers,
      child: MaterialApp(
        title: 'PiaraKu',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const PiaraKuRoot(),
      ),
    );
  }
}

// Determines whether the user should see onboarding or the main application.

class PiaraKuRoot extends StatelessWidget {
  const PiaraKuRoot({super.key});

  @override
  Widget build(BuildContext context) {
    final dependencies = context.read<AppDependencies>();

    return ListenableBuilder(
      listenable: dependencies.clockRepository,
      builder: (context, _) {
        final isGameStarted =
            dependencies.clockRepository.isGameStarted;

        if (!isGameStarted) {
          return OnboardingScreen(
            viewModel: dependencies.onboardingViewModel,
          );
        }

        return const PiaraKuHome();
      },
    );
  }
}

// Main application navigation.
class PiaraKuHome extends StatelessWidget {
  const PiaraKuHome({super.key});

  @override
  Widget build(BuildContext context) {
    final dependencies = context.read<AppDependencies>();

    final shellViewModel = dependencies.mainShellViewModel;

    return MainShellScreen(
      shellListenable: shellViewModel,

      getCoinBalance: () => shellViewModel.coinBalance,
      getCurrentHour: () => shellViewModel.currentHour,
      getActiveBanner: () => shellViewModel.activeBanner,

      onDismissBanner: shellViewModel.dismissBanner,
      onSkipHour: shellViewModel.skipOneHour,

      onOpenWallet: () {
        Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => WalletScreen(
              viewModel: dependencies.walletViewModel,
            ),
          ),
        );
      },

      petsTab: PetsScreen(
        viewModel: dependencies.petsViewModel,
      ),

      shopTab: ShopScreen(
        viewModel: dependencies.shopViewModel,
      ),

      expeditionsTab: const ExpeditionsPlaceholder(),

      achievementsTab: const AchievementsPlaceholder(),

      viewModel: shellViewModel,
    );
  }
}

// Temporary screen until ExpeditionScreen is implemented.
class ExpeditionsPlaceholder extends StatelessWidget {
  const ExpeditionsPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ExpeditionViewModel>();

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.explore_outlined,
            size: 48,
          ),
          const SizedBox(height: 12),
          const Text(
            'Expeditions',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            '${viewModel.destinations.length} destinations available',
          ),
          Text(
            '${viewModel.runningExpeditions.length} active expeditions',
          ),
          Text(
            '${viewModel.pendingRewards.length} pending rewards',
          ),
        ],
      ),
    );
  }
}

// Temporary screen until AchievementScreen is implemented.
class AchievementsPlaceholder extends StatelessWidget {
  const AchievementsPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<AchievementViewModel>();

    final achievements = viewModel.achievements;

    final unlockedCount = achievements
        .where((achievement) => achievement.isUnlocked)
        .length;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.emoji_events_outlined,
            size: 48,
          ),
          const SizedBox(height: 12),
          const Text(
            'Achievements',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            '$unlockedCount / ${achievements.length} achievements unlocked',
          ),
        ],
      ),
    );
  }
}
