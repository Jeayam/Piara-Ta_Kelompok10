import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vp_piaraku_kelompok_10/data/repositories/expedition_repository_impl.dart';
import 'package:vp_piaraku_kelompok_10/data/services/expedition_service.dart';
import 'package:vp_piaraku_kelompok_10/data/services/storage_service.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/running_expedition.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/pending_reward.dart';

class FakeStorageService extends StorageService {
  FakeStorageService(super.prefs);

  bool shouldFailRunningExpedition = false;
  bool shouldFailPendingRewards = false;

  @override
  Future<bool> setString(String key, String value) {
    if (key == StorageService.keyRunningExpeditions &&
        shouldFailRunningExpedition) {
      return Future.value(false);
    }

    if (key == StorageService.keyPendingRewards && shouldFailPendingRewards) {
      return Future.value(false);
    }

    return super.setString(key, value);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences preferences;
  late FakeStorageService storageService;
  late ExpeditionRepositoryImpl repository;

  final expedition = RunningExpedition(
    id: 'expedition-1',
    petId: 'pet-1',
    petName: 'Mochi',
    destinationId: 'taman',
    destinationName: 'Taman Kota',
    startHour: 10,
    endHour: 14,
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});

    preferences = await SharedPreferences.getInstance();

    storageService = FakeStorageService(preferences);

