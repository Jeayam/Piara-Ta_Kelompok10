import 'package:flutter/foundation.dart';

import '../../../domain/constants/game_rules.dart';
import '../../../domain/models/achievement.dart';
import '../../../domain/repositories/achievement_repository.dart';
import '../../../domain/repositories/game_clock_repository.dart';
import '../../../domain/repositories/wallet_repository.dart';
import '../../../domain/use_cases/advance_time_use_case.dart';

class MainShellViewModel extends ChangeNotifier {
  final WalletRepository _walletRepo;
  final GameClockRepository _clockRepo;
  final AchievementRepository _achievementRepo;
  final AdvanceTimeUseCase _advanceTimeUseCase;

  int _selectedIndex = 0;
  bool _isBusy = false;
  String? _feedbackMessage;
  bool _isFeedbackError = false;

  MainShellViewModel({
    required this._walletRepo,
    required this._clockRepo,
    required this._achievementRepo,
    required this._advanceTimeUseCase,
  }) {
    _walletRepo.addListener(_onDependencyChanged);
    _clockRepo.addListener(_onDependencyChanged);
    _achievementRepo.addListener(_onDependencyChanged);
  }

  int get selectedIndex => _selectedIndex;
  int get coinBalance => _walletRepo.balance;
  int get currentHour => _clockRepo.currentHour;
  Achievement? get activeBanner => _achievementRepo.activeBannerAchievement;
  bool get isBusy => _isBusy;
  String? get feedbackMessage => _feedbackMessage;
  bool get isFeedbackError => _isFeedbackError;

  void _onDependencyChanged() => notifyListeners();

  void selectTab(int index) {
    if (_selectedIndex == index) return;
    _selectedIndex = index;
    notifyListeners();
  }

  void dismissBanner() {
    _achievementRepo.dismissBanner();
  }

  void clearFeedback() {
    _feedbackMessage = null;
  }

  void _setFeedback(String message, {bool isError = false}) {
    _feedbackMessage = message;
    _isFeedbackError = isError;
    notifyListeners();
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
    _walletRepo.removeListener(_onDependencyChanged);
    _clockRepo.removeListener(_onDependencyChanged);
    _achievementRepo.removeListener(_onDependencyChanged);
    super.dispose();
  }
}