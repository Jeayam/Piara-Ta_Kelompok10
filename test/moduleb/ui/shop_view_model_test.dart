import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:vp_piaraku_kelompok_10/data/repositories/inventory_repository_impl.dart';
import 'package:vp_piaraku_kelompok_10/data/repositories/wallet_repository_impl.dart';
import 'package:vp_piaraku_kelompok_10/domain/use_cases/achievement_tracker.dart';
import 'package:vp_piaraku_kelompok_10/domain/use_cases/buy_item_use_case.dart';
import 'package:vp_piaraku_kelompok_10/domain/use_cases/sell_item_use_case.dart';
import 'package:vp_piaraku_kelompok_10/ui/shop/shop_view_model.dart';

import '../helpers/module_b_test_helpers.dart';

void main() {
  late WalletRepositoryImpl wallet;
  late InventoryRepositoryImpl inventory;
  late TestShopRepository shop;
  late TestClock clock;
  late ShopViewModel vm;

  setUp(() async {
    final storage = await createTestStorage();
    wallet = WalletRepositoryImpl(storage);
    inventory = InventoryRepositoryImpl(storage);
    await wallet.load();
    await inventory.load(); // S0: 100 koin, 2 Biskuit
    shop = TestShopRepository();
    clock = TestClock();
    final tracker = AchievementTracker(
      achievementRepository: TestAchievementRepository(),
      walletRepository: wallet,
    );
    vm = ShopViewModel(
      shopRepo: shop,
      inventoryRepo: inventory,
      clockRepo: clock,
      buyItemUseCase: BuyItemUseCase(
        shopRepo: shop,
        walletRepo: wallet,
        inventoryRepo: inventory,
        clockRepo: clock,
        achievementTracker: tracker,
      ),
      sellItemUseCase: SellItemUseCase(
        inventoryRepo: inventory,
        walletRepo: wallet,
        clockRepo: clock,
        achievementTracker: tracker,
      ),
    );
  });

  test('FR-TKO-01: loadCatalog sukses mengisi katalog tanpa error', () async {
    await vm.loadCatalog();

    expect(vm.catalog.length, 3);
    expect(vm.catalogError, isNull);
    expect(vm.isLoadingCatalog, isFalse);
  });

  test('FR-TKO-01: gagal -> pesan Indonesia, Retry sukses menghapus error', () async {
    shop.failFetch = true;
    await vm.loadCatalog();
    expect(vm.catalogError, 'Toko tidak bisa dibuka, coba lagi');
    expect(vm.isLoadingCatalog, isFalse);

    shop.failFetch = false;
    await vm.loadCatalog(); // Retry
    expect(vm.catalogError, isNull);
    expect(vm.catalog.length, 3);
  });

  test('NFR-UX-01: saat katalog dimuat, loading aktif dan Buy nonaktif', () async {
    shop.fetchGate = Completer<void>();

    final loading = vm.loadCatalog();
    expect(vm.isLoadingCatalog, isTrue);
    expect(vm.canBuy, isFalse);

    // Panggilan kedua saat masih memuat diabaikan.
    await vm.loadCatalog();
    expect(shop.fetchCalls, 1);

    shop.fetchGate!.complete();
    await loading;
    expect(vm.isLoadingCatalog, isFalse);
    expect(vm.canBuy, isTrue);
  });

  test('beli sukses: pesan sukses, jumlah kembali ke 1, saldo berubah', () async {
    await vm.loadCatalog();
    vm.setQuantity('biskuit', 3);

    await vm.buy('biskuit');

    expect(vm.feedbackMessage, 'Berhasil membeli Biskuit ×3');
    expect(vm.isFeedbackError, isFalse);
    expect(vm.quantityFor('biskuit'), 1);
    expect(wallet.balance, 70);
    expect(vm.capacityLabel, '5/10');
  });

  test('beli ditolak: pesan SRS ditampilkan sebagai error', () async {
    await vm.loadCatalog();
    await wallet.addTransaction(hour: 0, amount: -95, description: 'uji'); // sisa 5

    await vm.buy('ikan');

    expect(vm.feedbackMessage, 'Koin tidak cukup');
    expect(vm.isFeedbackError, isTrue);
    expect(shop.purchaseCalls, 0);
  });

  test('TC-13: server gagal -> "Toko sedang sibuk, coba lagi", state tetap', () async {
    await vm.loadCatalog();
    shop.failPurchase = true;

    await vm.buy('ikan');

    expect(vm.feedbackMessage, 'Toko sedang sibuk, coba lagi');
    expect(vm.isFeedbackError, isTrue);
    expect(wallet.balance, 100);
    expect(wallet.transactions, isEmpty);
    expect(vm.isBuying, isFalse);
  });

  test('TC-26: tap Buy berulang saat server lambat -> satu pembelian', () async {
    await vm.loadCatalog();
    shop.gate = Completer<void>();

    final first = vm.buy('biskuit');
    expect(vm.isBuying, isTrue);
    expect(vm.buyingItemId, 'biskuit');
    expect(vm.canBuy, isFalse);

    await vm.buy('biskuit'); // tap ke-2 diabaikan oleh ViewModel
    await vm.buy('ikan'); // item lain juga ditahan
    shop.gate!.complete();
    await first;

    expect(shop.purchaseCalls, 1);
    expect(wallet.transactions.length, 1);
    expect(vm.isBuying, isFalse);
    expect(vm.canBuy, isTrue);
  });

  test('jual: pesan sukses berisi koin yang diterima', () async {
    await vm.loadCatalog();

    await vm.sell('biskuit');

    expect(vm.feedbackMessage, 'Biskuit terjual, +5 Koin');
    expect(vm.isFeedbackError, isFalse);
    expect(wallet.balance, 105);
    expect(vm.inventoryCount, 1);
  });

  test('picker jumlah dibatasi 1 sampai 5', () async {
    await vm.loadCatalog();

    vm.setQuantity('biskuit', 0);
    expect(vm.quantityFor('biskuit'), 1);
    vm.setQuantity('biskuit', 9);
    expect(vm.quantityFor('biskuit'), 5);
    vm.setQuantity('biskuit', 4);
    expect(vm.quantityFor('biskuit'), 4);
  });

  test('TW-08: harga tampil mengikuti jam dan sama dengan harga dibayar', () async {
    await vm.loadCatalog();
    final ikan = vm.catalog.firstWhere((i) => i.id == 'ikan');

    expect(vm.isMarketDay, isFalse);
    expect(vm.priceOf(ikan), 25);

    clock.hour = 48;
    expect(vm.isMarketDay, isTrue);
    expect(vm.priceOf(ikan), 20);

    await vm.buy('ikan');
    expect(wallet.transactions.single.amount, -20);
  });

  test('teks efek item memakai angka dari GameRules', () async {
    await vm.loadCatalog();
    final biskuit = vm.catalog.firstWhere((i) => i.id == 'biskuit');

    expect(vm.effectText(biskuit), 'Lapar -15');
  });
}
