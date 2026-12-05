import 'package:flutter/foundation.dart';

import '../models/expedition_destination.dart';
import '../models/expedition_reward_result.dart';
import '../models/pending_reward.dart';
import '../models/running_expedition.dart';

abstract class ExpeditionRepository implements Listenable {
  /// Daftar destinasi ekspedisi yang dimuat dari ExpeditionService (FR-EKS-01).
  List<ExpeditionDestination> get destinations;

  /// Daftar ekspedisi yang sedang berlangsung saat ini (FR-EKS-02/03).
  List<RunningExpedition> get runningExpeditions;

  /// Daftar hadiah ekspedisi yang sudah selesai dan menunggu diklaim (FR-EKS-04/05).
  List<PendingReward> get pendingRewards;

  /// Total hadiah ekspedisi yang berhasil diklaim (syarat pencapaian Penjelajah).
  int get claimedRewardsCount;

  /// Mengecek apakah pet dengan [petId] sedang menjalani ekspedisi (FR-PET-02, FR-EKS-03).
  bool isPetOnExpedition(String petId);

  /// Mengambil data ekspedisi aktif milik [petId], atau null jika pet sedang di rumah.
  RunningExpedition? getActiveExpeditionForPet(String petId);

  /// Memuat daftar destinasi dari ExpeditionService (FR-EKS-01).
  Future<List<ExpeditionDestination>> fetchDestinations();

  /// Mencatat keberangkatan ekspedisi baru ke storage (FR-EKS-02).
  Future<void> startExpedition(RunningExpedition expedition);

  /// Memproses ekspedisi yang selesai setelah jam maju dan mengubahnya menjadi PendingReward (FR-EKS-04).
  Future<int> completeFinishedExpeditions(int currentHour);

  /// Meminta hasil hadiah acak dari ExpeditionService saat tombol Claim ditekan (FR-EKS-05).
  Future<ExpeditionRewardResult> requestServerReward(String destinationId);

  /// Menghapus pending reward setelah berhasil diklaim dan menambah counter klaim (FR-EKS-05).
  Future<void> removePendingReward(String rewardId);

  /// Memuat ekspedisi berjalan, pending reward, dan counter klaim dari StorageService (NFR-DAT-01).
  Future<void> load();
}
