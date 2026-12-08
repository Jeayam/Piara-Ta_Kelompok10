import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../domain/constants/game_rules.dart';
import '../../domain/models/inventory_item.dart';
import '../../domain/models/shop_item.dart';
import '../../domain/repositories/inventory_repository.dart';
import '../services/storage_service.dart';

/// Pemilik tunggal isi tas pemain (NFR-ARS-07). Maksimal 10 item (FR-TKO-02).
class InventoryRepositoryImpl extends ChangeNotifier
    implements InventoryRepository {
  InventoryRepositoryImpl(this._storage);

  final StorageService _storage;

  List<InventoryItem> _items = [];

  // Antrean sederhana agar addItem/removeItem tidak saling menimpa.
  Future<void> _queue = Future.value();

  @override
  List<InventoryItem> get items => List.unmodifiable(_items);

  @override
  int get totalItemCount => _items.fold<int>(0, (sum, i) => sum + i.quantity);

  @override
  bool get isFull => totalItemCount >= GameRules.maxInventoryCapacity;

  @override
  bool get hasBall => getQuantity(GameRules.ballItemId) > 0;

  @override
  int getQuantity(String itemId) => getItem(itemId)?.quantity ?? 0;

  @override
  bool hasItem(String itemId, {int quantity = 1}) =>
      getQuantity(itemId) >= quantity;

  @override
  InventoryItem? getItem(String itemId) {
    for (final item in _items) {
      if (item.itemId == itemId) return item;
    }
    return null;
  }

  @override
  Future<void> addItem(InventoryItem item) {
    final run = _queue.then((_) => _add(item));
    _queue = run.then((_) {}, onError: (_) {});
    return run;
  }

  @override
  Future<void> removeItem(String itemId, {int quantity = 1}) {
    final run = _queue.then((_) => _remove(itemId, quantity));
    _queue = run.then((_) {}, onError: (_) {});
    return run;
  }

  Future<void> _add(InventoryItem item) async {
    if (item.quantity <= 0) {
      throw ArgumentError('Jumlah item harus lebih dari 0');
    }
    // Pengaman terakhir; use case sudah mengecek aturan ini lebih dulu.
    if (totalItemCount + item.quantity > GameRules.maxInventoryCapacity) {
      throw StateError('Tas penuh');
    }
    if (item.itemId == GameRules.ballItemId &&
        getQuantity(item.itemId) + item.quantity > GameRules.maxBallOwned) {
      throw StateError('Bola maksimal 1');
    }

    final existing = getItem(item.itemId);
    final List<InventoryItem> updated;
    if (existing == null) {
      updated = [..._items, item];
    } else {
      updated = [
        for (final i in _items)
          if (i.itemId == item.itemId)
            i.copyWith(quantity: i.quantity + item.quantity)
          else
            i,
      ];
    }
    await _commit(updated);
  }

  Future<void> _remove(String itemId, int quantity) async {
    final existing = getItem(itemId);
    if (existing == null || existing.quantity < quantity || quantity <= 0) {
      throw StateError('Barang habis');
    }
    final updated = <InventoryItem>[];
    for (final i in _items) {
      if (i.itemId != itemId) {
        updated.add(i);
      } else if (i.quantity > quantity) {
        updated.add(i.copyWith(quantity: i.quantity - quantity));
      }
      // quantity habis: entry dihapus (tidak ditambahkan).
    }
    await _commit(updated);
  }

  /// ADR-5: tulis ke disk dulu, baru ubah memori dan beri tahu UI.
  Future<void> _commit(List<InventoryItem> updated) async {
    final saved = await _storage.setString(
      StorageService.keyInventory,
      jsonEncode(updated.map((i) => i.toJson()).toList()),
    );
    if (!saved) throw StateError('Gagal menyimpan inventori');
    _items = updated;
    notifyListeners();
  }

  @override
  Future<void> load() async {
    final raw = _storage.getString(StorageService.keyInventory);
    if (raw == null) {
      // S0: 2 Biskuit. Key yang belum ada berbeda dari "[]" (tas kosong).
      _items = [_initialBiskuit()];
      notifyListeners();
      return;
    }
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      _items = list
          .map((e) => InventoryItem.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      // Data rusak: kembali ke S0 agar aplikasi tetap bisa dibuka.
      _items = [_initialBiskuit()];
    }
    notifyListeners();
  }

  InventoryItem _initialBiskuit() => const InventoryItem(
    itemId: GameRules.biskuitItemId,
    name: 'Biskuit',
    type: ItemType.food,
    quantity: GameRules.initialBiskuitCount,
    basePrice: GameRules.biskuitBasePrice,
  );
}