    repository = ExpeditionRepositoryImpl(
      storageService: storageService,
      expeditionService: ExpeditionService(failureRate: 0),
    );
  });

  tearDown(() {
    repository.dispose();
  });

  group('ExpeditionRepositoryImpl', () {
    test('berhasil menyimpan ekspedisi ke repository dan storage', () async {
      await repository.startExpedition(expedition);

      // Memastikan data masuk ke state repository.
      expect(repository.runningExpeditions.length, 1);
      expect(repository.runningExpeditions.first.id, 'expedition-1');
      expect(repository.runningExpeditions.first.petName, 'Mochi');

      // Memastikan data tersimpan di SharedPreferences.
      final savedJson = preferences.getString(
        StorageService.keyRunningExpeditions,
      );

      expect(savedJson, isNotNull);

      final savedData = jsonDecode(savedJson!) as List<dynamic>;

      expect(savedData.length, 1);
      expect(savedData.first['id'], 'expedition-1');
      expect(savedData.first['destinationName'], 'Taman Kota');
    });

    test('tidak mengubah state repository jika penyimpanan gagal', () async {
      storageService.shouldFailRunningExpedition = true;

      await expectLater(
        repository.startExpedition(expedition),
        throwsA(isA<StateError>()),
      );

      // State repository harus tetap kosong.
      expect(repository.runningExpeditions, isEmpty);

      // Data tidak boleh tersimpan di SharedPreferences.
      final savedJson = preferences.getString(
        StorageService.keyRunningExpeditions,
      );

      expect(savedJson, isNull);
    });

    test('memindahkan ekspedisi selesai menjadi pending reward', () async {
      await repository.startExpedition(expedition);

      final result = await repository.completeFinishedExpeditions(14);

      // Memastikan satu ekspedisi berhasil diselesaikan.
      expect(result, 1);

      // Ekspedisi tidak lagi berjalan.
      expect(repository.runningExpeditions, isEmpty);

      // Hadiah masuk ke daftar pending rewards.
      expect(repository.pendingRewards.length, 1);
      expect(repository.pendingRewards.first.id, 'reward_expedition-1');

      expect(repository.pendingRewards.first.destinationName, 'Taman Kota');

      // Memastikan data hadiah tersimpan.
      final savedJson = preferences.getString(StorageService.keyPendingRewards);

      expect(savedJson, isNotNull);

      final savedData = jsonDecode(savedJson!) as List<dynamic>;

      expect(savedData.length, 1);
      expect(savedData.first['id'], 'reward_expedition-1');
    });

    test(
      'memulihkan ekspedisi jika penyimpanan pending reward gagal',
      () async {
        await repository.startExpedition(expedition);

        // Simulasikan kegagalan ketika menyimpan pending rewards.
        storageService.shouldFailPendingRewards = true;

        await expectLater(
          repository.completeFinishedExpeditions(14),
          throwsA(isA<StateError>()),
        );

        // Ekspedisi harus tetap ada di state repository.
        expect(repository.runningExpeditions.length, 1);
        expect(repository.runningExpeditions.first.id, 'expedition-1');

        // Pending reward tidak boleh bertambah.
        expect(repository.pendingRewards, isEmpty);

        // Data lama di SharedPreferences harus dipulihkan.
        final savedRunningJson = preferences.getString(
          StorageService.keyRunningExpeditions,
        );

        expect(savedRunningJson, isNotNull);

        final savedRunningData = jsonDecode(savedRunningJson!) as List<dynamic>;

        expect(savedRunningData.length, 1);
        expect(savedRunningData.first['id'], 'expedition-1');

        // Pending rewards tetap kosong.
        final savedPendingJson = preferences.getString(
          StorageService.keyPendingRewards,
        );

        expect(savedPendingJson, isNull);
      },
    );

    test('menggunakan hasil hadiah yang sudah tersimpan', () async {
      await repository.startExpedition(expedition);
      await repository.completeFinishedExpeditions(14);

      final firstResult = await repository.requestServerReward(
        'reward_expedition-1',
      );

      final savedJson = preferences.getString(StorageService.keyPendingRewards);

      expect(savedJson, isNotNull);

      final savedData = jsonDecode(savedJson!) as List<dynamic>;
      final savedResult =
          savedData.first['rewardResult'] as Map<String, dynamic>;

      expect(savedResult['coins'], firstResult.coins);
      expect(savedResult['bonusItemId'], firstResult.bonusItemId);

      final secondResult = await repository.requestServerReward(
        'reward_expedition-1',
      );

      expect(secondResult.coins, firstResult.coins);
      expect(secondResult.bonusItemId, firstResult.bonusItemId);
    });

    test('memulihkan hasil hadiah setelah repository dimuat ulang', () async {
      await repository.startExpedition(expedition);
      await repository.completeFinishedExpeditions(14);

      final firstResult = await repository.requestServerReward(
        'reward_expedition-1',
      );

      repository.dispose();

      repository = ExpeditionRepositoryImpl(
        storageService: storageService,
        expeditionService: ExpeditionService(failureRate: 0),
      );

      await repository.load();

      expect(repository.pendingRewards.length, 1);
      expect(
        repository.pendingRewards.first.rewardResult?.coins,
        firstResult.coins,
      );
      expect(
        repository.pendingRewards.first.rewardResult?.bonusItemId,
        firstResult.bonusItemId,
      );

      final restoredResult = await repository.requestServerReward(
        'reward_expedition-1',
      );

      expect(restoredResult.coins, firstResult.coins);
      expect(restoredResult.bonusItemId, firstResult.bonusItemId);
    });

    test('tidak mengubah state jika penyimpanan hasil hadiah gagal', () async {
      await repository.startExpedition(expedition);
      await repository.completeFinishedExpeditions(14);

      storageService.shouldFailPendingRewards = true;

      await expectLater(
        repository.requestServerReward('reward_expedition-1'),
        throwsA(isA<StateError>()),
      );

      expect(repository.pendingRewards.first.rewardResult, isNull);

      final savedJson = preferences.getString(StorageService.keyPendingRewards);

      expect(savedJson, isNotNull);

      final savedData = jsonDecode(savedJson!) as List<dynamic>;
      expect(savedData.first['rewardResult'], isNull);
    });
  });

  test('pending rewards rusak tidak menghapus running expeditions', () async {
    // Simpan satu running expedition yang valid.
    await storageService.setString(
      StorageService.keyRunningExpeditions,
      jsonEncode([expedition.toJson()]),
    );

    // Simulasikan pending rewards yang rusak.
    await storageService.setString(
      StorageService.keyPendingRewards,
      '{json-rusak',
    );

    await storageService.setInt(StorageService.keyClaimedRewardsCount, 2);

    await repository.load();

    // Running expedition tetap berhasil dipulihkan.
    expect(repository.runningExpeditions.length, 1);
    expect(repository.runningExpeditions.first.id, 'expedition-1');

    // Pending rewards direset secara independen.
    expect(repository.pendingRewards, isEmpty);

    // Counter klaim tidak ikut direset.
    expect(repository.claimedRewardsCount, 2);

    final savedPending = preferences.getString(
      StorageService.keyPendingRewards,
    );

    expect(jsonDecode(savedPending!), isEmpty);
  });

  test('running expeditions rusak tidak menghapus pending rewards', () async {
    final pendingReward = PendingReward(
      id: 'reward-1',
      petId: 'pet-1',
      petName: 'Mochi',
      destinationId: 'taman',
      destinationName: 'Taman Kota',
      completedHour: 14,
    );

    // Simulasikan running expeditions yang rusak.
    await storageService.setString(
      StorageService.keyRunningExpeditions,
      '{json-rusak',
    );

    // Simpan pending reward yang valid.
    await storageService.setString(
      StorageService.keyPendingRewards,
      jsonEncode([pendingReward.toJson()]),
    );

    await storageService.setInt(StorageService.keyClaimedRewardsCount, 2);

    await repository.load();

    // Running expeditions direset secara independen.
    expect(repository.runningExpeditions, isEmpty);

    // Pending reward tetap berhasil dipulihkan.
    expect(repository.pendingRewards.length, 1);
    expect(repository.pendingRewards.first.id, 'reward-1');

    // Counter klaim tidak ikut direset.
    expect(repository.claimedRewardsCount, 2);

    final savedRunning = preferences.getString(
      StorageService.keyRunningExpeditions,
    );

    expect(jsonDecode(savedRunning!), isEmpty);
  });
}
