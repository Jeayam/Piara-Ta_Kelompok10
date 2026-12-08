import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vp_piaraku_kelompok_10/data/services/storage_service.dart';
import 'package:vp_piaraku_kelompok_10/domain/constants/game_rules.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/achievement.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/shop_item.dart';
import 'package:vp_piaraku_kelompok_10/domain/repositories/achievement_repository.dart';
import 'package:vp_piaraku_kelompok_10/domain/repositories/game_clock_repository.dart';
import 'package:vp_piaraku_kelompok_10/domain/repositories/shop_repository.dart';

/// StorageService di atas SharedPreferences palsu (in-memory).
Future<StorageService> createTestStorage([
  Map<String, Object> initial = const {},
]) async {
  SharedPreferences.setMockInitialValues(initial);
  return StorageService(await SharedPreferences.getInstance());
}

List<ShopItem> defaultTestCatalog() => const [
  ShopItem(
    id: GameRules.biskuitItemId,
    name: 'Biskuit',
    basePrice: GameRules.biskuitBasePrice,
    type: ItemType.food,
    hungerDelta: GameRules.biskuitHungerDelta,
  ),
  ShopItem(
    id: GameRules.ikanItemId,
    name: 'Ikan Bakar',
    basePrice: GameRules.ikanBasePrice,
    type: ItemType.food,
    hungerDelta: GameRules.ikanBakarHungerDelta,
  ),
  ShopItem(
    id: GameRules.ballItemId,
    name: 'Bola',
    basePrice: GameRules.ballBasePrice,
    type: ItemType.toy,
  ),
];

/// ShopRepository palsu: katalog tetap, kegagalan bisa diatur, dan
/// pembelian bisa ditahan memakai [gate] untuk menguji tap ganda (TC-26).
class TestShopRepository extends ChangeNotifier implements ShopRepository {
  TestShopRepository({List<ShopItem>? catalog})
    : _catalog = catalog ?? defaultTestCatalog();

  final List<ShopItem> _catalog;
  bool failPurchase = false;
  bool failFetch = false;
  int purchaseCalls = 0;
  int fetchCalls = 0;

  /// Jika diisi, fetchCatalog menunggu sampai completer ini selesai.
  Completer<void>? fetchGate;

  /// Jika diisi, purchaseItem menunggu sampai completer ini selesai.
  Completer<void>? gate;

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
    fetchCalls++;
    if (fetchGate != null) await fetchGate!.future;
    if (failFetch) throw Exception('shop_unavailable');
    return catalog;
  }

  @override
  Future<void> purchaseItem({
    required String itemId,
    required int quantity,
  }) async {
    purchaseCalls++;
    if (gate != null) await gate!.future;
    if (failPurchase) throw Exception('shop_busy');
  }
}

class TestClock extends ChangeNotifier implements GameClockRepository {
  TestClock([this.hour = 0]);

  int hour;

  @override
  int get currentHour => hour;

  @override
  int get currentDay => (hour ~/ GameRules.hoursPerDay) + 1;

  @override
  bool get isGameStarted => true;

  @override
  Future<void> startGame() async {}

  @override
  Future<void> advanceHourByOne() async {
    hour++;
    notifyListeners();
  }

  @override
  Future<void> load() async {}
}

class TestAchievementRepository extends ChangeNotifier
    implements AchievementRepository {
  final List<Achievement> _achievements = List.of(Achievement.defaultList());
  Achievement? _banner;

  @override
  List<Achievement> get achievements => List.unmodifiable(_achievements);

  @override
  Achievement? get activeBannerAchievement => _banner;

  @override
  bool isUnlocked(AchievementId id) =>
      _achievements.firstWhere((a) => a.id == id).isUnlocked;

  @override
  Future<Achievement?> unlock({
    required AchievementId id,
    required int currentHour,
  }) async {
    final index = _achievements.indexWhere((a) => a.id == id);
    if (_achievements[index].isUnlocked) return null;
    final unlocked = _achievements[index].copyWith(
      isUnlocked: true,
      unlockedHour: currentHour,
    );
    _achievements[index] = unlocked;
    _banner = unlocked;
    notifyListeners();
    return unlocked;
  }

  @override
  void dismissBanner() {
    _banner = null;
    notifyListeners();
  }

  @override
  Future<void> load() async {}
}
