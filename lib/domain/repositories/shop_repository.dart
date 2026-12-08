import 'package:flutter/foundation.dart';

import '../models/shop_item.dart';

abstract class ShopRepository implements Listenable {
  /// Daftar item katalog terakhir yang berhasil dimuat. Harga `catalogPrice`
  /// sudah memuat fluktuasi TW-11; diskon TW-08 TIDAK dihitung di sini,
  /// gunakan `ShopItem.effectivePrice(currentHour)` (ADR-7).
  List<ShopItem> get catalog;

  /// Mengambil item dari katalog yang sedang tampil berdasarkan [itemId].
  ShopItem? getCatalogItem(String itemId);

  /// Memuat katalog dari ShopService dan menerapkan fluktuasi harga TW-11
  /// (FR-TKO-01). Melempar exception jika service gagal.
  Future<List<ShopItem>> fetchCatalog({required int currentHour});

  /// Mengirim permintaan pembelian ke ShopService (FR-TKO-03).
  /// Melempar exception jika service gagal.
  Future<void> purchaseItem({required String itemId, required int quantity});
}
