import 'package:flutter/material.dart';

import '../../domain/constants/game_rules.dart';
import '../pets/widgets/pet_species_selector.dart';
import '../shared/theme/app_theme.dart';
import '../shared/utils/pet_assets.dart';
import '../shared/widgets/app_card.dart';
import '../shared/widgets/app_snackbar.dart';
import 'onboarding_view_model.dart';

class OnboardingScreen extends StatefulWidget {
  final OnboardingViewModel viewModel;
  final VoidCallback? onAdoptionSuccess;

  const OnboardingScreen({
    super.key,
    required this.viewModel,
    this.onAdoptionSuccess,
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _nameController = TextEditingController();
  final _nameFocusNode = FocusNode();

  @override
  void dispose() {
    _nameController.dispose();
    _nameFocusNode.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final vm = widget.viewModel;
    final ok = await vm.submitAdoption(_nameController.text);
    if (!mounted) return;

    if (ok) {
      widget.onAdoptionSuccess?.call();
      return;
    }

    if (vm.showNameError) {
      _nameFocusNode.requestFocus();
      return;
    }

    final err = vm.errorMessage;
    if (err != null) {
      AppSnackbar.show(context, message: err, isError: true);
      vm.clearError();
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;

    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: AppColors.creamBg,
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 32,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 448),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppCard(
                        showShadow: true,
                        padding: const EdgeInsets.all(12),
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.outlineVariant),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Image.asset(
                            PetAssets.dashboardHero,
                            width: double.infinity,
                            height: 176,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        'Selamat Datang di PiaraKu',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 24,
                          height: 30 / 24,
                          letterSpacing: -0.2,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Beri nama peliharaan pertamamu',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15,
                          height: 22 / 15,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _nameController,
                        focusNode: _nameFocusNode,
                        maxLength: GameRules.maxPetNameLength,
                        textInputAction: TextInputAction.done,
                        onChanged: vm.onNameChanged,
                        onSubmitted: (_) => _submit(),
                        buildCounter: (
                          context, {
                          required currentLength,
                          required isFocused,
                          required maxLength,
                        }) => null,
                        style: const TextStyle(
                          fontSize: 15,
                          color: AppColors.onSurface,
                        ),
                        decoration: InputDecoration(
                          hintText:
                              'Nama peliharaan (${GameRules.minPetNameLength}-${GameRules.maxPetNameLength} karakter)',
                          hintStyle: const TextStyle(
                            color: Color(0xFF6E7A72),
                            fontSize: 15,
                          ),
                          filled: true,
                          fillColor: AppColors.cardWhite,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: vm.showNameError
                                  ? AppColors.alertCoral
                                  : AppColors.outlineVariant,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: vm.showNameError
                                  ? AppColors.alertCoral
                                  : AppColors.sageGreen,
                              width: 2,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Row(
                          children: [
                            if (vm.showNameError)
                              const Text(
                                'Masukkan nama ${GameRules.minPetNameLength}-${GameRules.maxPetNameLength} karakter',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.error,
                                ),
                              ),
                            const Spacer(),
                            Text(
                              '${vm.nameLength}/${GameRules.maxPetNameLength}',
                              style: AppTheme.monoSmall.copyWith(
                                color: AppColors.onSurfaceVariant,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      PetSpeciesSelector(
                        selectedSpecies: vm.selectedSpecies,
                        onChanged: vm.selectSpecies,
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: AppColors.outlineVariant),
                        ),
                        child: Text(
                          'Lapar ${GameRules.initialHunger} • Bahagia ${GameRules.initialHappiness} • Energi ${GameRules.initialEnergy}',
                          textAlign: TextAlign.center,
                          style: AppTheme.monoSmall.copyWith(
                            color: AppColors.onSurfaceVariant,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: vm.isSubmitting ? null : _submit,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.onPrimary,
                          shape: const StadiumBorder(),
                          elevation: 1,
                        ),
                        child: vm.isSubmitting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.onPrimary,
                                ),
                              )
                            : const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Mulai Merawat',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  Icon(Icons.arrow_forward, size: 18),
                                ],
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}