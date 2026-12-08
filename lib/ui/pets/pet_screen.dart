import 'package:flutter/material.dart';

import '../shared/theme/app_theme.dart';
import '../shared/utils/pet_assets.dart';
import '../shared/widgets/empty_state_view.dart';
import 'pet_view_model.dart';
import 'widgets/active_pet_hero_card.dart';
import 'widgets/adopt_pet_dialog.dart';
import 'widgets/care_actions_grid.dart';
import 'widgets/feed_item_sheet.dart';
import 'widgets/pet_switcher_row.dart';

class PetsScreen extends StatefulWidget {
  final PetsViewModel viewModel;

  const PetsScreen({super.key, required this.viewModel});

  @override
  State<PetsScreen> createState() => _PetsScreenState();
}

class _PetsScreenState extends State<PetsScreen> {
  @override
  void initState() {
    super.initState();
    widget.viewModel.addListener(_handleFeedback);
  }

  @override
  void didUpdateWidget(covariant PetsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.viewModel != widget.viewModel) {
      oldWidget.viewModel.removeListener(_handleFeedback);
      widget.viewModel.addListener(_handleFeedback);
    }
  }

  @override
  void dispose() {
    widget.viewModel.removeListener(_handleFeedback);
    super.dispose();
  }

  void _handleFeedback() {
    final message = widget.viewModel.feedbackMessage;
    if (message == null || !mounted) return;
    final isError = widget.viewModel.isFeedbackError;
    widget.viewModel.clearFeedback();

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? AppColors.error : AppColors.primary,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final pets = widget.viewModel.pets;
        final activePet = widget.viewModel.selectedPet;

        if (pets.isEmpty || activePet == null) {
          return EmptyStateView(
            imageAsset: PetAssets.dashboardHero,
            title: 'Belum Ada Peliharaan',
            description:
                'Adopsi peliharaan pertamamu secara gratis dan mulai petualangan di PiaraKu.',
            actionLabel: 'Adopsi Gratis',
            onActionTap: () => _openAdoptDialog(context),
          );
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            PetSwitcherRow(
              pets: pets,
              selectedPetId: activePet.id,
              onSelectPet: widget.viewModel.selectPet,
              onAddPetTap: () => _openAdoptDialog(context),
            ),
            const SizedBox(height: 16),
            ActivePetHeroCard(
              pet: activePet,
              isOnExpedition: widget.viewModel.isPetOnExpedition(activePet.id),
            ),
            const SizedBox(height: 16),
            CareActionsGrid(
              isBusy: widget.viewModel.isBusy,
              onFeedTap: () => FeedItemSheet.show(
                context,
                petName: activePet.name,
                items: widget.viewModel.feedableItems,
                onSelectItem: widget.viewModel.feedSelectedPet,
              ),
              onPlayTap: widget.viewModel.playWithSelectedPet,
              onRestTap: widget.viewModel.sleepSelectedPet,
              onSkipHourTap: widget.viewModel.skipOneHour,
            ),
          ],
        );
      },
    );
  }

  void _openAdoptDialog(BuildContext context) {
    AdoptPetDialog.show(
      context,
      cost: widget.viewModel.adoptCost,
      onAdopt: (name, species) =>
          widget.viewModel.adoptPet(name: name, species: species),
    );
  }
}