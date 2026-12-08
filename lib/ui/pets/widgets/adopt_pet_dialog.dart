import 'package:flutter/material.dart';

import '../../../domain/constants/game_rules.dart';
import '../../../domain/models/pet.dart';
import '../../shared/theme/app_theme.dart';
import '../../shared/widgets/status_badge.dart';
import 'pet_species_selector.dart';

class AdoptPetDialog extends StatefulWidget {
  final int cost;
  final Future<bool> Function(String name, PetSpecies species) onAdopt;

  const AdoptPetDialog({super.key, required this.cost, required this.onAdopt});

  static Future<void> show(
    BuildContext context, {
    required int cost,
    required Future<bool> Function(String name, PetSpecies species) onAdopt,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => AdoptPetDialog(cost: cost, onAdopt: onAdopt),
    );
  }

  @override
  State<AdoptPetDialog> createState() => _AdoptPetDialogState();
}

class _AdoptPetDialogState extends State<AdoptPetDialog> {
  final _nameController = TextEditingController();
  PetSpecies _selectedSpecies = PetSpecies.cat;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.cardWhite,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.sageGreen),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Adopsi Peliharaan Baru',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurface,
                    ),
                  ),
                ),
                StatusBadge(
                  label: widget.cost == 0 ? 'Gratis' : '${widget.cost} Koin',
                  backgroundColor: AppColors.secondaryContainer,
                  foregroundColor: AppColors.onSecondaryContainer,
                  isMonospace: true,
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _nameController,
              maxLength: GameRules.maxPetNameLength,
              decoration: InputDecoration(
                hintText:
                    'Nama peliharaan (${GameRules.minPetNameLength}-${GameRules.maxPetNameLength} karakter)',
                filled: true,
                fillColor: AppColors.surfaceContainerLow,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.outlineVariant),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: AppColors.sageGreen,
                    width: 1.5,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            PetSpeciesSelector(
              selectedSpecies: _selectedSpecies,
              onChanged: (species) =>
                  setState(() => _selectedSpecies = species),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () async {
                final ok = await widget.onAdopt(
                  _nameController.text,
                  _selectedSpecies,
                );
                if (ok && context.mounted) {
                  Navigator.of(context).pop();
                }
              },
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                backgroundColor: AppColors.primary,
                shape: const StadiumBorder(),
              ),
              child: const Text(
                'Adopsi',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}