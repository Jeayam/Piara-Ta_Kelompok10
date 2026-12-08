
import 'package:flutter/foundation.dart';

import '../../domain/models/pet.dart';
import '../../domain/repositories/expedition_repository.dart';
import '../../domain/repositories/game_clock_repository.dart';
import '../../domain/repositories/pet_repository.dart';
import '../../domain/repositories/shop_repository.dart';
import '../../domain/use_cases/claim_reward_use_case.dart';
import '../../domain/use_cases/start_expedition_use_case.dart';

class ExpeditionViewModel extends ChangeNotifier {
  ExpeditionViewModel({
    required ExpeditionRepository expeditionRepository,
    required PetRepository petRepository,
    required GameClockRepository gameClockRepository,
    required StartExpeditionUseCase startExpeditionUseCase,
    required ClaimRewardUseCase claimRewardUseCase,
    required ShopRepository shopRepository,
  }) : _expeditionRepository = expeditionRepository,
       _petRepository = petRepository,
       _gameClockRepository = gameClockRepository,
       _startExpeditionUseCase = startExpeditionUseCase,
       _claimRewardUseCase = claimRewardUseCase,
       _shopRepository = shopRepository {
    _expeditionRepository.addListener(_notify);
    _petRepository.addListener(_notify);
    _gameClockRepository.addListener(_notify);
  }

  final ExpeditionRepository _expeditionRepository;
  final PetRepository _petRepository;
  final GameClockRepository _gameClockRepository;
  final StartExpeditionUseCase _startExpeditionUseCase;
  final ClaimRewardUseCase _claimRewardUseCase;
  final ShopRepository _shopRepository;

  String? _feedbackMessage;
  bool _isBusy = false;

  List get destinations => _expeditionRepository.destinations;
  List get runningExpeditions => _expeditionRepository.runningExpeditions;
  List get pendingRewards => _expeditionRepository.pendingRewards;

  List<Pet> get pets => _petRepository.pets;
  int get currentHour => _gameClockRepository.currentHour;

  String? get feedbackMessage => _feedbackMessage;
  bool get isBusy => _isBusy;

  void _notify() {
    notifyListeners();
  }

  void clearFeedback() {
    _feedbackMessage = null;
    notifyListeners();
  }

  Future<void> loadDestinations() async {
    try {
      await _expeditionRepository.fetchDestinations();
    } catch (error) {
      _setFeedback('Gagal memuat destinasi: $error');
    }
  }

  Future<void> startExpedition({
    required String petId,
    required String destinationId,
  }) async {
    if (_isBusy) return;

    _isBusy = true;
    _feedbackMessage = null;
    notifyListeners();

    try {
      await _startExpeditionUseCase(
        petId: petId,
        destinationId: destinationId,
      );
      _setFeedback('Ekspedisi berhasil dimulai!');
    } catch (error) {
      _setFeedback(error.toString().replaceFirst('Bad state: ', ''));
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> claimReward(String rewardId) async {
    if (_isBusy) return;

    _isBusy = true;
    _feedbackMessage = null;
    notifyListeners();

    try {
      // Memastikan katalog tersedia untuk membaca item bonus.
      await _shopRepository.fetchCatalog(currentHour: currentHour);

      final result = await _claimRewardUseCase(
        rewardId: rewardId,
        currentHour: currentHour,
      );

      _setFeedback(
        'Hadiah berhasil diklaim! Kamu mendapatkan ${result.coins} koin.',
      );
    } catch (error) {
      _setFeedback(error.toString().replaceFirst('Bad state: ', ''));
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  bool isPetOnExpedition(String petId) {
    return _expeditionRepository.isPetOnExpedition(petId);
  }

  Pet? getPet(String petId) {
    return _petRepository.getById(petId);
  }

  int remainingHours(String expeditionId) {
    for (final expedition in runningExpeditions) {
      if (expedition.id == expeditionId) {
        return expedition.remainingHours(currentHour);
      }
    }
    return 0;
  }

  void _setFeedback(String message) {
    _feedbackMessage = message;
    notifyListeners();
  }

  @override
  void dispose() {
    _expeditionRepository.removeListener(_notify);
    _petRepository.removeListener(_notify);
    _gameClockRepository.removeListener(_notify);
    super.dispose();
  }
}
