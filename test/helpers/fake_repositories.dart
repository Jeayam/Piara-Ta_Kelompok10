import 'package:flutter/foundation.dart';
import 'package:vp_piaraku_kelompok_10/domain/constants/game_rules.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/achievement.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/coin_transaction.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/expedition_destination.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/expedition_reward_result.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/inventory_item.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/pending_reward.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/pet.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/running_expedition.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/shop_item.dart';
import 'package:vp_piaraku_kelompok_10/domain/repositories/achievement_repository.dart';
import 'package:vp_piaraku_kelompok_10/domain/repositories/expedition_repository.dart';
import 'package:vp_piaraku_kelompok_10/domain/repositories/game_clock_repository.dart';
import 'package:vp_piaraku_kelompok_10/domain/repositories/inventory_repository.dart';
import 'package:vp_piaraku_kelompok_10/domain/repositories/pet_repository.dart';
import 'package:vp_piaraku_kelompok_10/domain/repositories/wallet_repository.dart';

class TestItems {
  TestItems._();

  static InventoryItem biskuit({int quantity = 2}) => InventoryItem(
    itemId: GameRules.biskuitItemId,
    name: 'Biskuit',
    type: ItemType.food,
    quantity: quantity,
    basePrice: GameRules.biskuitBasePrice,
  );

  static InventoryItem ikan({int quantity = 1}) => InventoryItem(
    itemId: GameRules.ikanItemId,
    name: 'Ikan Bakar',
    type: ItemType.food,
    quantity: quantity,
    basePrice: GameRules.ikanBasePrice,
  );

  static InventoryItem obat({int quantity = 1}) => InventoryItem(
    itemId: GameRules.obatItemId,
    name: 'Obat',
    type: ItemType.medicine,
    quantity: quantity,
    basePrice: GameRules.obatBasePrice,
  );

  static InventoryItem vitamin({int quantity = 1}) => InventoryItem(
    itemId: GameRules.vitaminItemId,
    name: 'Vitamin',
    type: ItemType.supplement,
    quantity: quantity,
    basePrice: GameRules.vitaminBasePrice,
  );

  static InventoryItem bola({int quantity = 1}) => InventoryItem(
    itemId: GameRules.ballItemId,
    name: 'Bola',
    type: ItemType.toy,
    quantity: quantity,
    basePrice: GameRules.ballBasePrice,
  );
}

Pet makePet({
  String id = 'pet_1',
  String name = 'Mochi',
  PetSpecies species = PetSpecies.cat,
  int hunger = GameRules.initialHunger,
  int happiness = GameRules.initialHappiness,
  int energy = GameRules.initialEnergy,
  int age = GameRules.initialAge,
  int cp = GameRules.initialCarePoints,
  int sickHours = 0,
  int? lastVitaminDay,
}) {
  return Pet(
    id: id,
    name: name,
    species: species,
    hunger: hunger,
    happiness: happiness,
    energy: energy,
    age: age,
    cp: cp,
    sickHours: sickHours,
    lastVitaminDay: lastVitaminDay,
  );
}

class FakePetRepository extends ChangeNotifier implements PetRepository {
  FakePetRepository({List<Pet>? initialPets, String? selectedPetId})
    : _pets = List<Pet>.from(initialPets ?? const []),
      _selectedPetId =
          selectedPetId ??
          ((initialPets != null && initialPets.isNotEmpty)
              ? initialPets.first.id
              : null);

  final List<Pet> _pets;
  String? _selectedPetId;

  @override
  List<Pet> get pets => List<Pet>.unmodifiable(_pets);

  @override
  String? get selectedPetId => _selectedPetId;

  @override
  Pet? get selectedPet =>
      _selectedPetId == null ? null : getById(_selectedPetId!);

  @override
  Pet? getById(String id) {
    for (final pet in _pets) {
      if (pet.id == id) return pet;
    }
    return null;
  }

  @override
  bool isNameTaken(String name) {
    final normalized = name.trim().toLowerCase();
    return _pets.any((p) => p.name.trim().toLowerCase() == normalized);
  }

  @override
  Future<void> selectPet(String petId) async {
    _selectedPetId = petId;
    notifyListeners();
  }

