import '../constants/game_rules.dart';
import 'shop_item.dart';

class InventoryItem {
  final String itemId;
  final String name;
  final ItemType type;
  final int quantity;
  final int basePrice;

  const InventoryItem({
    required this.itemId,
    required this.name,
    required this.type,
    required this.quantity,
    required this.basePrice,
  });

  /// Harga jual 1 item: 50% dari harga dasar dibulatkan ke bawah (FR-TKO-04).
  int get sellPrice => basePrice ~/ GameRules.sellPriceDivisor;

  /// Bola bersifat permanen dan tidak pernah habis dipakai (Section 3.4).
  bool get isPermanent => type == ItemType.toy;

  InventoryItem copyWith({
    String? itemId,
    String? name,
    ItemType? type,
    int? quantity,
    int? basePrice,
  }) {
    return InventoryItem(
      itemId: itemId ?? this.itemId,
      name: name ?? this.name,
      type: type ?? this.type,
      quantity: quantity ?? this.quantity,
      basePrice: basePrice ?? this.basePrice,
    );
  }

  Map<String, dynamic> toJson() => {
    'itemId': itemId,
    'name': name,
    'type': type.name,
    'quantity': quantity,
    'basePrice': basePrice,
  };

  factory InventoryItem.fromJson(Map<String, dynamic> json) => InventoryItem(
    itemId: json['itemId'] as String,
    name: json['name'] as String,
    type: ItemType.values.firstWhere(
      (e) => e.name == json['type'],
      orElse: () => ItemType.food,
    ),
    quantity: json['quantity'] as int,
    basePrice: json['basePrice'] as int,
  );
}
