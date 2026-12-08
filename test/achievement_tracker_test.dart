import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:vp_piaraku_kelompok_10/domain/models/achievement.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/coin_transaction.dart';
import 'package:vp_piaraku_kelompok_10/domain/repositories/achievement_repository.dart';
import 'package:vp_piaraku_kelompok_10/domain/repositories/wallet_repository.dart';
import 'package:vp_piaraku_kelompok_10/domain/use_cases/achievement_tracker.dart';

class FakeAchievementRepository extends ChangeNotifier
    implements AchievementRepository {
  final List<Achievement> _achievements = [...Achievement.defaultList()];
  Achievement? _activeBannerAchievement;

  @override
  List<Achievement> get achievements => List.unmodifiable(_achievements);

  @override
  Achievement? get activeBannerAchievement => _activeBannerAchievement;

  @override
  bool isUnlocked(AchievementId id) {
    return _achievements.any((item) => item.id == id && item.isUnlocked);
  }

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

    return achievement;
  }

  @override
  void dismissBanner() {
    _activeBannerAchievement = null;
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
  }

  @override
  Future<void> load() async {}
}

void main() {
  late FakeAchievementRepository achievementRepository;
  late FakeWalletRepository walletRepository;
  late AchievementTracker achievementTracker;

  setUp(() {
    achievementRepository = FakeAchievementRepository();
    walletRepository = FakeWalletRepository();

    achievementTracker = AchievementTracker(
      achievementRepository: achievementRepository,
      walletRepository: walletRepository,
    );
  });

  test('Achievement terbuka dan reward diberikan', () async {
    final result = await achievementTracker.unlockAchievement(
      id: AchievementId.sahabatPertama,
      currentHour: 5,
    );

    expect(result, isNotNull);
    expect(result!.isUnlocked, isTrue);
    expect(result.unlockedHour, 5);

    expect(walletRepository.balance, 110);
    expect(walletRepository.transactions.length, 1);
    expect(walletRepository.transactions.first.amount, 10);
    expect(
      walletRepository.transactions.first.description,
      'Pencapaian: Sahabat Pertama',
    );
  });

  test('Achievement yang sudah terbuka tidak memberikan reward lagi', () async {
    await achievementTracker.unlockAchievement(
      id: AchievementId.sahabatPertama,
      currentHour: 5,
    );

    final secondResult = await achievementTracker.unlockAchievement(
      id: AchievementId.sahabatPertama,
      currentHour: 10,
    );

    expect(secondResult, isNull);
    expect(walletRepository.balance, 110);
    expect(walletRepository.transactions.length, 1);
  });
}
