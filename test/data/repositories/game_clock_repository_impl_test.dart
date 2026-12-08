import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vp_piaraku_kelompok_10/data/repositories/game_clock_repository_impl.dart';
import 'package:vp_piaraku_kelompok_10/data/services/storage_service.dart';

void main() {
  late StorageService storage;
  late GameClockRepositoryImpl repository;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    storage = StorageService(prefs);
    repository = GameClockRepositoryImpl(storage);
  });

  group('GameClockRepositoryImpl', () {
    test('load() mengembalikan state awal saat storage kosong', () async {
      await repository.load();

      expect(repository.currentHour, 0);
      expect(repository.currentDay, 1);
      expect(repository.isGameStarted, isFalse);
    });

    test('startGame() menandai game dimulai, menyimpan ke storage, dan notifyListeners', () async {
      var notifyCount = 0;
      repository.addListener(() => notifyCount++);

      await repository.startGame();

      expect(repository.isGameStarted, isTrue);
      expect(storage.getBool(StorageService.keyIsGameStarted), isTrue);
      expect(notifyCount, 1);

      final reloaded = GameClockRepositoryImpl(storage);
      await reloaded.load();
      expect(reloaded.isGameStarted, isTrue);
    });

    test('advanceHourByOne() menambah jam 1 per panggilan dan menghitung currentDay', () async {
      for (var i = 0; i < 23; i++) {
        await repository.advanceHourByOne();
      }
      expect(repository.currentHour, 23);
      expect(repository.currentDay, 1);

      await repository.advanceHourByOne();
      expect(repository.currentHour, 24);
      expect(repository.currentDay, 2);

      final reloaded = GameClockRepositoryImpl(storage);
      await reloaded.load();
      expect(reloaded.currentHour, 24);
      expect(reloaded.currentDay, 2);
    });

    test('load() fallback ke 0 jika nilai jam di storage negatif', () async {
      await storage.setInt(StorageService.keyCurrentHour, -5);
      await repository.load();
      expect(repository.currentHour, 0);
      expect(repository.currentDay, 1);
    });

    test(
      'StorageService.clearAll() ikut menghapus jam dan status mulai game',
      () async {
        await repository.startGame();
        await repository.advanceHourByOne();
        await storage.clearAll();

        final reloaded = GameClockRepositoryImpl(storage);
        await reloaded.load();
        expect(reloaded.currentHour, 0);
        expect(reloaded.isGameStarted, isFalse);
      },
    );
  });
}
