import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../domain/constants/game_rules.dart';
import '../../domain/models/coin_transaction.dart';
import '../../domain/repositories/wallet_repository.dart';
import '../services/storage_service.dart';

/// Pemilik tunggal saldo koin dan riwayat transaksi (NFR-ARS-07).
///
/// Hanya daftar transaksi yang disimpan ke storage. Saldo selalu dihitung
/// dari `initialCoins + sum(transaksi)` lalu di-cache di memori, sehingga
/// FR-TKO-06 terpenuhi secara konstruksi (lihat ADR-8).
class WalletRepositoryImpl extends ChangeNotifier implements WalletRepository {
  WalletRepositoryImpl(this._storage);

  final StorageService _storage;

  // Terbaru di indeks 0 (FR-TKO-05).
  List<CoinTransaction> _transactions = [];
  int _balance = GameRules.initialCoins;

  // Antrean sederhana: mencegah dua addTransaction berjalan bersamaan dan
  // saling menimpa state yang dibaca sebelum `await`.
  Future<void> _queue = Future.value();

  @override
  int get balance => _balance;

  @override
  List<CoinTransaction> get transactions => List.unmodifiable(_transactions);

  @override
  List<CoinTransaction> get recentTransactions => List.unmodifiable(
    _transactions.take(GameRules.recentTransactionsLimit),
  );

  @override
  bool canAfford(int cost) => _balance >= cost;

  @override
  Future<void> addTransaction({
    required int hour,
    required int amount,
    required String description,
  }) {
    final run = _queue.then(
      (_) => _add(hour: hour, amount: amount, description: description),
    );
    _queue = run.then((_) {}, onError: (_) {});
    return run;
  }

  Future<void> _add({
    required int hour,
    required int amount,
    required String description,
  }) async {
    final newBalance = _balance + amount;
    // FR-TKO-07: saldo tidak pernah negatif. Use case sudah mengecek
    // canAfford; ini hanya pengaman terakhir.
    if (newBalance < 0) throw StateError('Koin tidak cukup');

    final transaction = CoinTransaction(
      id: 'tx_${_transactions.length + 1}',
      hour: hour,
      amount: amount,
      description: description,
    );
    final updated = [transaction, ..._transactions];

    // ADR-5: pastikan tulis ke disk berhasil sebelum memori & UI berubah.
    final saved = await _storage.setString(
      StorageService.keyWalletTransactions,
      jsonEncode(updated.map((t) => t.toJson()).toList()),
    );
    if (!saved) throw StateError('Gagal menyimpan transaksi');

    _transactions = updated;
    _balance = newBalance;
    notifyListeners();
  }

  @override
  Future<void> load() async {
    final raw = _storage.getString(StorageService.keyWalletTransactions);
    var loaded = <CoinTransaction>[];
    if (raw != null) {
      try {
        final list = jsonDecode(raw) as List<dynamic>;
        loaded = list
            .map((e) => CoinTransaction.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        // Data rusak: mulai dari S0 agar aplikasi tetap bisa dibuka.
        loaded = [];
      }
    }
    _transactions = loaded;
    _balance =
        GameRules.initialCoins + loaded.fold<int>(0, (sum, t) => sum + t.amount);
    notifyListeners();
  }
}

