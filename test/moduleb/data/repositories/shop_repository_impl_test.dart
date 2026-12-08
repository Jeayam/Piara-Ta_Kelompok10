import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:vp_piaraku_kelompok_10/data/repositories/shop_repository_impl.dart';
import 'package:vp_piaraku_kelompok_10/data/services/shop_service.dart';
import 'package:vp_piaraku_kelompok_10/domain/constants/game_rules.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/shop_item.dart';

void main() {
  ShopRepositoryImpl createRepo({double failureRate = 0.0, int seed = 42}) {
    return ShopRepositoryImpl(
      ShopService(failureRate: failureRate, random: Random(seed)),
      random: Random(seed),
    );
  }

  test('fetchCatalog memetakan 5 item, hunger menjadi nilai negatif', () async {
    final repo = createRepo();
    final items = await repo.fetchCatalog(currentHour: 47);

    expect(items.length, 5);
    expect(repo.getCatalogItem('biskuit')!.hungerDelta, -15);
    expect(repo.getCatalogItem('ikan')!.hungerDelta, -35);
    expect(repo.getCatalogItem('obat')!.type, ItemType.medicine);
    expect(repo.getCatalogItem('bola')!.isPermanent, isTrue);
    expect(repo.getCatalogItem('tidak-ada'), isNull);
  });

  test('basePrice dari service sama dengan konstanta GameRules (ADR-2)', () async {
    final repo = createRepo();
    await repo.fetchCatalog(currentHour: 47);

    expect(repo.getCatalogItem('biskuit')!.basePrice, GameRules.biskuitBasePrice);
    expect(repo.getCatalogItem('ikan')!.basePrice, GameRules.ikanBasePrice);
    expect(repo.getCatalogItem('obat')!.basePrice, GameRules.obatBasePrice);
    expect(repo.getCatalogItem('vitamin')!.basePrice, GameRules.vitaminBasePrice);
    expect(repo.getCatalogItem('bola')!.basePrice, GameRules.ballBasePrice);
  });

  test('TW-11: catalogPrice dalam rentang ±10% dan berubah antar reload', () async {
    final repo = createRepo();
    final seen = <String, Set<int>>{};

    for (var i = 0; i < 6; i++) {
      for (final item in await repo.fetchCatalog(currentHour: 47)) {
        final min = (item.basePrice * GameRules.floatingPriceMinFactor).round();
        final max = (item.basePrice * GameRules.floatingPriceMaxFactor).round();
        expect(item.catalogPrice, inInclusiveRange(min, max));
        seen.putIfAbsent(item.id, () => {}).add(item.catalogPrice);
      }
    }
    // Setidaknya satu item harus berubah harga di antara 6 kali reload.
    expect(seen.values.any((prices) => prices.length > 1), isTrue);
  });

  test('TW-11: seed sama menghasilkan harga yang sama (repeatable)', () async {
    final a = await createRepo(seed: 7).fetchCatalog(currentHour: 47);
    final b = await createRepo(seed: 7).fetchCatalog(currentHour: 47);

    expect(a.map((e) => e.catalogPrice).toList(),
        b.map((e) => e.catalogPrice).toList());
  });

  test('TW-08 tidak dihitung di repository: effectivePrice dinamis per jam', () async {
    final repo = createRepo();
    await repo.fetchCatalog(currentHour: 47);
    final item = repo.getCatalogItem('ikan')!;

    expect(item.effectivePrice(47), item.catalogPrice);
    expect(item.effectivePrice(48), (item.catalogPrice * 80) ~/ 100);
  });

  test('service gagal: exception diteruskan dan katalog lama tidak berubah', () async {
    final repo = createRepo(failureRate: 1.0);

    await expectLater(repo.fetchCatalog(currentHour: 47), throwsException);
    await expectLater(
      repo.purchaseItem(itemId: 'biskuit', quantity: 1),
      throwsException,
    );
    expect(repo.catalog, isEmpty);
  });
}
