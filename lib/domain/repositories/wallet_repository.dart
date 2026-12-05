import 'package:flutter/foundation.dart';

import '../models/coin_transaction.dart';

abstract class WalletRepository implements Listenable {
  /// Saldo koin aktif saat ini (dimulai dari 100 pada S0, tidak pernah negatif FR-TKO-07).
  int get balance;

  /// Seluruh riwayat transaksi koin, terurut dari yang paling baru (FR-TKO-05).
  List<CoinTransaction> get transactions;

  /// Maksimal 20 transaksi terbaru untuk ditampilkan pada WalletScreen (UI-04, FR-TKO-05).
  List<CoinTransaction> get recentTransactions;

  /// Mengecek apakah saldo mencukupi untuk pengeluaran sebesar [cost].
  bool canAfford(int cost);

  /// Mencatat transaksi koin (+/-) dari modul mana pun dan menyimpannya ke storage (FR-TKO-05).
  Future<void> addTransaction({
    required int hour,
    required int amount,
    required String description,
  });

  /// Memuat saldo dan riwayat transaksi dari StorageService (NFR-DAT-01).
  Future<void> load();
}
