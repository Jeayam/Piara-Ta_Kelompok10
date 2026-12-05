import 'package:flutter/foundation.dart';

import '../models/inventory_item.dart';

abstract class InventoryRepository implements Listenable {
  /// Daftar item yang tersimpan di dalam tas pemain.
  List<InventoryItem> get items;

  /// Total jumlah seluruh item di tas, termasuk Bola (maksimal 10, FR-TKO-02).
  int get totalItemCount;

  /// Bernilai true jika total item mencapai batas kapasitas tas (10).
  bool get isFull;

  /// Bernilai true jika pemain sudah memiliki Bola (FR-PET-03, FR-TKO-03).
  bool get hasBall;

  /// Mengambil jumlah item tertentu di tas (0 jika tidak ada).
  int getQuantity(String itemId);

  /// Mengecek apakah tas memiliki minimal [quantity] untuk [itemId].
  bool hasItem(String itemId, {int quantity = 1});

  /// Mengambil detail [InventoryItem] berdasarkan [itemId], atau null jika tidak ada.
  InventoryItem? getItem(String itemId);

  /// Menambahkan item ke tas (beli toko / hadiah ekspedisi) dan menyimpan ke storage.
  Future<void> addItem(InventoryItem item);

  /// Mengurangi jumlah item di tas (Feed / Jual) dan menghapus entry jika sisa 0.
  Future<void> removeItem(String itemId, {int quantity = 1});

  /// Memuat state inventori dari StorageService atau mengisi 2 Biskuit awal S0 (NFR-DAT-01).
  Future<void> load();
}
