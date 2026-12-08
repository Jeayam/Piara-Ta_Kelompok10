import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../domain/models/expedition_destination.dart';
import '../../domain/models/expedition_reward_result.dart';
import '../../domain/models/pending_reward.dart';
import '../../domain/models/pet.dart';
import '../../domain/models/running_expedition.dart';
import '../../domain/repositories/expedition_repository.dart';
import '../services/expedition_service.dart';
import '../services/storage_service.dart';

class ExpeditionRepositoryImpl extends ChangeNotifier
    implements ExpeditionRepository {
  ExpeditionRepositoryImpl({
    required this.storageService,
    required this.expeditionService,
  });

  final StorageService storageService;
  final ExpeditionService expeditionService;

  List<ExpeditionDestination> _destinations = [];
  List<RunningExpedition> _runningExpeditions = [];
  List<PendingReward> _pendingRewards = [];
  int _claimedRewardsCount = 0;

  @override
  List<ExpeditionDestination> get destinations =>
      List.unmodifiable(_destinations);

  @override
  List<RunningExpedition> get runningExpeditions =>
      List.unmodifiable(_runningExpeditions);

  @override
  List<PendingReward> get pendingRewards => List.unmodifiable(_pendingRewards);

  @override
  int get claimedRewardsCount => _claimedRewardsCount;

  @override
  bool isPetOnExpedition(String petId) {
    return _runningExpeditions.any((expedition) => expedition.petId == petId);
  }

  @override
  RunningExpedition? getActiveExpeditionForPet(String petId) {
    for (final expedition in _runningExpeditions) {
      if (expedition.petId == petId) {
        return expedition;
      }
    }

    return null;
  }

  @override
  Future<List<ExpeditionDestination>> fetchDestinations() async {
    final serviceDestinations = await expeditionService.fetchDestinations();

    final destinations = serviceDestinations.map((data) {
      return ExpeditionDestination(
        id: data['id'] as String,
        name: data['name'] as String,
        durationHours: data['hours'] as int,
        minEnergy: data['minEnergy'] as int,
        energyCost: data['energyCost'] as int,
        minStage: PetStage.values.firstWhere(
          (stage) => stage.name == data['minStage'],
        ),
        minCoins: data['coinMin'] as int,
        maxCoins: data['coinMax'] as int,
      );
    }).toList();

    _destinations = destinations;
    notifyListeners();

    return List.unmodifiable(_destinations);
  }

  @override
  Future<void> startExpedition(RunningExpedition expedition) async {
    // Siapkan data baru tanpa mengubah state terlebih dahulu.
    final updatedExpeditions = [..._runningExpeditions, expedition];

    // Simpan data baru ke SharedPreferences.
    final saved = await _saveRunningExpeditions(updatedExpeditions);

    // Batalkan proses jika penyimpanan gagal.
    if (!saved) {
      throw StateError('Gagal menyimpan data ekspedisi.');
    }

    // Perbarui state setelah penyimpanan berhasil.
    _runningExpeditions = updatedExpeditions;

    notifyListeners();
  }

  @override
  Future<int> completeFinishedExpeditions(int currentHour) async {
    final finishedExpeditions = _runningExpeditions
        .where((expedition) => expedition.isFinishedAt(currentHour))
        .toList();

    if (finishedExpeditions.isEmpty) {
      return 0;
    }

    // Simpan state lama untuk kebutuhan rollback.
    final previousRunning = _runningExpeditions;
    final previousPending = _pendingRewards;

    final finishedIds = finishedExpeditions
        .map((expedition) => expedition.id)
        .toSet();

    // Siapkan daftar ekspedisi yang masih berjalan.
    final updatedRunning = previousRunning
        .where((expedition) => !finishedIds.contains(expedition.id))
        .toList();

    // Siapkan hadiah baru dari ekspedisi yang selesai.
    final newPendingRewards = finishedExpeditions.map((expedition) {
      return PendingReward(
        id: 'reward_${expedition.id}',
        petId: expedition.petId,
        petName: expedition.petName,
        destinationId: expedition.destinationId,
        destinationName: expedition.destinationName,
        completedHour: currentHour,
      );
    }).toList();

    final updatedPending = [...previousPending, ...newPendingRewards];

    // Simpan daftar ekspedisi terlebih dahulu.
    final runningSaved = await _saveRunningExpeditions(updatedRunning);

    if (!runningSaved) {
      throw StateError('Gagal menyimpan perubahan ekspedisi.');
    }

    // Simpan daftar hadiah.
    final pendingSaved = await _savePendingRewards(updatedPending);

    if (!pendingSaved) {
      // Batalkan penyimpanan pertama jika penyimpanan hadiah gagal.
      final rollbackSaved = await _saveRunningExpeditions(previousRunning);

      if (!rollbackSaved) {
        throw StateError(
          'Gagal menyimpan hadiah dan memulihkan data ekspedisi.',
        );
      }

      throw StateError('Gagal menyimpan pending rewards.');
    }

    // Perbarui state hanya jika kedua penyimpanan berhasil.
    _runningExpeditions = updatedRunning;
    _pendingRewards = updatedPending;

    notifyListeners();

    return finishedExpeditions.length;
  }

  @override
  Future<ExpeditionRewardResult> requestServerReward(String rewardId) async {
    final rewardIndex = _pendingRewards.indexWhere(
      (reward) => reward.id == rewardId,
    );

    if (rewardIndex == -1) {
      throw StateError('Pending reward tidak ditemukan.');
    }

    final pendingReward = _pendingRewards[rewardIndex];

    // Gunakan hasil tersimpan jika hadiah pernah diminta sebelumnya.
    final cachedResult = pendingReward.rewardResult;

    if (cachedResult != null) {
      return cachedResult;
    }

    // Ambil hasil hadiah hanya jika belum ada cache.
    final serviceResult = await expeditionService.claimReward(
      pendingReward.destinationId,
    );

    final result = ExpeditionRewardResult(
      coins: serviceResult['coins'] as int,
      bonusItemId: serviceResult['item'] as String?,
    );

    final updatedPendingRewards = [..._pendingRewards];

    updatedPendingRewards[rewardIndex] = pendingReward.copyWith(
      rewardResult: result,
    );

    // Simpan hasil sebelum mengembalikannya.
    final saved = await _savePendingRewards(updatedPendingRewards);

    if (!saved) {
      throw StateError('Gagal menyimpan hasil hadiah ekspedisi.');
    }

    _pendingRewards = updatedPendingRewards;
    notifyListeners();

    return result;
  }

  @override
  Future<void> removePendingReward(String rewardId) async {
    final rewardExists = _pendingRewards.any((reward) => reward.id == rewardId);

    if (!rewardExists) {
      return;
    }

    final updatedPendingRewards = _pendingRewards
        .where((reward) => reward.id != rewardId)
        .toList();

    final updatedClaimedRewardsCount = _claimedRewardsCount + 1;

    final previousJson = jsonEncode(
      _pendingRewards.map((item) => item.toJson()).toList(),
    );

    final updatedJson = jsonEncode(
      updatedPendingRewards.map((item) => item.toJson()).toList(),
    );

    final pendingSaved = await storageService.setString(
      StorageService.keyPendingRewards,
      updatedJson,
    );

    if (!pendingSaved) {
      throw Exception('Gagal menyimpan pending rewards.');
    }

    final countSaved = await storageService.setInt(
      StorageService.keyClaimedRewardsCount,
      updatedClaimedRewardsCount,
    );

    if (!countSaved) {
      final rollbackSaved = await storageService.setString(
        StorageService.keyPendingRewards,
        previousJson,
      );

      if (!rollbackSaved) {
        throw StateError(
          'Gagal menyimpan counter dan memulihkan pending rewards.',
        );
      }

      throw Exception('Gagal menyimpan jumlah klaim ekspedisi.');
    }

    _pendingRewards = updatedPendingRewards;
    _claimedRewardsCount = updatedClaimedRewardsCount;

    notifyListeners();
  }

  @override
  Future<void> load() async {
    final runningJson = storageService.getString(
      StorageService.keyRunningExpeditions,
    );

    final pendingJson = storageService.getString(
      StorageService.keyPendingRewards,
    );

    _claimedRewardsCount =
        storageService.getInt(StorageService.keyClaimedRewardsCount) ?? 0;

    // Memuat running expeditions secara independen.
    _runningExpeditions = [];

    if (runningJson != null) {
      try {
        final decoded = jsonDecode(runningJson) as List<dynamic>;

        _runningExpeditions = decoded.map((item) {
          return RunningExpedition.fromJson(
            Map<String, dynamic>.from(item as Map),
          );
        }).toList();
      } catch (error) {
        _runningExpeditions = [];

        final saved = await _saveRunningExpeditions();

        if (!saved) {
          throw StateError('Gagal memulihkan running expeditions.');
        }
      }
    }

    _pendingRewards = [];

    if (pendingJson != null) {
      try {
        final decoded = jsonDecode(pendingJson) as List<dynamic>;

        _pendingRewards = decoded.map((item) {
          return PendingReward.fromJson(Map<String, dynamic>.from(item as Map));
        }).toList();
      } catch (error) {
        _pendingRewards = [];

        final saved = await _savePendingRewards();

        if (!saved) {
          throw StateError('Gagal memulihkan pending rewards.');
        }
      }
    }

    notifyListeners();
  }

  Future<bool> _saveRunningExpeditions([
    List<RunningExpedition>? expeditions,
  ]) async {
    final dataToSave = expeditions ?? _runningExpeditions;

    final json = jsonEncode(dataToSave.map((item) => item.toJson()).toList());

    return storageService.setString(StorageService.keyRunningExpeditions, json);
  }

  Future<bool> _savePendingRewards([List<PendingReward>? rewards]) async {
    final dataToSave = rewards ?? _pendingRewards;

    final json = jsonEncode(dataToSave.map((item) => item.toJson()).toList());

    return storageService.setString(StorageService.keyPendingRewards, json);
  }
}
