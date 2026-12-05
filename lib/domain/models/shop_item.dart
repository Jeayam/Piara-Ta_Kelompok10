import '../constants/game_rules.dart';

enum ItemType { food, medicine, supplement, toy }

class ShopItem {
  final String id;
  final String name;
  final int basePrice; // Harga bawaan (acuan jual 50% & kompensasi tas penuh)
  final int
  catalogPrice; // Harga katalog setelah TW-11 (dikunci saat fetchCatalog)
  final ItemType type;
  final int hungerDelta;

  const ShopItem({
    required this.id,
    required this.name,
    required this.basePrice,
    int? catalogPrice,
    required this.type,
    this.hungerDelta = 0,
  }) : catalogPrice = catalogPrice ?? basePrice;

  bool get isPermanent => type == ItemType.toy;

  /// Harga efektif saat ditampilkan & dibeli (menerapkan diskon TW-08 dinamis).
  int effectivePrice(int currentHour) {
    if (!GameRules.isMarketDay(currentHour)) return catalogPrice;
    return (catalogPrice * GameRules.marketDayPriceMultiplierPercent) ~/ 100;
  }

  ShopItem copyWith({
    String? id,
    String? name,
    int? basePrice,
    int? catalogPrice,
    ItemType? type,
    int? hungerDelta,
  }) {
    return ShopItem(
      id: id ?? this.id,
      name: name ?? this.name,
      basePrice: basePrice ?? this.basePrice,
      catalogPrice: catalogPrice ?? this.catalogPrice,
      type: type ?? this.type,
      hungerDelta: hungerDelta ?? this.hungerDelta,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'basePrice': basePrice,
    'catalogPrice': catalogPrice,
    'type': type.name,
    'hungerDelta': hungerDelta,
  };

  factory ShopItem.fromJson(Map<String, dynamic> json) => ShopItem(
    id: json['id'] as String,
    name: json['name'] as String,
    basePrice: json['basePrice'] as int,
    catalogPrice: json['catalogPrice'] as int?,
    type: ItemType.values.firstWhere(
      (e) => e.name == json['type'],
      orElse: () => ItemType.food,
    ),
    hungerDelta: json['hungerDelta'] as int? ?? 0,
  );
}
