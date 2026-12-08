import 'package:flutter/material.dart';

import '../../domain/models/pet.dart';
import '../pets/widgets/pet_species_selector.dart';
import '../shared/theme/app_theme.dart';
import '../shared/utils/pet_assets.dart';
import '../shared/widgets/app_card.dart';
import '../shared/widgets/app_snackbar.dart';

class OnboardingScreen extends StatefulWidget {
  final Future<bool> Function(String name, PetSpecies species) onCompleteAdopt;
  final String? Function()? getErrorMessage;

  const OnboardingScreen({
    super.key,
    required this.onCompleteAdopt,
    this.getErrorMessage,
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _nameController = TextEditingController();
  final _nameFocusNode = FocusNode();

  PetSpecies _selectedSpecies = PetSpecies.cat;
  bool _showNameError = false;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    _nameFocusNode.dispose();
    super.dispose();
  }

  void _onNameChanged(String value) {
    setState(() {
      if (value.trim().isNotEmpty && _showNameError) {
        _showNameError = false;
      }
    });
  }

  Future<void> _submit() async {
    final trimmed = _nameController.text.trim();
    if (trimmed.isEmpty) {
      setState(() => _showNameError = true);
      _nameFocusNode.requestFocus();
      return;
    }

    setState(() {
      _showNameError = false;
      _isSubmitting = true;
    });

    final ok = await widget.onCompleteAdopt(trimmed, _selectedSpecies);
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (!ok) {
      final err =
          widget.getErrorMessage?.call() ?? 'Gagal mengadopsi peliharaan.';
      AppSnackbar.show(context, message: err, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final charCount = _nameController.text.length;

    return Scaffold(
      backgroundColor: AppColors.creamBg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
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
                    maxLength: 12,
                    textInputAction: TextInputAction.done,
                    onChanged: _onNameChanged,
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
                      hintText: 'Nama peliharaan (1-12 karakter)',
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
                          color: _showNameError
                              ? AppColors.alertCoral
                              : AppColors.outlineVariant,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: _showNameError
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
                        if (_showNameError)
                          const Text(
                            'Masukkan nama 1-12 karakter',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.error,
                            ),
                          ),
                        const Spacer(),
                        Text(
                          '$charCount/12',
                          style: AppTheme.monoSmall.copyWith(
                            color: AppColors.onSurfaceVariant,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  PetSpeciesSelector(
                    selectedSpecies: _selectedSpecies,
                    onChanged: (species) =>
                        setState(() => _selectedSpecies = species),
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
                      'Hunger 20 • Happiness 80 • Energy 80',
                      textAlign: TextAlign.center,
                      style: AppTheme.monoSmall.copyWith(
                        color: AppColors.onSurfaceVariant,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _isSubmitting ? null : _submit,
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
                    child: _isSubmitting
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
  }
}
