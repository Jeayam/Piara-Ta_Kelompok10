import 'package:flutter/foundation.dart';

import '../../domain/constants/game_rules.dart';
import '../../domain/models/achievement.dart';
import '../../domain/models/inventory_item.dart';
import '../../domain/models/pet.dart';
import '../../domain/models/shop_item.dart';
import '../../domain/repositories/achievement_repository.dart';
import '../../domain/repositories/expedition_repository.dart';
import '../../domain/repositories/game_clock_repository.dart';
import '../../domain/repositories/inventory_repository.dart';
import '../../domain/repositories/pet_repository.dart';
import '../../domain/repositories/wallet_repository.dart';
import '../../domain/use_cases/adopt_pet_use_case.dart';
import '../../domain/use_cases/advance_time_use_case.dart';
import '../../domain/use_cases/feed_pet_use_case.dart';
import '../../domain/use_cases/play_pet_use_case.dart';

class PetsViewModel extends ChangeNotifier {
  final PetRepository _petRepo;
  final GameClockRepository _clockRepo;
  final WalletRepository _walletRepo;
  final InventoryRepository _inventoryRepo;
  final ExpeditionRepository _expeditionRepo;
  final AchievementRepository _achievementRepo;
  final FeedPetUseCase _feedPetUseCase;
  final PlayPetUseCase _playPetUseCase;
  final AdoptPetUseCase _adoptPetUseCase;
  final AdvanceTimeUseCase _advanceTimeUseCase;

  String? _feedbackMessage;
  bool _isFeedbackError = false;
  bool _isBusy = false;

  PetsViewModel({
    required this._petRepo,
    required this._clockRepo,
    required this._walletRepo,
    required this._inventoryRepo,
    required this._expeditionRepo,
    required this._achievementRepo,
    required this._feedPetUseCase,
    required this._playPetUseCase,
    required this._adoptPetUseCase,
    required this._advanceTimeUseCase,
  }) {
    _petRepo.addListener(_onDependencyChanged);
    _clockRepo.addListener(_onDependencyChanged);
    _walletRepo.addListener(_onDependencyChanged);
    _inventoryRepo.addListener(_onDependencyChanged);
    _expeditionRepo.addListener(_onDependencyChanged);
    _achievementRepo.addListener(_onDependencyChanged);
  }

  List<Pet> get pets => _petRepo.pets;
  Pet? get selectedPet => _petRepo.selectedPet;
  int get currentHour => _clockRepo.currentHour;
  int get coinBalance => _walletRepo.balance;
  Achievement? get activeBanner => _achievementRepo.activeBannerAchievement;
  bool get hasBall => _inventoryRepo.hasBall;
  bool get canAdoptMore => _petRepo.pets.length < GameRules.maxPets;
  int get adoptCost => _petRepo.pets.isEmpty ? 0 : GameRules.adoptCostCoins;
  bool get isBusy => _isBusy;

  String? get feedbackMessage => _feedbackMessage;
  bool get isFeedbackError => _isFeedbackError;

  List<InventoryItem> get feedableItems => _inventoryRepo.items
      .where((item) => item.type != ItemType.toy && item.quantity > 0)
      .toList();

  bool isPetOnExpedition(String petId) =>
      _expeditionRepo.isPetOnExpedition(petId);

  void _onDependencyChanged() => notifyListeners();

  void _setFeedback(String message, {bool isError = false}) {
    _feedbackMessage = message;
    _isFeedbackError = isError;
    notifyListeners();
  }

  void clearFeedback() {
    _feedbackMessage = null;
  }

  void dismissBanner() {
    _achievementRepo.dismissBanner();
  }

  Future<void> selectPet(String petId) async {
    try {
      await _petRepo.selectPet(petId);
    } catch (_) {
      _setFeedback('Gagal mengganti peliharaan aktif.', isError: true);
    }
  }

