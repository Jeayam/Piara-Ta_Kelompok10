import 'package:flutter/material.dart';

import '../../../../domain/models/achievement.dart';
import '../widgets/achievement_banner.dart';
import '../widgets/global_app_bar.dart';
import '../widgets/global_bottom_nav_bar.dart';

class MainShellScreen extends StatefulWidget {
  final Listenable shellListenable;
  final int Function() getCoinBalance;
  final int Function() getCurrentHour;
  final Achievement? Function() getActiveBanner;
  final VoidCallback onDismissBanner;
  final VoidCallback onSkipHour;
import '../widgets/achievement_banner.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/global_app_bar.dart';
import '../widgets/global_bottom_nav_bar.dart';
import 'main_shell_view_model.dart';

class MainShellScreen extends StatefulWidget {
  final MainShellViewModel viewModel;
  final VoidCallback onOpenWallet;
  final Widget petsTab;
  final Widget shopTab;
  final Widget expeditionsTab;
  final Widget achievementsTab;

  const MainShellScreen({
    super.key,
    required this.shellListenable,
    required this.getCoinBalance,
    required this.getCurrentHour,
    required this.getActiveBanner,
    required this.onDismissBanner,
    required this.onSkipHour,
    required this.viewModel,
    required this.onOpenWallet,
    required this.petsTab,
    required this.shopTab,
    required this.expeditionsTab,
    required this.achievementsTab,
  });

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  int _selectedIndex = 0;

  static const _tabMeta = [
    (title: 'Pets', icon: Icons.pets),
    (title: 'Shop', icon: Icons.storefront),
    (title: 'Expeditions', icon: Icons.explore),
    (title: 'Achievements', icon: Icons.emoji_events),
  ];

  @override
  Widget build(BuildContext context) {
  static const _tabMeta = [
    (title: 'Peliharaan', icon: Icons.pets),
    (title: 'Toko', icon: Icons.storefront),
    (title: 'Ekspedisi', icon: Icons.explore),
    (title: 'Pencapaian', icon: Icons.emoji_events),
  ];

  @override
  void initState() {
    super.initState();
    widget.viewModel.addListener(_onViewModelChanged);
  }

  @override
  void didUpdateWidget(covariant MainShellScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.viewModel != widget.viewModel) {
      oldWidget.viewModel.removeListener(_onViewModelChanged);
      widget.viewModel.addListener(_onViewModelChanged);
    }
  }

  @override
  void dispose() {
    widget.viewModel.removeListener(_onViewModelChanged);
    super.dispose();
  }

  void _onViewModelChanged() {
    final msg = widget.viewModel.feedbackMessage;
    if (msg != null && mounted) {
      AppSnackbar.show(
        context,
        message: msg,
        isError: widget.viewModel.isFeedbackError,
      );
      widget.viewModel.clearFeedback();
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final pages = [
      widget.petsTab,
      widget.shopTab,
      widget.expeditionsTab,
      widget.achievementsTab,
    ];

    return ListenableBuilder(
      listenable: widget.shellListenable,
      builder: (context, _) {
        final meta = _tabMeta[_selectedIndex];
        final banner = widget.getActiveBanner();
      listenable: vm,
      builder: (context, _) {
        final meta = _tabMeta[vm.selectedIndex];
        final banner = vm.activeBanner;

        return Scaffold(
          appBar: GlobalAppBar(
            title: meta.title,
            leadingIcon: meta.icon,
            coinBalance: widget.getCoinBalance(),
            currentHour: widget.getCurrentHour(),
            onCoinTap: widget.onOpenWallet,
            onSkipHourTap: widget.onSkipHour,
          ),
          body: Stack(
            children: [
              IndexedStack(index: _selectedIndex, children: pages),
            coinBalance: vm.coinBalance,
            currentHour: vm.currentHour,
            onCoinTap: widget.onOpenWallet,
            onSkipHourTap: vm.skipOneHour,
          ),
          body: Stack(
            children: [
              IndexedStack(index: vm.selectedIndex, children: pages),
              if (banner != null)
                Positioned(
                  top: 4,
                  left: 0,
                  right: 0,
                  child: AchievementBanner(
                    achievement: banner,
                    onDismiss: widget.onDismissBanner,
                    onDismiss: vm.dismissBanner,
                  ),
                ),
            ],
          ),
          bottomNavigationBar: GlobalBottomNavBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (index) {
              setState(() => _selectedIndex = index);
            },
          ),
        );
      },
    );
  }
}
            selectedIndex: vm.selectedIndex,
            onDestinationSelected: vm.selectTab,
          ),
        );
      },
    );
  }
}
