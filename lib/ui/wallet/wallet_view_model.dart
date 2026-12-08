import 'package:flutter/foundation.dart';

import '../../domain/models/coin_transaction.dart';
import '../../domain/repositories/game_clock_repository.dart';
import '../../domain/repositories/wallet_repository.dart';

/// State layar Wallet (UI-04): saldo dan 20 transaksi terbaru.
/// Layar ini hanya membaca dari pemilik data, jadi selalu sinkron dengan
/// layar lain tanpa restart (NFR-ARS-07, TC-24).
class WalletViewModel extends ChangeNotifier {
  WalletViewModel({required this._walletRepo, required this._clockRepo}) {
    _walletRepo.addListener(_onDependencyChanged);
    _clockRepo.addListener(_onDependencyChanged);
  }

  final WalletRepository _walletRepo;
  final GameClockRepository _clockRepo;

  int get balance => _walletRepo.balance;
  int get currentHour => _clockRepo.currentHour;

  /// Maksimal 20 transaksi, terbaru di atas (FR-TKO-05).
  List<CoinTransaction> get transactions => _walletRepo.recentTransactions;
  bool get hasTransactions => transactions.isNotEmpty;

  void _onDependencyChanged() => notifyListeners();

  @override
  void dispose() {
    _walletRepo.removeListener(_onDependencyChanged);
    _clockRepo.removeListener(_onDependencyChanged);
    super.dispose();
  }
}

