import 'package:flutter/material.dart';

import '../../domain/constants/game_rules.dart';
import '../shared/theme/app_theme.dart';
import '../shared/widgets/app_snackbar.dart';
import '../shared/widgets/empty_state_view.dart';
import '../shared/widgets/section_header.dart';
import 'shop_view_model.dart';
import '../shared/widgets/catalog_item_card.dart';
import '../shared/widgets/inventory_item_tile.dart';

/// UI-03. Hanya mengenal satu ViewModel (NFR-ARS-02).
class ShopScreen extends StatefulWidget {
  final ShopViewModel viewModel;

  const ShopScreen({super.key, required this.viewModel});

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  @override
  void initState() {
    super.initState();
    widget.viewModel.addListener(_handleFeedback);
    // FR-TKO-01: muat katalog saat layar Shop pertama kali dibuat.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.viewModel.loadCatalog();
    });
  }

  @override
  void didUpdateWidget(covariant ShopScreen oldWidget) {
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
    AppSnackbar.show(context, message: message, isError: isError);
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;

    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        if (vm.catalogError != null && vm.catalog.isEmpty) {
          return EmptyStateView(
            icon: Icons.storefront_outlined,
            title: 'Toko Tutup',
            description: vm.catalogError!,
            actionLabel: 'Coba Lagi',
            actionIcon: Icons.refresh,
            onActionTap: vm.isLoadingCatalog ? null : vm.loadCatalog,
          );
        }

        if (vm.catalog.isEmpty) {
          return const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 12),
                Text('Memuat katalog...'),
              ],
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            const SectionHeader(
              title: 'Katalog Toko',
              subtitle: 'Pilih jumlah 1-5 lalu tekan Beli',
            ),
            if (vm.isMarketDay) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.secondaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Market Day! Diskon '
                  '${100 - GameRules.marketDayPriceMultiplierPercent}% '
                  'sampai Hour ${GameRules.marketDayEndHour}.',
                  style: const TextStyle(
                    color: AppColors.onSecondaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            for (final item in vm.catalog) ...[
              CatalogItemCard(
                item: item,
                effectText: vm.effectText(item),
                price: vm.priceOf(item),
                isDiscounted: vm.priceOf(item) < item.catalogPrice,
                quantity: vm.quantityFor(item.id),
                totalPrice: vm.totalPriceFor(item),
                canBuy: vm.canBuy,
                isBuyingThis: vm.buyingItemId == item.id,
                onQuantityChanged: (q) => vm.setQuantity(item.id, q),
                onBuy: () => vm.buy(item.id),
              ),
              const SizedBox(height: 12),
            ],
            const SizedBox(height: 12),
            SectionHeader(
              title: 'Tas Saya',
              subtitle: 'Kapasitas ${vm.capacityLabel}',
            ),
            const SizedBox(height: 12),
            if (vm.inventoryItems.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text('Tas kosong.'),
              )
            else
              for (final item in vm.inventoryItems) ...[
                InventoryItemTile(
                  item: item,
                  canSell: vm.canSell,
                  onSell: () => vm.sell(item.itemId),
                ),
                const SizedBox(height: 8),
              ],
          ],
        );
      },
    );
  }
}

