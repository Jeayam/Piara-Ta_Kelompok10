import 'package:flutter/material.dart';

import '../../../domain/constants/game_rules.dart';
import '../../../domain/models/pet.dart';
import '../../shared/theme/app_theme.dart';
import '../../shared/utils/pet_assets.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/progress_meter.dart';
import '../../shared/widgets/status_badge.dart';

class ActivePetHeroCard extends StatelessWidget {
  final Pet pet;
  final bool isOnExpedition;

  const ActivePetHeroCard({
    super.key,
    required this.pet,
    required this.isOnExpedition,
  });

  @override
  Widget build(BuildContext context) {
    final isAlertStatus = pet.status != PetStatus.sehat;

    return AppCard(
      showShadow: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pet.name,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${PetAssets.stageLabel(pet.stage)} • Umur: ${pet.age} jam • CP: ${pet.cp}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              StatusBadge(
                label: PetAssets.statusLabel(pet.status),
                icon: isAlertStatus ? Icons.warning_rounded : Icons.favorite,
                backgroundColor: isAlertStatus
                    ? AppColors.errorContainer
                    : AppColors.surfaceVariant,
                foregroundColor: isAlertStatus
                    ? AppColors.onErrorContainer
                    : AppColors.onPrimaryContainer,
                iconColor: isAlertStatus ? AppColors.error : AppColors.sageGreen,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            height: 210,
            decoration: BoxDecoration(
              color: AppColors.creamBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.outlineVariant),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  PetAssets.homeImage(pet.species, pet.stage),
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => Image.asset(
                    PetAssets.fallbackHomeImage(pet.species),
                    fit: BoxFit.contain,
                  ),
                ),
                if (isOnExpedition)
                  const Positioned(
                    top: 10,
                    right: 10,
                    child: StatusBadge(
                      label: 'Sedang Ekspedisi',
                      icon: Icons.explore,
                      backgroundColor: AppColors.secondaryContainer,
                      foregroundColor: AppColors.onSecondaryContainer,
                      iconColor: AppColors.secondary,
                      borderColor: AppColors.coinAmber,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ProgressMeter(
            icon: Icons.restaurant,
            label: 'Lapar',
            current: pet.hunger,
            isAlert: pet.hunger >= GameRules.hungryThreshold,
            alertTag: pet.hunger >= GameRules.sickHungerThreshold
                ? 'Sakit'
                : 'Lapar',
          ),
          const SizedBox(height: 10),
          ProgressMeter(
            icon: Icons.sentiment_satisfied_alt,
            label: 'Bahagia',
            current: pet.happiness,
            isAlert: pet.happiness <= GameRules.lowHappinessThreshold,
            alertTag: pet.happiness <= GameRules.sickHappinessThreshold
                ? 'Sakit'
                : 'Rendah',
          ),
          const SizedBox(height: 10),
          ProgressMeter(
            icon: Icons.bolt,
            label: 'Energi',
            current: pet.energy,
            isAlert: pet.energy <= GameRules.tiredEnergyThreshold,
            alertTag: 'Lelah',
          ),
        ],
      ),
    );
  }
}