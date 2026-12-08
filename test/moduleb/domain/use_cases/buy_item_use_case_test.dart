import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:vp_piaraku_kelompok_10/data/repositories/inventory_repository_impl.dart';
import 'package:vp_piaraku_kelompok_10/data/repositories/wallet_repository_impl.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/inventory_item.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/shop_item.dart';
import 'package:vp_piaraku_kelompok_10/domain/use_cases/achievement_tracker.dart';
import 'package:vp_piaraku_kelompok_10/domain/use_cases/buy_item_use_case.dart';

import '../../helpers/module_b_test_helpers.dart';

void main() {
  late WalletRepositoryImpl wallet;
  late InventoryRepositoryImpl inventory;
  late TestShopRepository shop;
  late TestClock clock;
  late BuyItemUseCase useCase;

  setUp(() async {
    final storage = await createTestStorage();
    wallet = WalletRepositoryImpl(storage);
    inventory = InventoryRepositoryImpl(storage);
    await wallet.load();
    await inventory.load(); // S0: 100 koin, 2 Biskuit
    shop = TestShopRepository();
    clock = TestClock();
    useCase = BuyItemUseCase(
      shopRepo: shop,
      walletRepo: wallet,
      inventoryRepo: inventory,
      clockRepo: clock,
      achievementTracker: AchievementTracker(
        achievementRepository: TestAchievementRepository(),
        walletRepository: wallet,
      ),
    );
  });

  test('TC-11: S0, beli Biskuit ×3 -> koin 70, Biskuit 5, satu transaksi -30', () async {
    final result = await useCase.execute(itemId: 'biskuit', quantity: 3);

    expect(result.isSuccess, isTrue);
    expect(wallet.balance, 70);
    expect(inventory.getQuantity('biskuit'), 5);
    expect(wallet.transactions.length, 1);
    expect(wallet.transactions.single.amount, -30);
    expect(wallet.transactions.single.description, 'Beli Biskuit ×3');
  });

  test('TC-12: tas berisi 9, beli ×2 -> "Tas penuh", server tidak dihubungi', () async {
    await inventory.addItem(
      const InventoryItem(
        itemId: 'biskuit', name: 'Biskuit', type: ItemType.food,
        quantity: 7, basePrice: 10,
      ),
    ); // 2 + 7 = 9

    final result = await useCase.execute(itemId: 'biskuit', quantity: 2);

    expect(result.errorMessage, 'Tas penuh');
    expect(shop.purchaseCalls, 0);
    expect(wallet.balance, 100);
  });

  test('TC-13: server gagal -> pesan sibuk, saldo/tas/riwayat tidak berubah', () async {
    shop.failPurchase = true;

    final result = await useCase.execute(itemId: 'ikan', quantity: 1);

    expect(result.errorMessage, 'Toko sedang sibuk, coba lagi');
    expect(shop.purchaseCalls, 1);
    expect(wallet.balance, 100);
    expect(inventory.getQuantity('ikan'), 0);
    expect(inventory.totalItemCount, 2);
    expect(wallet.transactions, isEmpty);
  });

  test('TC-14: Bola maksimal 1 (sudah punya, atau beli ×2)', () async {
    final tooMany = await useCase.execute(itemId: 'bola', quantity: 2);
    expect(tooMany.errorMessage, 'Bola maksimal 1');

    final first = await useCase.execute(itemId: 'bola', quantity: 1);
    expect(first.isSuccess, isTrue);

    final again = await useCase.execute(itemId: 'bola', quantity: 1);
    expect(again.errorMessage, 'Bola maksimal 1');
    expect(shop.purchaseCalls, 1);
  });

  test('FR-TKO-03: koin kurang -> "Koin tidak cukup", server tidak dihubungi', () async {
    await wallet.addTransaction(hour: 0, amount: -95, description: 'uji'); // sisa 5

    final result = await useCase.execute(itemId: 'biskuit', quantity: 1);

    expect(result.errorMessage, 'Koin tidak cukup');
    expect(shop.purchaseCalls, 0);
    expect(wallet.balance, 5);
  });

  test('urutan cek: Bola mengalahkan Koin tidak cukup', () async {
    await wallet.addTransaction(hour: 0, amount: -100, description: 'uji'); // sisa 0

    final result = await useCase.execute(itemId: 'bola', quantity: 2);

    expect(result.errorMessage, 'Bola maksimal 1');
  });

  test('TW-08: jam 48 harga Ikan Bakar 20 (bukan 25), dibayar = ditampilkan', () async {
    clock.hour = 48;
    final shown = shop.getCatalogItem('ikan')!.effectivePrice(clock.currentHour);

    final result = await useCase.execute(itemId: 'ikan', quantity: 1);

    expect(shown, 20);
    expect(result.totalPrice, 20);
    expect(wallet.balance, 80);
    expect(wallet.transactions.single.hour, 48);
  });

  test('TC-26: tap Buy berkali-kali saat server lambat -> hanya satu pembelian', () async {
    shop.gate = Completer<void>();

    final first = useCase.execute(itemId: 'biskuit', quantity: 1);
    final second = useCase.execute(itemId: 'biskuit', quantity: 1);
    final third = useCase.execute(itemId: 'biskuit', quantity: 1);

    final ignoredSecond = await second;
    final ignoredThird = await third;
    expect(ignoredSecond.isIgnored, isTrue);
    expect(ignoredThird.isIgnored, isTrue);

    shop.gate!.complete();
    final firstResult = await first;

    expect(firstResult.isSuccess, isTrue);
    expect(shop.purchaseCalls, 1);
    expect(wallet.transactions.length, 1);
    expect(wallet.balance, 90);
    expect(inventory.getQuantity('biskuit'), 3);
  });

  test('setelah satu pembelian selesai, pembelian berikutnya diizinkan lagi', () async {
    await useCase.execute(itemId: 'biskuit', quantity: 1);
    final again = await useCase.execute(itemId: 'biskuit', quantity: 1);

    expect(again.isSuccess, isTrue);
    expect(wallet.transactions.length, 2);
  });
}
