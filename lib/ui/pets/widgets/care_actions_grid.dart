import 'package:flutter/material.dart';

import '../../../domain/constants/game_rules.dart';
import '../../shared/theme/app_theme.dart';
import '../../shared/widgets/app_card.dart';

class CareActionsGrid extends StatelessWidget {
  final bool isBusy;
  final VoidCallback onFeedTap;
  final VoidCallback onPlayTap;
  final VoidCallback onRestTap;
  final VoidCallback onSkipHourTap;

  const CareActionsGrid({
    super.key,
    required this.isBusy,
    required this.onFeedTap,
    required this.onPlayTap,
    required this.onRestTap,
    required this.onSkipHourTap,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 2.7,
      children: [
        _ActionTile(
          icon: Icons.bakery_dining,
          label: 'Beri Makan',
          onTap: isBusy ? null : onFeedTap,
        ),
        _ActionTile(
          icon: Icons.sports_esports,
          label: 'Bermain',
          onTap: isBusy ? null : onPlayTap,
        ),
        _ActionTile(
          icon: Icons.bedtime,
          label: 'Tidur',
          onTap: isBusy ? null : onRestTap,
        ),
        _ActionTile(
          icon: Icons.fast_forward,
          label:
              'Lewati ${GameRules.skipDurationHours} jam (+${GameRules.skipDurationHours})',
          isPrimary: true,
          onTap: isBusy ? null : onSkipHourTap,
        ),
      ],
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isPrimary;
  final VoidCallback? onTap;

  const _ActionTile({
    required this.icon,
    required this.label,
    this.isPrimary = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      color: isPrimary ? AppColors.primary : AppColors.cardWhite,
      borderColor: isPrimary ? AppColors.primary : AppColors.outlineVariant,
      onTap: onTap,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 20,
            color: isPrimary ? AppColors.onPrimary : AppColors.sageGreen,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isPrimary ? AppColors.onPrimary : AppColors.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}