import 'package:flutter_test/flutter_test.dart';
import 'package:vp_piaraku_kelompok_10/data/repositories/inventory_repository_impl.dart';
import 'package:vp_piaraku_kelompok_10/data/repositories/wallet_repository_impl.dart';
import 'package:vp_piaraku_kelompok_10/domain/constants/game_rules.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/achievement.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/inventory_item.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/shop_item.dart';
import 'package:vp_piaraku_kelompok_10/domain/use_cases/achievement_tracker.dart';
import 'package:vp_piaraku_kelompok_10/domain/use_cases/sell_item_use_case.dart';

import '../../helpers/module_b_test_helpers.dart';

const ikan = InventoryItem(
  itemId: GameRules.ikanItemId,
  name: 'Ikan Bakar',
  type: ItemType.food,
  quantity: 1,
  basePrice: GameRules.ikanBasePrice,
);

void main() {
  late WalletRepositoryImpl wallet;
  late InventoryRepositoryImpl inventory;
  late TestAchievementRepository achievements;
  late SellItemUseCase useCase;

  setUp(() async {
    final storage = await createTestStorage();
    wallet = WalletRepositoryImpl(storage);
    inventory = InventoryRepositoryImpl(storage);
    await wallet.load();
    await inventory.load(); // S0: 100 koin, 2 Biskuit
    achievements = TestAchievementRepository();
    useCase = SellItemUseCase(
      inventoryRepo: inventory,
      walletRepo: wallet,
      clockRepo: TestClock(5),
      achievementTracker: AchievementTracker(
        achievementRepository: achievements,
        walletRepository: wallet,
      ),
    );
  });

  test('TC-15: jual Ikan Bakar +12 lalu Biskuit +5, dua transaksi "Jual ..."', () async {
    await inventory.addItem(ikan);

    final first = await useCase.execute(itemId: 'ikan');
    final second = await useCase.execute(itemId: 'biskuit');

    expect(first.earnedCoins, 12);
    expect(second.earnedCoins, 5);
    expect(wallet.balance, 117);
    expect(wallet.transactions.length, 2);
    expect(wallet.transactions.last.description, 'Jual Ikan Bakar');
    expect(wallet.transactions.first.description, 'Jual Biskuit');
    expect(wallet.transactions.first.hour, 5);
    expect(inventory.getQuantity('ikan'), 0);
    expect(inventory.getQuantity('biskuit'), 1);
  });

  test('menjual barang yang tidak dimiliki -> "Barang habis", tidak ada perubahan', () async {
    final result = await useCase.execute(itemId: 'obat');

    expect(result.errorMessage, 'Barang habis');
    expect(wallet.transactions, isEmpty);
    expect(wallet.balance, 100);
  });

  test('TC-22: Juragan terbuka sekali saja saat saldo mencapai 300', () async {
    await wallet.addTransaction(hour: 0, amount: 190, description: 'uji'); // 290
    await inventory.addItem(ikan);

    final first = await useCase.execute(itemId: 'ikan'); // +12 -> 302
    expect(first.unlockedAchievements.single.id, AchievementId.juragan);
    // 302 + reward 20 dari tracker = 322, transaksi "Pencapaian: Juragan".
    expect(wallet.balance, 322);
    expect(wallet.transactions.first.description, 'Pencapaian: Juragan');

    final second = await useCase.execute(itemId: 'biskuit'); // +5, tetap >= 300
    expect(second.isSuccess, isTrue);
    expect(second.unlockedAchievements, isEmpty);
    expect(achievements.isUnlocked(AchievementId.juragan), isTrue);
    expect(wallet.balance, 327);
  });

  test('harga jual selalu 50% dari basePrice, dibulatkan ke bawah', () async {
    const ganjil = InventoryItem(
      itemId: 'x', name: 'X', type: ItemType.food, quantity: 1, basePrice: 25,
    );
    expect(ganjil.sellPrice, 12);
  });
}
