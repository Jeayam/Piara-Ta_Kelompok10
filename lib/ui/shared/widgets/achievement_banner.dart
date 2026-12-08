import 'package:flutter/material.dart';
import '../../../../domain/models/achievement.dart';
import '../theme/app_theme.dart';

class AchievementBanner extends StatelessWidget {
  final Achievement achievement;
  final VoidCallback onDismiss;

  const AchievementBanner({
    super.key,
    required this.achievement,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.cardWhite,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.coinAmber, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: AppColors.onSurface.withValues(alpha: 0.10),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                color: AppColors.secondaryContainer,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.emoji_events,
                color: AppColors.coinAmber,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Pencapaian Terbuka: ${achievement.title} (+${achievement.rewardCoins} Koin)',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSurface,
                ),
              ),
            ),
            IconButton(
              onPressed: onDismiss,
              tooltip: 'Tutup',
              icon: const Icon(
                Icons.close,
                size: 20,
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}