import 'package:flutter_test/flutter_test.dart';
import 'package:vp_piaraku_kelompok_10/data/repositories/wallet_repository_impl.dart';
import 'package:vp_piaraku_kelompok_10/ui/wallet/wallet_view_model.dart';

import '../helpers/module_b_test_helpers.dart';

void main() {
  late WalletRepositoryImpl wallet;
  late TestClock clock;
  late WalletViewModel vm;

  setUp(() async {
    wallet = WalletRepositoryImpl(await createTestStorage());
    await wallet.load();
    clock = TestClock(7);
    vm = WalletViewModel(walletRepo: wallet, clockRepo: clock);
  });

  test('S0: saldo 100, belum ada transaksi, jam mengikuti clock', () {
    expect(vm.balance, 100);
    expect(vm.hasTransactions, isFalse);
    expect(vm.currentHour, 7);
  });

  test('TC-24: ViewModel ikut berubah saat saldo atau jam berubah', () async {
    var notified = 0;
    vm.addListener(() => notified++);

    await wallet.addTransaction(hour: 7, amount: -30, description: 'Beli Biskuit ×3');
    expect(notified, 1);
    expect(vm.balance, 70);
    expect(vm.hasTransactions, isTrue);

    await clock.advanceHourByOne();
    expect(vm.currentHour, 8);
    expect(notified, 2);
  });

  test('TC-23: maksimal 20 transaksi, terbaru di atas', () async {
    for (var i = 1; i <= 25; i++) {
      await wallet.addTransaction(hour: i, amount: 1, description: 'T$i');
    }

    expect(vm.transactions.length, 20);
    expect(vm.transactions.first.description, 'T25');
    expect(vm.transactions.last.description, 'T6');
    expect(vm.balance, 125);
  });

  test('setelah dispose, perubahan repository tidak memberi tahu listener', () async {
    var notified = 0;
    vm.addListener(() => notified++);
    vm.dispose();

    await wallet.addTransaction(hour: 1, amount: 5, description: 'x');

    expect(notified, 0);
  });
}
