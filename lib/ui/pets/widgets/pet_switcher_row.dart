import 'package:flutter/material.dart';

import '../../../domain/constants/game_rules.dart';
import '../../../domain/models/pet.dart';
import '../../shared/theme/app_theme.dart';
import '../../shared/utils/pet_assets.dart';
import '../../shared/widgets/app_card.dart';

class PetSwitcherRow extends StatelessWidget {
  final List<Pet> pets;
  final String selectedPetId;
  final ValueChanged<String> onSelectPet;
  final VoidCallback onAddPetTap;

  const PetSwitcherRow({
    super.key,
    required this.pets,
    required this.selectedPetId,
    required this.onSelectPet,
    required this.onAddPetTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(GameRules.maxPets, (index) {
        final isLast = index == GameRules.maxPets - 1;
        if (index < pets.length) {
          final pet = pets[index];
          final isSelected = pet.id == selectedPetId;

          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: isLast ? 0 : 8),
              child: AppCard(
                padding: const EdgeInsets.all(8),
                color: isSelected
                    ? AppColors.surfaceVariant
                    : AppColors.cardWhite,
                borderColor: isSelected
                    ? AppColors.sageGreen
                    : AppColors.outlineVariant,
                borderWidth: isSelected ? 2 : 1,
                onTap: () => onSelectPet(pet.id),
                child: Column(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected
                              ? AppColors.sageGreen
                              : AppColors.outlineVariant,
                        ),
                      ),
                      child: ClipOval(
                        child: Image.asset(
                          PetAssets.profileImage(pet.species),
                          width: 40,
                          height: 40,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      pet.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                    Text(
                      '${PetAssets.speciesLabel(pet.species)} • ${PetAssets.statusLabel(pet.status)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: isSelected
                            ? AppColors.onPrimaryContainer
                            : AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: isLast ? 0 : 8),
            child: AppCard(
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 8),
              color: AppColors.surfaceContainerLow,
              onTap: onAddPetTap,
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.add_circle_outline,
                    color: AppColors.primary,
                    size: 26,
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Adopsi',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }
}