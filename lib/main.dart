
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'dependencies.dart';
import 'ui/achievements/achievement_screen.dart';
import 'ui/expeditions/expedition_screen.dart';
import 'ui/onboarding/onboarding_screen.dart';
import 'ui/pets/pet_screen.dart';
import 'ui/shared/navigation/main_shell_screen.dart';
import 'ui/shared/theme/app_theme.dart';
import 'ui/shop/shop_screen.dart';
import 'ui/wallet/wallet_screen.dart';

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
        title: 'Piara\'Ta',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const PiaraKuRoot(),
      ),
    );
  }
}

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
      expeditionsTab: ExpeditionScreen(
        viewModel: dependencies.expeditionViewModel,
      ),
      achievementsTab: AchievementScreen(
        viewModel: dependencies.achievementViewModel,
      ),
      viewModel: shellViewModel,
    );
  }
}
