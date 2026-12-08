import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../domain/constants/game_rules.dart';
import '../../domain/models/shop_item.dart';
import '../../domain/repositories/shop_repository.dart';
import '../services/shop_service.dart';

/// Membungkus [ShopService] (tidak dimodifikasi) dan memetakan data mentah
/// menjadi [ShopItem]. Repository ini menerapkan TW-11 (harga mengambang)
/// saja; diskon TW-08 dihitung dinamis oleh `ShopItem.effectivePrice` (ADR-7).
class ShopRepositoryImpl extends ChangeNotifier implements ShopRepository {
  ShopRepositoryImpl(this._service, {Random? random})
    : _random = random ?? Random();

  final ShopService _service;

  // Random milik repository, terpisah dari Random di dalam ShopService,
  // agar fluktuasi TW-11 bisa diuji dengan seed (NFR-TST-02, ADR-10).
  final Random _random;

  List<ShopItem> _catalog = [];

  @override
  List<ShopItem> get catalog => List.unmodifiable(_catalog);

  @override
  ShopItem? getCatalogItem(String itemId) {
    for (final item in _catalog) {
      if (item.id == itemId) return item;
    }
    return null;
  }

  @override
  Future<List<ShopItem>> fetchCatalog({required int currentHour}) async {
    final raw = await _service.fetchCatalog(); // boleh melempar exception
    final items = raw.map(_toShopItem).toList();
    _catalog = items;
    notifyListeners();
    return catalog;
  }

  @override
  Future<void> purchaseItem({required String itemId, required int quantity}) {
    return _service.purchase(itemId, quantity); // boleh melempar exception
  }

  ShopItem _toShopItem(Map<String, dynamic> json) {
    final basePrice = json['price'] as int;
    final typeName = json['type'] as String;
    // Service memakai angka positif ('hunger': 15), sedangkan domain memakai
    // tanda eksplisit (hungerDelta = -15, lihat GameRules).
    final hunger = json['hunger'] as int? ?? 0;

    return ShopItem(
      id: json['id'] as String,
      name: json['name'] as String,
      basePrice: basePrice,
      catalogPrice: _floatPrice(basePrice),
      type: ItemType.values.firstWhere(
        (e) => e.name == typeName,
        orElse: () => throw FormatException('Tipe item tidak dikenal: $typeName'),
      ),
      hungerDelta: -hunger,
    );
  }

  /// TW-11: harga berubah acak antara -10% dan +10%, dibulatkan.
  int _floatPrice(int basePrice) {
    const min = GameRules.floatingPriceMinFactor;
    const max = GameRules.floatingPriceMaxFactor;
    final factor = min + _random.nextDouble() * (max - min);
    return (basePrice * factor).round();
  }
}

