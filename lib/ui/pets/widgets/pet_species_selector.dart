import 'package:flutter/material.dart';

import '../../../domain/models/pet.dart';
import '../../shared/theme/app_theme.dart';
import '../../shared/utils/pet_assets.dart';
import '../../shared/widgets/app_card.dart';

class PetSpeciesSelector extends StatelessWidget {
  final PetSpecies selectedSpecies;
  final ValueChanged<PetSpecies> onChanged;
  final String? label;

  const PetSpeciesSelector({
    super.key,
    required this.selectedSpecies,
    required this.onChanged,
    this.label = 'Pilih Jenis Peliharaan',
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null) ...[
          Text(
            label!,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 8),
        ],
        Row(
          children: List.generate(PetSpecies.values.length, (index) {
            final species = PetSpecies.values[index];
            final isSelected = selectedSpecies == species;
            final isLast = index == PetSpecies.values.length - 1;

            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: isLast ? 0 : 8),
                child: _SpeciesOptionCard(
                  species: species,
                  isSelected: isSelected,
                  onTap: () => onChanged(species),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _SpeciesOptionCard extends StatelessWidget {
  final PetSpecies species;
  final bool isSelected;
  final VoidCallback onTap;

  const _SpeciesOptionCard({
    required this.species,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        AppCard(
          padding: const EdgeInsets.all(8),
          borderRadius: 16,
          color: isSelected ? AppColors.surfaceVariant : AppColors.cardWhite,
          borderColor: isSelected
              ? AppColors.sageGreen
              : AppColors.outlineVariant,
          borderWidth: isSelected ? 2 : 1,
          onTap: onTap,
          child: SizedBox(
            width: double.infinity,
            child: Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset(
                    PetAssets.profileImage(species),
                    width: 56,
                    height: 56,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  PetAssets.speciesLabel(species),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (isSelected)
          Positioned(
            top: 6,
            right: 6,
            child: IgnorePointer(
              child: Container(
                width: 20,
                height: 20,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check,
                  size: 13,
                  color: AppColors.onPrimary,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
