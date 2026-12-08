import 'package:flutter/material.dart';

import '../../../domain/models/inventory_item.dart';
import '../../shared/theme/app_theme.dart';
import '../../shared/widgets/empty_state_view.dart';
import '../../shared/widgets/status_badge.dart';

class FeedItemSheet extends StatelessWidget {
  final String petName;
  final List<InventoryItem> items;
  final ValueChanged<String> onSelectItem;

  const FeedItemSheet({
    super.key,
    required this.petName,
    required this.items,
    required this.onSelectItem,
  });

  static Future<void> show(
    BuildContext context, {
    required String petName,
    required List<InventoryItem> items,
    required ValueChanged<String> onSelectItem,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.cardWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => FeedItemSheet(
        petName: petName,
        items: items,
        onSelectItem: onSelectItem,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Beri Item untuk $petName',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
            ),
            const SizedBox(height: 12),
            if (items.isEmpty)
              const EmptyStateView(
                icon: Icons.inventory_2_outlined,
                title: 'Tas Masih Kosong',
                description:
                    'Beli makanan, obat, atau vitamin terlebih dahulu di tab Toko.',
              )
            else
              ...items.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    onTap: () {
                      Navigator.of(context).pop();
                      onSelectItem(item.itemId);
                    },
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: const BorderSide(color: AppColors.outlineVariant),
                    ),
                    tileColor: AppColors.surfaceContainerLow,
                    title: Text(
                      item.name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    trailing: StatusBadge(
                      label: 'x${item.quantity}',
                      backgroundColor: AppColors.surfaceVariant,
                      foregroundColor: AppColors.primary,
                      isMonospace: true,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}