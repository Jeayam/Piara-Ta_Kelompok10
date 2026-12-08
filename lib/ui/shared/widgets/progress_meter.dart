import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'status_badge.dart';

class ProgressMeter extends StatelessWidget {
  final String label;
  final int current;
  final int max;
  final IconData? icon;
  final String? trailingText;
  final String? alertTag;
  final bool isAlert;
  final Color? activeColor;

  const ProgressMeter({
    super.key,
    required this.label,
    required this.current,
    this.max = 100,
    this.icon,
    this.trailingText,
    this.alertTag,
    this.isAlert = false,
    this.activeColor,
  });

  @override
  Widget build(BuildContext context) {
    final safeMax = max <= 0 ? 1 : max;
    final clamped = current.clamp(0, safeMax);
    final ratio = clamped / safeMax;
    final barColor =
        activeColor ?? (isAlert ? AppColors.alertCoral : AppColors.sageGreen);

    return Column(
      children: [
        Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: 18, color: barColor),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.onSurface,
              ),
            ),
            if (isAlert && alertTag != null) ...[
              const SizedBox(width: 6),
              StatusBadge(
                label: alertTag!,
                backgroundColor: AppColors.errorContainer,
                foregroundColor: AppColors.onErrorContainer,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              ),
            ],
            const Spacer(),
            Text(
              trailingText ?? '$clamped/$safeMax',
              style: AppTheme.monoSmall.copyWith(
                color: isAlert ? AppColors.error : AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: ratio),
            duration: const Duration(milliseconds: 250),
            builder: (context, progress, _) => LinearProgressIndicator(
              value: progress,
              minHeight: 10,
              backgroundColor: AppColors.surfaceContainer,
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
        ),
      ],
    );
  }
}
