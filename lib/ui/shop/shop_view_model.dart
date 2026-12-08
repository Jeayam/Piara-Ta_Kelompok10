import 'package:flutter/foundation.dart';

import '../../domain/constants/game_rules.dart';
import '../../domain/models/inventory_item.dart';
import '../../domain/models/shop_item.dart';
import '../../domain/repositories/game_clock_repository.dart';
import '../../domain/repositories/inventory_repository.dart';
import '../../domain/repositories/shop_repository.dart';
import '../../domain/use_cases/buy_item_use_case.dart';
import '../../domain/use_cases/sell_item_use_case.dart';

/// State layar Shop (UI-03): katalog, picker jumlah, beli, tas, dan jual.
/// Error dari service tidak pernah sampai ke View sebagai exception
/// (NFR-ARS-09); semuanya menjadi pesan di [catalogError] / [feedbackMessage].
class ShopViewModel extends ChangeNotifier {
  ShopViewModel({
    required this._shopRepo,
    required this._inventoryRepo,
    required this._clockRepo,
    required this._buyItemUseCase,
    required this._sellItemUseCase,
  }) {
    _shopRepo.addListener(_onDependencyChanged);
    _inventoryRepo.addListener(_onDependencyChanged);
    _clockRepo.addListener(_onDependencyChanged);
  }

  final ShopRepository _shopRepo;
  final InventoryRepository _inventoryRepo;
  final GameClockRepository _clockRepo;
  final BuyItemUseCase _buyItemUseCase;
  final SellItemUseCase _sellItemUseCase;

  bool _isLoadingCatalog = false;
  String? _catalogError;
  bool _isBuying = false;
  String? _buyingItemId;
  bool _isSelling = false;
  final Map<String, int> _quantities = {};

  String? _feedbackMessage;
  bool _isFeedbackError = false;

  // ---- Katalog ----------------------------------------------------------

  List<ShopItem> get catalog => _shopRepo.catalog;
  bool get isLoadingCatalog => _isLoadingCatalog;
  String? get catalogError => _catalogError;

  /// FR-TKO-01: dipanggil saat layar Shop dibuka dan saat tombol Retry.
  Future<void> loadCatalog() async {
    if (_isLoadingCatalog) return;
    _isLoadingCatalog = true;
    _catalogError = null;
    notifyListeners();
    try {
      await _shopRepo.fetchCatalog(currentHour: _clockRepo.currentHour);
    } catch (_) {
      _catalogError = 'Toko tidak bisa dibuka, coba lagi';
    } finally {
      _isLoadingCatalog = false;
      notifyListeners();
    }
  }

  // ---- Harga (TW-08 dan TW-11) -------------------------------------------

  int get currentHour => _clockRepo.currentHour;
  bool get isMarketDay => GameRules.isMarketDay(_clockRepo.currentHour);

  /// Harga yang ditampilkan SAMA dengan harga yang dibayar (TW-08, TW-11).
  int priceOf(ShopItem item) => item.effectivePrice(_clockRepo.currentHour);

  int totalPriceFor(ShopItem item) => priceOf(item) * quantityFor(item.id);

  /// Teks efek item untuk kartu katalog, angka diambil dari [GameRules].
  String effectText(ShopItem item) {
    switch (item.type) {
      case ItemType.food:
        return 'Lapar ${item.hungerDelta}';
      case ItemType.medicine:
        return 'Lapar ${GameRules.obatHungerDelta}, '
            'Senang +${GameRules.obatHappinessDelta}';
      case ItemType.supplement:
        return 'Energi +${GameRules.vitaminEnergyDelta}';
      case ItemType.toy:
        return 'Senang +${GameRules.playHappinessWithBall} saat bermain';
    }
  }

  // ---- Picker jumlah 1-5 ---------------------------------------------------

  int quantityFor(String itemId) =>
      _quantities[itemId] ?? GameRules.minBuyQuantity;

  void setQuantity(String itemId, int quantity) {
    _quantities[itemId] = quantity.clamp(
      GameRules.minBuyQuantity,
      GameRules.maxBuyQuantity,
    );
    notifyListeners();
  }

  // ---- Beli ---------------------------------------------------------------

  bool get isBuying => _isBuying;
  String? get buyingItemId => _buyingItemId;

  /// Tombol Buy nonaktif selama katalog dimuat atau ada transaksi berjalan
  /// (NFR-UX-01, FR-TKO-08). Semua tombol Buy ikut nonaktif karena
  /// BuyItemUseCase memproses satu pembelian pada satu waktu.
  bool get canBuy => !_isLoadingCatalog && !_isBuying && !_isSelling;

  Future<void> buy(String itemId) async {
    if (!canBuy) return;
    final item = _shopRepo.getCatalogItem(itemId);
    if (item == null) return;
    final quantity = quantityFor(itemId);

    _isBuying = true;
    _buyingItemId = itemId;
    notifyListeners();
    try {
      final result = await _buyItemUseCase.execute(
        itemId: itemId,
        quantity: quantity,
      );
      if (result.isSuccess) {
        _quantities[itemId] = GameRules.minBuyQuantity;
        _setFeedback('Berhasil membeli ${item.name} ×$quantity');
      } else if (result.errorMessage != null) {
        _setFeedback(result.errorMessage!, isError: true);
      }
      // errorMessage == null berarti diabaikan (tap ganda): tanpa pesan.
    } finally {
      _isBuying = false;
      _buyingItemId = null;
      notifyListeners();
    }
  }

  // ---- Tas dan jual -------------------------------------------------------

  List<InventoryItem> get inventoryItems => _inventoryRepo.items;
  int get inventoryCount => _inventoryRepo.totalItemCount;

  /// Label kapasitas "x/10" (UI-03).
  String get capacityLabel =>
      '${_inventoryRepo.totalItemCount}/${GameRules.maxInventoryCapacity}';

  bool get isSelling => _isSelling;
  bool get canSell => !_isBuying && !_isSelling;

  Future<void> sell(String itemId) async {
    if (!canSell) return;
    final item = _inventoryRepo.getItem(itemId);
    if (item == null) return;

    _isSelling = true;
    notifyListeners();
    try {
      final result = await _sellItemUseCase.execute(itemId: itemId);
      if (result.isSuccess) {
        _setFeedback('${item.name} terjual, +${result.earnedCoins} Koin');
      } else if (result.errorMessage != null) {
        _setFeedback(result.errorMessage!, isError: true);
      }
    } finally {
      _isSelling = false;
      notifyListeners();
    }
  }

  // ---- Umpan balik (pola yang sama dengan PetsViewModel) -------------------

  String? get feedbackMessage => _feedbackMessage;
  bool get isFeedbackError => _isFeedbackError;

  void clearFeedback() {
    _feedbackMessage = null;
  }

  void _setFeedback(String message, {bool isError = false}) {
    _feedbackMessage = message;
    _isFeedbackError = isError;
    notifyListeners();
  }

  void _onDependencyChanged() => notifyListeners();

  @override
  void dispose() {
    _shopRepo.removeListener(_onDependencyChanged);
    _inventoryRepo.removeListener(_onDependencyChanged);
    _clockRepo.removeListener(_onDependencyChanged);
    super.dispose();
  }
}

