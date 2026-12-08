import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class EmptyStateView extends StatelessWidget {
  final String title;
  final String description;
  final String? imageAsset;
  final IconData? icon;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onActionTap;

  const EmptyStateView({
    super.key,
    required this.title,
    required this.description,
    this.imageAsset,
    this.icon,
    this.actionLabel,
    this.actionIcon,
    this.onActionTap,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (imageAsset != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Image.asset(
                  imageAsset!,
                  height: 200,
                  fit: BoxFit.contain,
                ),
              )
            else if (icon != null)
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: AppColors.surfaceVariant,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 32, color: AppColors.primary),
              ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              description,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.onSurfaceVariant),
            ),
            if (actionLabel != null && onActionTap != null) ...[
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: onActionTap,
                icon: Icon(actionIcon ?? Icons.add),
                label: Text(actionLabel!),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(200, 48),
                  backgroundColor: AppColors.primary,
                  shape: const StadiumBorder(),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
