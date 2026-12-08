import 'package:flutter/material.dart';

import '../../../domain/models/inventory_item.dart';
import '../../shared/theme/app_theme.dart';
import '../../shared/widgets/app_card.dart';

/// Satu baris isi tas dengan tombol Sell (FR-TKO-04).
class InventoryItemTile extends StatelessWidget {
  final InventoryItem item;
  final bool canSell;
  final VoidCallback onSell;

  const InventoryItemTile({
    super.key,
    required this.item,
    required this.canSell,
    required this.onSell,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${item.name} ×${item.quantity}',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Harga jual ${item.sellPrice} Koin',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          OutlinedButton(
            onPressed: canSell ? onSell : null,
            child: const Text('Jual'),
          ),
        ],
      ),
    );
  }
}