  @override
  Future<void> addPet(Pet pet) async {
    _pets.add(pet);
    _selectedPetId ??= pet.id;
    notifyListeners();
  }

  @override
  Future<void> updatePet(Pet updatedPet) async {
    final index = _pets.indexWhere((p) => p.id == updatedPet.id);
    if (index != -1) {
      _pets[index] = updatedPet;
      notifyListeners();
    }
  }

  @override
  Future<void> updateAllPets(List<Pet> updatedPets) async {
    _pets
      ..clear()
      ..addAll(updatedPets);
    if (_selectedPetId != null && getById(_selectedPetId!) == null) {
      _selectedPetId = _pets.isEmpty ? null : _pets.first.id;
    }
    notifyListeners();
  }

  @override
  Future<void> removePet(String petId) async {
    _pets.removeWhere((p) => p.id == petId);
    if (_selectedPetId == petId) {
      _selectedPetId = _pets.isEmpty ? null : _pets.first.id;
    }
    notifyListeners();
  }

  @override
  Future<void> load() async {}
}

class FakeWalletRepository extends ChangeNotifier implements WalletRepository {
  FakeWalletRepository({int initialBalance = GameRules.initialCoins})
    : _balance = initialBalance;

  int _balance;
  int _txCounter = 0;
  final List<CoinTransaction> _transactions = [];

  @override
  int get balance => _balance;

  @override
  List<CoinTransaction> get transactions =>
      List<CoinTransaction>.unmodifiable(_transactions);

  @override
  List<CoinTransaction> get recentTransactions =>
      List<CoinTransaction>.unmodifiable(
        _transactions.take(GameRules.recentTransactionsLimit),
      );

  @override
  bool canAfford(int cost) => _balance >= cost;