  Future<void> feedSelectedPet(String itemId) async {
    final pet = selectedPet;
    if (pet == null || _isBusy) return;
    _isBusy = true;
    notifyListeners();

    try {
      final result = await _feedPetUseCase.execute(
        petId: pet.id,
        itemId: itemId,
      );
      if (!result.isSuccess) {
        _setFeedback(
          result.errorMessage ?? 'Gagal memberi makan',
          isError: true,
        );
      } else {
        _setFeedback('${pet.name} berhasil diberi item!');
      }
    } catch (_) {
      _setFeedback('Terjadi kesalahan saat menyimpan data.', isError: true);
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> playWithSelectedPet() async {
    final pet = selectedPet;
    if (pet == null || _isBusy) return;
    _isBusy = true;
    notifyListeners();

    try {
      final result = await _playPetUseCase.execute(petId: pet.id);
      if (!result.isSuccess) {
        _setFeedback(result.errorMessage ?? 'Gagal bermain', isError: true);
      } else {
        final bonusText = result.usedBall ? ' (Bonus Bola!)' : '';
        _setFeedback(
          'Seru main bersama ${pet.name}! +${result.coinsEarned} Koin$bonusText',
        );
      }
    } catch (_) {
      _setFeedback('Terjadi kesalahan saat menyimpan data.', isError: true);
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> sleepSelectedPet() async {
    final pet = selectedPet;
    if (pet == null || _isBusy) return;
    _isBusy = true;
    notifyListeners();

    try {
      final result = await _advanceTimeUseCase.sleepPet(pet.id);
      if (!result.isSuccess) {
        _setFeedback(result.errorMessage ?? 'Gagal tidur', isError: true);
      } else {
        _setFeedback(
          _buildAdvanceMessage(
            '${pet.name} tidur${GameRules.sleepDurationHours} jam',
            result,
          ),
        );
      }
    } catch (_) {
      _setFeedback('Terjadi kesalahan saat menyimpan data.', isError: true);
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> skipOneHour() async {
    if (_isBusy) return;
    _isBusy = true;
    notifyListeners();

    try {
      final result = await _advanceTimeUseCase.skipOneHour();
      if (!result.isSuccess) {
        _setFeedback(
          result.errorMessage ?? 'Gagal memajukan waktu',
          isError: true,
        );
      } else {
        _setFeedback(
          _buildAdvanceMessage('Waktu maju ke Jam ${result.newHour}', result),
        );
      }
    } catch (_) {
      _setFeedback('Terjadi kesalahan saat menyimpan data.', isError: true);
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<bool> adoptPet({
    required String name,
    required PetSpecies species,
  }) async {
    if (_isBusy) return false;
    _isBusy = true;
    notifyListeners();

    try {
      final result = await _adoptPetUseCase.execute(
        name: name,
        species: species,
      );
      if (!result.isSuccess) {
        _setFeedback(result.errorMessage ?? 'Gagal mengadopsi', isError: true);
        return false;
      }
      if (result.pet != null && _petRepo.selectedPetId != result.pet!.id) {
        try {
          await _petRepo.selectPet(result.pet!.id);
        } catch (_) {
          // Adopsi sudah tersimpan; kegagalan memilih otomatis tidak membatalkan adopsi.
        }
      }
      _setFeedback('Selamat! ${result.pet?.name ?? name} resmi diadopsi.');
      return true;
    } catch (_) {
      _setFeedback('Terjadi kesalahan saat menyimpan data.', isError: true);
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  String _buildAdvanceMessage(String base, AdvanceTimeResult result) {
    final parts = <String>[base];
    if (result.dailyAllowanceCoins > 0) {
      parts.add('Uang saku +${result.dailyAllowanceCoins} Koin');
    }
    if (result.completedExpeditionsCount > 0) {
      parts.add('${result.completedExpeditionsCount} ekspedisi selesai');
    }
    if (result.enteredMarketDay) {
      parts.add('Hari Pasar dimulai! Diskon spesial di Toko');
    }
    if (result.runawayPets.isNotEmpty) {
      final names = result.runawayPets.map((p) => p.name).join(', ');
      parts.add(
        '$names kabur karena sakit${GameRules.runawaySickHours} jam!',
      );
    }
    return parts.join(' • ');
  }

  @override
  void dispose() {
    _petRepo.removeListener(_onDependencyChanged);
    _clockRepo.removeListener(_onDependencyChanged);
    _walletRepo.removeListener(_onDependencyChanged);
    _inventoryRepo.removeListener(_onDependencyChanged);
    _expeditionRepo.removeListener(_onDependencyChanged);
    _achievementRepo.removeListener(_onDependencyChanged);
    super.dispose();
  }
}