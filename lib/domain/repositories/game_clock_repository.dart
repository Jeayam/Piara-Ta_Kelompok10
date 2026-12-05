import 'package:flutter/foundation.dart';

abstract class GameClockRepository implements Listenable {
  /// Jam simulasi saat ini, dimulai dari 0 (Section 1.3 & 3.3).
  int get currentHour;

  /// Hari simulasi saat ini (Day 1 = Hour 0..23, Day 3 = Hour 48..71 untuk TW-08).
  int get currentDay;

  /// Menandakan apakah pemain sudah melewati layar nama pet pertama (UI-01).
  bool get isGameStarted;

  /// Menandai game telah dimulai pada Hour 0 dan menyimpannya ke storage.
  Future<void> startGame();

  /// Memajukan jam simulasi sebesar +1 jam dan menyimpannya ke storage (FR-WKT-01/02).
  Future<void> advanceHourByOne();

  /// Memuat state jam dan status awal game dari StorageService (NFR-DAT-01).
  Future<void> load();
}
