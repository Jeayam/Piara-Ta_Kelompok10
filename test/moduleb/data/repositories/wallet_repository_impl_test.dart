import 'package:flutter_test/flutter_test.dart';
import 'package:vp_piaraku_kelompok_10/data/repositories/wallet_repository_impl.dart';
import 'package:vp_piaraku_kelompok_10/domain/constants/game_rules.dart';

import '../../helpers/module_b_test_helpers.dart';

void main() {
  test('S0: saldo 100 dan riwayat kosong', () async {
    final wallet = WalletRepositoryImpl(await createTestStorage());
    await wallet.load();

    expect(wallet.balance, GameRules.initialCoins);
    expect(wallet.transactions, isEmpty);
  });

  test('TC-23: saldo = 100 + jumlah semua transaksi, terbaru di atas', () async {
    final wallet = WalletRepositoryImpl(await createTestStorage());
    await wallet.load();

    await wallet.addTransaction(hour: 0, amount: -30, description: 'Beli Biskuit ×3');
    await wallet.addTransaction(hour: 1, amount: 3, description: 'Main');
    await wallet.addTransaction(hour: 2, amount: 12, description: 'Jual Ikan Bakar');

    final sum = wallet.transactions.fold<int>(0, (s, t) => s + t.amount);
    expect(wallet.balance, GameRules.initialCoins + sum);
    expect(wallet.balance, 85);
    expect(wallet.transactions.first.description, 'Jual Ikan Bakar');
    expect(wallet.transactions.last.description, 'Beli Biskuit ×3');
  });

  test('recentTransactions maksimal 20 dan transaksi id unik', () async {
    final wallet = WalletRepositoryImpl(await createTestStorage());
    await wallet.load();

    for (var i = 0; i < 25; i++) {
      await wallet.addTransaction(hour: i, amount: 1, description: 'T$i');
    }

    expect(wallet.transactions.length, 25);
    expect(wallet.recentTransactions.length, GameRules.recentTransactionsLimit);
    expect(wallet.recentTransactions.first.description, 'T24');
    expect(wallet.transactions.map((t) => t.id).toSet().length, 25);
  });

  test('FR-TKO-07: saldo tidak boleh negatif dan state tidak berubah', () async {
    final wallet = WalletRepositoryImpl(await createTestStorage());
    await wallet.load();

    await expectLater(
      wallet.addTransaction(hour: 0, amount: -101, description: 'X'),
      throwsStateError,
    );

    expect(wallet.balance, 100);
    expect(wallet.transactions, isEmpty);
    expect(wallet.canAfford(100), isTrue);
    expect(wallet.canAfford(101), isFalse);
  });

  test('NFR-DAT-01: data pulih setelah instance baru memuat storage', () async {
    final storage = await createTestStorage();
    final first = WalletRepositoryImpl(storage);
    await first.load();
    await first.addTransaction(hour: 5, amount: -40, description: 'Beli Obat ×1');

    final second = WalletRepositoryImpl(storage);
    await second.load();

    expect(second.balance, 60);
    expect(second.transactions.single.description, 'Beli Obat ×1');
  });

  test('dua addTransaction bersamaan tidak saling menimpa', () async {
    final wallet = WalletRepositoryImpl(await createTestStorage());
    await wallet.load();

    await Future.wait([
      wallet.addTransaction(hour: 0, amount: 10, description: 'A'),
      wallet.addTransaction(hour: 0, amount: 20, description: 'B'),
    ]);

    expect(wallet.transactions.length, 2);
    expect(wallet.balance, 130);
  });
}
