import 'package:flutter/foundation.dart';

import '../models/shop_item.dart';

abstract class ShopRepository implements Listenable {
  /// Daftar item katalog terakhir yang berhasil dimuat (sudah menghitung TW-08 & TW-11).
  List<ShopItem> get catalog;

  /// Mengambil item dari katalog yang sedang tampil berdasarkan [itemId].
  ShopItem? getCatalogItem(String itemId);

  /// Memuat katalog dari ShopService dan menerapkan aturan harga twist (FR-TKO-01, TW-08, TW-11).
  Future<List<ShopItem>> fetchCatalog({required int currentHour});

  /// Mengirim permintaan pembelian ke ShopService (FR-TKO-03).
  Future<void> purchaseItem({required String itemId, required int quantity});
}
