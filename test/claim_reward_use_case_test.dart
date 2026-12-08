
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:vp_piaraku_kelompok_10/domain/models/achievement.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/coin_transaction.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/expedition_destination.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/expedition_reward_result.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/inventory_item.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/pending_reward.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/running_expedition.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/shop_item.dart';
import 'package:vp_piaraku_kelompok_10/domain/repositories/achievement_repository.dart';
import 'package:vp_piaraku_kelompok_10/domain/repositories/expedition_repository.dart';
import 'package:vp_piaraku_kelompok_10/domain/repositories/inventory_repository.dart';
import 'package:vp_piaraku_kelompok_10/domain/repositories/shop_repository.dart';
import 'package:vp_piaraku_kelompok_10/domain/repositories/wallet_repository.dart';
import 'package:vp_piaraku_kelompok_10/domain/use_cases/achievement_tracker.dart';
import 'package:vp_piaraku_kelompok_10/domain/use_cases/claim_reward_use_case.dart';

class FakeExpeditionRepository extends ChangeNotifier
    implements ExpeditionRepository {
  FakeExpeditionRepository({int initialClaimCount = 0})
    : claimedRewardsCount = initialClaimCount;

  @override
  int claimedRewardsCount;

  @override
  List<ExpeditionDestination> destinations = [];

  @override
  List<RunningExpedition> runningExpeditions = [];

  final List<PendingReward> _pendingRewards = [
    PendingReward(
      id: 'reward-1',
      petId: 'pet-1',
      petName: 'Milo',
      destinationId: 'taman',
      destinationName: 'Taman Kota',
      completedHour: 4,
    ),
  ];

  @override
  List<PendingReward> get pendingRewards => List.unmodifiable(_pendingRewards);

  ExpeditionRewardResult rewardResult = ExpeditionRewardResult(
    coins: 15,
    bonusItemId: null,
  );

  int requestCount = 0;

  // Simulasi kegagalan ketika meminta hadiah ekspedisi.
  Object? requestError;

  @override
  bool isPetOnExpedition(String petId) => false;

  @override
  RunningExpedition? getActiveExpeditionForPet(String petId) => null;

  @override
  Future<List<ExpeditionDestination>> fetchDestinations() async => destinations;

  @override
  Future<void> startExpedition(RunningExpedition expedition) async {}

  @override
  Future<int> completeFinishedExpeditions(int currentHour) async => 0;

  @override
  Future<ExpeditionRewardResult> requestServerReward(
    String destinationId,
  ) async {
    requestCount++;

    if (requestError != null) {
      throw requestError!;
    }

    return rewardResult;
  }

  @override
  Future<void> removePendingReward(String rewardId) async {
    _pendingRewards.removeWhere((reward) => reward.id == rewardId);
    claimedRewardsCount++;
    notifyListeners();
  }

  @override
  Future<void> load() async {}
}

class FakeWalletRepository extends ChangeNotifier implements WalletRepository {
  int _balance = 100;

  final List<CoinTransaction> _transactions = [];

  @override
  int get balance => _balance;

  @override
  List<CoinTransaction> get transactions => List.unmodifiable(_transactions);

  @override
  List<CoinTransaction> get recentTransactions =>
      _transactions.reversed.take(20).toList();

  @override
  bool canAfford(int cost) => _balance >= cost;

  @override
  Future<void> addTransaction({
    required int hour,
    required int amount,
    required String description,
  }) async {
    _balance += amount;

    _transactions.add(
      CoinTransaction(
        id: 'transaction-${_transactions.length + 1}',
        hour: hour,
        amount: amount,
        description: description,
      ),
    );

    notifyListeners();
  }

  @override
  Future<void> load() async {}
}

