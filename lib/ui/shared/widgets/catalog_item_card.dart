import 'package:flutter/material.dart';

import '../../../domain/constants/game_rules.dart';
import '../../../domain/models/shop_item.dart';
import '../../shared/theme/app_theme.dart';
import '../../shared/widgets/app_card.dart';

/// Satu item katalog: nama, efek, harga, picker jumlah 1-5, dan tombol Buy.
class CatalogItemCard extends StatelessWidget {
  final ShopItem item;
  final String effectText;
  final int price;
  final bool isDiscounted;
  final int quantity;
  final int totalPrice;
  final bool canBuy;
  final bool isBuyingThis;
  final ValueChanged<int> onQuantityChanged;
  final VoidCallback onBuy;

  const CatalogItemCard({
    super.key,
    required this.item,
    required this.effectText,
    required this.price,
    required this.isDiscounted,
    required this.quantity,
    required this.totalPrice,
    required this.canBuy,
    required this.isBuyingThis,
    required this.onQuantityChanged,
    required this.onBuy,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      effectText,
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.monetization_on_rounded,
                        size: 18,
                        color: AppColors.coinAmber,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '$price',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  if (isDiscounted)
                    Text(
                      '${item.catalogPrice}',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.outline,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              IconButton(
                tooltip: 'Kurangi jumlah',
                onPressed: canBuy && quantity > GameRules.minBuyQuantity
                    ? () => onQuantityChanged(quantity - 1)
                    : null,
                icon: const Icon(Icons.remove_circle_outline),
              ),
              SizedBox(
                width: 28,
                child: Text(
                  '$quantity',
                  textAlign: TextAlign.center,
                  style: textTheme.titleMedium,
                ),
              ),
              IconButton(
                tooltip: 'Tambah jumlah',
                onPressed: canBuy && quantity < GameRules.maxBuyQuantity
                    ? () => onQuantityChanged(quantity + 1)
                    : null,
                icon: const Icon(Icons.add_circle_outline),
              ),
              const Spacer(),
              FilledButton(
                onPressed: canBuy ? onBuy : null,
                child: isBuyingThis
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text('Beli ($totalPrice)'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
