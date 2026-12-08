import 'package:flutter/foundation.dart';
import 'package:vp_piaraku_kelompok_10/data/services/storage_service.dart';
import 'package:vp_piaraku_kelompok_10/domain/repositories/game_clock_repository.dart';

class GameClockRepositoryImpl extends ChangeNotifier
    implements GameClockRepository {
  final StorageService _storage;

  int _currentHour = 0;
  bool _isGameStarted = false;

  GameClockRepositoryImpl(this._storage);

  @override
  int get currentHour => _currentHour;

  @override
  int get currentDay => (_currentHour ~/ 24) + 1;

  @override
  bool get isGameStarted => _isGameStarted;

  @override
  Future<void> load() async {
    final savedHour = _storage.getInt(StorageService.keyCurrentHour);
    final savedStarted = _storage.getBool(StorageService.keyIsGameStarted);

    _currentHour = (savedHour != null && savedHour >= 0) ? savedHour : 0;
    _isGameStarted = savedStarted ?? false;
    notifyListeners();
  }

  @override
  Future<void> startGame() async {
    final saved = await _storage.setBool(
      StorageService.keyIsGameStarted,
      true,
    );
    if (!saved) {
      throw StateError(
        'Gagal menyimpan status mulai permainan ke penyimpanan lokal.',
      );
    }

    _isGameStarted = true;
    notifyListeners();
  }

  @override
  Future<void> advanceHourByOne() async {
    final nextHour = _currentHour + 1;
    final saved = await _storage.setInt(
      StorageService.keyCurrentHour,
      nextHour,
    );
    if (!saved) {
      throw StateError('Gagal menyimpan perubahan jam ke penyimpanan lokal.');
    }

    _currentHour = nextHour;
    notifyListeners();
  }
} 