class FakeInventoryRepository extends ChangeNotifier
    implements InventoryRepository {
  final List<InventoryItem> _items = [];

  @override
  List<InventoryItem> get items => List.unmodifiable(_items);

  @override
  int get totalItemCount =>
      _items.fold(0, (total, item) => total + item.quantity);

  @override
  bool get isFull => totalItemCount >= 10;

  @override
  bool get hasBall => _items.any((item) => item.itemId == 'bola');

  @override
  int getQuantity(String itemId) {
    for (final item in _items) {
      if (item.itemId == itemId) return item.quantity;
    }
    return 0;
  }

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
  Future<void> addItem(InventoryItem item) async {
    final index = _items.indexWhere(
      (existing) => existing.itemId == item.itemId,
    );

    if (index == -1) {
      _items.add(item);
    } else {
      _items[index] = _items[index].copyWith(
        quantity: _items[index].quantity + item.quantity,
      );
    }

    notifyListeners();
  }

  @override
  Future<void> removeItem(String itemId, {int quantity = 1}) async {
    final index = _items.indexWhere((item) => item.itemId == itemId);

    if (index == -1) return;

    final remaining = _items[index].quantity - quantity;

    if (remaining <= 0) {
      _items.removeAt(index);
    } else {
      _items[index] = _items[index].copyWith(quantity: remaining);
    }

    notifyListeners();
  }

  @override
  Future<void> load() async {}
}

class FakeShopRepository extends ChangeNotifier implements ShopRepository {
  @override
  List<ShopItem> catalog = [
    const ShopItem(
      id: 'biskuit',
      name: 'Biskuit',
      basePrice: 10,
      type: ItemType.food,
    ),
  ];

  @override
  ShopItem? getCatalogItem(String itemId) {
    for (final item in catalog) {
      if (item.id == itemId) return item;
    }
    return null;
  }

  @override
  Future<List<ShopItem>> fetchCatalog({required int currentHour}) async =>
      catalog;

  @override
  Future<void> purchaseItem({
    required String itemId,
    required int quantity,
  }) async {}
}

class FakeAchievementRepository extends ChangeNotifier
    implements AchievementRepository {
  final List<Achievement> _achievements = [...Achievement.defaultList()];

  Achievement? _activeBannerAchievement;

  @override
  List<Achievement> get achievements => List.unmodifiable(_achievements);

  @override
  Achievement? get activeBannerAchievement => _activeBannerAchievement;

  @override
  bool isUnlocked(AchievementId id) =>
      _achievements.any((item) => item.id == id && item.isUnlocked);

  @override
  Future<Achievement?> unlock({
    required AchievementId id,
    required int currentHour,
  }) async {
    final index = _achievements.indexWhere((item) => item.id == id);

    if (index == -1 || _achievements[index].isUnlocked) {
      return null;
    }

    final achievement = _achievements[index].copyWith(
      isUnlocked: true,
      unlockedHour: currentHour,
    );

    _achievements[index] = achievement;
    _activeBannerAchievement = achievement;
    notifyListeners();

    return achievement;
  }

  @override
  void dismissBanner() {
    _activeBannerAchievement = null;
    notifyListeners();
  }

  @override
  Future<void> load() async {}
}