  @override
  Future<void> addTransaction({
    required int hour,
    required int amount,
    required String description,
  }) async {
    _balance += amount;
    if (_balance < 0) _balance = 0;
    _txCounter++;
    _transactions.insert(
      0,
      CoinTransaction(
        id: 'tx_$_txCounter',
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
  FakeInventoryRepository({List<InventoryItem>? initialItems})
    : _items = List<InventoryItem>.from(initialItems ?? const []);

  final List<InventoryItem> _items;

  @override
  List<InventoryItem> get items => List<InventoryItem>.unmodifiable(_items);

  @override
  int get totalItemCount =>
      _items.fold(0, (total, item) => total + item.quantity);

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
  Future<void> addItem(InventoryItem item) async {
    final index = _items.indexWhere((i) => i.itemId == item.itemId);
    if (index == -1) {
      _items.add(item);
    } else {
      final existing = _items[index];
      _items[index] = existing.copyWith(
        quantity: existing.quantity + item.quantity,
      );
    }
    notifyListeners();
  }

  @override
  Future<void> removeItem(String itemId, {int quantity = 1}) async {
    final index = _items.indexWhere((i) => i.itemId == itemId);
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

class FakeGameClockRepository extends ChangeNotifier
    implements GameClockRepository {
  FakeGameClockRepository({
    int initialHour = GameRules.initialHour,
    bool isGameStarted = true,
  }) : _currentHour = initialHour,
       _isGameStarted = isGameStarted;

  int _currentHour;
  bool _isGameStarted;

  @override
  int get currentHour => _currentHour;

  @override
  int get currentDay => (_currentHour ~/ GameRules.hoursPerDay) + 1;

  @override
  bool get isGameStarted => _isGameStarted;

  @override
  Future<void> startGame() async {
    _isGameStarted = true;
    notifyListeners();
  }

  @override
  Future<void> advanceHourByOne() async {
    _currentHour++;
    notifyListeners();
  }

  void setHour(int hour) {
    _currentHour = hour;
    notifyListeners();
  }

  @override
  Future<void> load() async {}
}

class FakeExpeditionRepository extends ChangeNotifier
    implements ExpeditionRepository {
  FakeExpeditionRepository({
    List<ExpeditionDestination>? destinations,
    List<RunningExpedition>? runningExpeditions,
    List<PendingReward>? pendingRewards,
    int claimedRewardsCount = 0,
  }) : _destinations = List<ExpeditionDestination>.from(
         destinations ?? const [],
       ),
       _runningExpeditions = List<RunningExpedition>.from(
         runningExpeditions ?? const [],
       ),
       _pendingRewards = List<PendingReward>.from(pendingRewards ?? const []),
       _claimedRewardsCount = claimedRewardsCount;

  final List<ExpeditionDestination> _destinations;
  final List<RunningExpedition> _runningExpeditions;
  final List<PendingReward> _pendingRewards;
  int _claimedRewardsCount;

  @override
  List<ExpeditionDestination> get destinations =>
      List<ExpeditionDestination>.unmodifiable(_destinations);

  @override
  List<RunningExpedition> get runningExpeditions =>
      List<RunningExpedition>.unmodifiable(_runningExpeditions);

  @override
  List<PendingReward> get pendingRewards =>
      List<PendingReward>.unmodifiable(_pendingRewards);

  @override
  int get claimedRewardsCount => _claimedRewardsCount;

  @override
  bool isPetOnExpedition(String petId) =>
      _runningExpeditions.any((e) => e.petId == petId);

  @override
  RunningExpedition? getActiveExpeditionForPet(String petId) {
    for (final expedition in _runningExpeditions) {
      if (expedition.petId == petId) return expedition;
    }
    return null;
  }

  @override
  Future<List<ExpeditionDestination>> fetchDestinations() async => destinations;

  @override
  Future<void> startExpedition(RunningExpedition expedition) async {
    _runningExpeditions.add(expedition);
    notifyListeners();
  }

  @override
  Future<int> completeFinishedExpeditions(int currentHour) async {
    final finished = _runningExpeditions
        .where((e) => e.isFinishedAt(currentHour))
        .toList();
    for (final exp in finished) {
      _runningExpeditions.removeWhere((e) => e.id == exp.id);
      _pendingRewards.add(
        PendingReward(
          id: 'reward_${exp.id}',
          petId: exp.petId,
          petName: exp.petName,
          destinationId: exp.destinationId,
          destinationName: exp.destinationName,
          completedHour: currentHour,
        ),
      );
    }
    if (finished.isNotEmpty) notifyListeners();
    return finished.length;
  }

  @override
  Future<ExpeditionRewardResult> requestServerReward(
    String destinationId,
  ) async => const ExpeditionRewardResult(coins: 20);

  @override
  Future<void> removePendingReward(String rewardId) async {
    _pendingRewards.removeWhere((r) => r.id == rewardId);
    _claimedRewardsCount++;
    notifyListeners();
  }

  @override
  Future<void> load() async {}
}

class FakeAchievementRepository extends ChangeNotifier
    implements AchievementRepository {
  FakeAchievementRepository({Set<AchievementId> preUnlocked = const {}})
    : _achievements = Achievement.defaultList()
          .map(
            (a) => preUnlocked.contains(a.id)
                ? a.copyWith(isUnlocked: true, unlockedHour: 0)
                : a,
          )
          .toList();

  final List<Achievement> _achievements;
  Achievement? _activeBannerAchievement;

  @override
  List<Achievement> get achievements =>
      List<Achievement>.unmodifiable(_achievements);

  @override
  Achievement? get activeBannerAchievement => _activeBannerAchievement;

  @override
  bool isUnlocked(AchievementId id) =>
      _achievements.any((a) => a.id == id && a.isUnlocked);

  @override
  Future<Achievement?> unlock({
    required AchievementId id,
    required int currentHour,
  }) async {
    final index = _achievements.indexWhere((a) => a.id == id);
    if (index == -1 || _achievements[index].isUnlocked) {
      return null;
    }
    final unlocked = _achievements[index].copyWith(
      isUnlocked: true,
      unlockedHour: currentHour,
    );
    _achievements[index] = unlocked;
    _activeBannerAchievement = unlocked;
    notifyListeners();
    return unlocked;
  }

  @override
  void dismissBanner() {
    _activeBannerAchievement = null;
    notifyListeners();
  }

  @override
  Future<void> load() async {}
}
