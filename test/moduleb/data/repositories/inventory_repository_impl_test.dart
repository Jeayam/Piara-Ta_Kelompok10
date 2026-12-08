import 'package:flutter_test/flutter_test.dart';
import 'package:vp_piaraku_kelompok_10/data/repositories/inventory_repository_impl.dart';
import 'package:vp_piaraku_kelompok_10/domain/constants/game_rules.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/inventory_item.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/shop_item.dart';

import '../../helpers/module_b_test_helpers.dart';

InventoryItem biskuit(int qty) => InventoryItem(
  itemId: GameRules.biskuitItemId,
  name: 'Biskuit',
  type: ItemType.food,
  quantity: qty,
  basePrice: GameRules.biskuitBasePrice,
);

const ball = InventoryItem(
  itemId: GameRules.ballItemId,
  name: 'Bola',
  type: ItemType.toy,
  quantity: 1,
  basePrice: GameRules.ballBasePrice,
);

void main() {
  test('S0: tas berisi 2 Biskuit', () async {
    final inv = InventoryRepositoryImpl(await createTestStorage());
    await inv.load();

    expect(inv.getQuantity(GameRules.biskuitItemId), 2);
    expect(inv.totalItemCount, 2);
    expect(inv.hasBall, isFalse);
  });

  test('addItem menggabungkan item sama dan removeItem menghapus entry habis', () async {
    final inv = InventoryRepositoryImpl(await createTestStorage());
    await inv.load();

    await inv.addItem(biskuit(3));
    expect(inv.getQuantity(GameRules.biskuitItemId), 5);
    expect(inv.items.length, 1);

    await inv.removeItem(GameRules.biskuitItemId, quantity: 5);
    expect(inv.getItem(GameRules.biskuitItemId), isNull);
    expect(inv.items, isEmpty);
  });

  test('FR-TKO-02: tas penuh pada 10 item (Bola ikut dihitung)', () async {
    final inv = InventoryRepositoryImpl(await createTestStorage());
    await inv.load();

    await inv.addItem(biskuit(7)); // 2 + 7 = 9
    expect(inv.isFull, isFalse);
    await inv.addItem(ball); // total 10
    expect(inv.isFull, isTrue);
    expect(inv.hasBall, isTrue);
    await expectLater(inv.addItem(biskuit(1)), throwsStateError);
  });

  test('Bola maksimal 1 dan removeItem barang yang tidak ada ditolak', () async {
    final inv = InventoryRepositoryImpl(await createTestStorage());
    await inv.load();

    await inv.addItem(ball);
    await expectLater(inv.addItem(ball), throwsStateError);
    await expectLater(
      inv.removeItem(GameRules.ikanItemId),
      throwsStateError,
    );
  });

  test('tas kosong yang tersimpan ("[]") tidak diisi ulang dengan S0', () async {
    final storage = await createTestStorage();
    final first = InventoryRepositoryImpl(storage);
    await first.load();
    await first.removeItem(GameRules.biskuitItemId, quantity: 2);

    final second = InventoryRepositoryImpl(storage);
    await second.load();

    expect(second.items, isEmpty);
  });

  test('NFR-DAT-01: isi tas pulih setelah load ulang', () async {
    final storage = await createTestStorage();
    final first = InventoryRepositoryImpl(storage);
    await first.load();
    await first.addItem(ball);

    final second = InventoryRepositoryImpl(storage);
    await second.load();

    expect(second.hasBall, isTrue);
    expect(second.totalItemCount, 3);
  });
}
