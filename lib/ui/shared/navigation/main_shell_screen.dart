import 'package:flutter/material.dart';
import 'package:vp_piaraku_kelompok_10/ui/shared/navigation/main_shell_view_model.dart';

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
    required this.onOpenWallet,
    required this.petsTab,
    required this.shopTab,
    required this.expeditionsTab,
    required this.achievementsTab, required MainShellViewModel viewModel,
  });

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  static const _tabMeta = [
    (title: 'Pets', icon: Icons.pets),
    (title: 'Shop', icon: Icons.storefront),
    (title: 'Expeditions', icon: Icons.explore),
    (title: 'Achievements', icon: Icons.emoji_events),
  ];

  @override
  Widget build(BuildContext context) {
    final pages = [
      widget.petsTab,
      widget.shopTab,
      widget.expeditionsTab,
      widget.achievementsTab,
    ];

    return ListenableBuilder(
      listenable: widget.shellListenable,
      builder: (context, _) {
        final selectedIndex = (widget.shellListenable as MainShellViewModel).selectedIndex;
        final meta = _tabMeta[selectedIndex];
        final banner = widget.getActiveBanner();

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
              IndexedStack(index: selectedIndex, children: pages),
              if (banner != null)
                Positioned(
                  top: 4,
                  left: 0,
                  right: 0,
                  child: AchievementBanner(
                    achievement: banner,
                    onDismiss: widget.onDismissBanner,
                  ),
                ),
            ],
          ),
          bottomNavigationBar: GlobalBottomNavBar(
            selectedIndex: selectedIndex,
            onDestinationSelected: (index) {
              (widget.shellListenable as MainShellViewModel)
                .selectTab(index);
          },
          ),
        );
      },
    );
  }
}