void main() {
  late FakeExpeditionRepository expeditionRepository;
  late FakeWalletRepository walletRepository;
  late FakeInventoryRepository inventoryRepository;
  late FakeShopRepository shopRepository;
  late FakeAchievementRepository achievementRepository;
  late AchievementTracker achievementTracker;
  late ClaimRewardUseCase claimRewardUseCase;

  setUp(() {
    expeditionRepository = FakeExpeditionRepository();
    walletRepository = FakeWalletRepository();
    inventoryRepository = FakeInventoryRepository();
    shopRepository = FakeShopRepository();
    achievementRepository = FakeAchievementRepository();

    achievementTracker = AchievementTracker(
      achievementRepository: achievementRepository,
      walletRepository: walletRepository,
    );

    claimRewardUseCase = ClaimRewardUseCase(
      expeditionRepository: expeditionRepository,
      walletRepository: walletRepository,
      inventoryRepository: inventoryRepository,
      shopRepository: shopRepository,
      achievementTracker: achievementTracker,
    );
  });

  test('Klaim hadiah menambahkan koin dan menaikkan counter', () async {
    final result = await claimRewardUseCase(
      rewardId: 'reward-1',
      currentHour: 5,
    );

    expect(result.coins, 15);
    expect(walletRepository.balance, 115);
    expect(expeditionRepository.claimedRewardsCount, 1);
    expect(expeditionRepository.pendingRewards, isEmpty);
  });

  test('Bonus item ekspedisi masuk ke inventori', () async {
    expeditionRepository.rewardResult = ExpeditionRewardResult(
      coins: 15,
      bonusItemId: 'biskuit',
    );

    await claimRewardUseCase(rewardId: 'reward-1', currentHour: 5);

    expect(inventoryRepository.getQuantity('biskuit'), 1);
    expect(inventoryRepository.getItem('biskuit')?.name, 'Biskuit');
  });

  test('Klaim ketiga membuka Achievement Penjelajah', () async {
    expeditionRepository = FakeExpeditionRepository(initialClaimCount: 2);

    claimRewardUseCase = ClaimRewardUseCase(
      expeditionRepository: expeditionRepository,
      walletRepository: walletRepository,
      inventoryRepository: inventoryRepository,
      shopRepository: shopRepository,
      achievementTracker: achievementTracker,
    );

    await claimRewardUseCase(rewardId: 'reward-1', currentHour: 12);

    expect(expeditionRepository.claimedRewardsCount, 3);
    expect(achievementRepository.isUnlocked(AchievementId.penjelajah), isTrue);

    // 100 saldo awal + 15 hadiah ekspedisi + 30 reward achievement.
    expect(walletRepository.balance, 145);
  });

  test('Hadiah yang sudah diklaim tidak bisa diklaim kembali', () async {
    await claimRewardUseCase(rewardId: 'reward-1', currentHour: 5);

    await expectLater(
      claimRewardUseCase(rewardId: 'reward-1', currentHour: 6),
      throwsA(isA<StateError>()),
    );

    expect(expeditionRepository.requestCount, 1);
    expect(walletRepository.balance, 115);
    expect(expeditionRepository.claimedRewardsCount, 1);
  });

  test('Gagal jika permintaan hadiah dari server gagal', () async {
    expeditionRepository.requestError = Exception('Server tidak tersedia');

    await expectLater(
      claimRewardUseCase(
        rewardId: 'reward-1',
        currentHour: 5,
      ),
      throwsA(isA<Exception>()),
    );

    expect(walletRepository.balance, 100);
    expect(inventoryRepository.items, isEmpty);
    expect(expeditionRepository.pendingRewards.length, 1);
    expect(expeditionRepository.claimedRewardsCount, 0);
  });

  test('Gagal jika bonus item tidak ditemukan di katalog', () async {
    expeditionRepository.rewardResult = ExpeditionRewardResult(
      coins: 15,
      bonusItemId: 'item-tidak-ada',
    );

    shopRepository.catalog = [];

    await expectLater(
      claimRewardUseCase(
        rewardId: 'reward-1',
        currentHour: 5,
      ),
      throwsA(isA<StateError>()),
    );

    expect(walletRepository.balance, 100);
    expect(inventoryRepository.items, isEmpty);
    expect(expeditionRepository.pendingRewards.length, 1);
    expect(expeditionRepository.claimedRewardsCount, 0);
  });

  test('Tidak meminta hadiah jika pending reward tidak ditemukan', () async {
    await expectLater(
      claimRewardUseCase(
        rewardId: 'reward-tidak-ada',
        currentHour: 5,
      ),
      throwsA(isA<StateError>()),
    );

    expect(expeditionRepository.requestCount, 0);
    expect(walletRepository.balance, 100);
    expect(inventoryRepository.items, isEmpty);
  });
}
