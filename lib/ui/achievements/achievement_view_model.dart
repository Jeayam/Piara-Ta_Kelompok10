
import 'package:flutter/foundation.dart';

import '../../domain/models/achievement.dart';
import '../../domain/repositories/achievement_repository.dart';

class AchievementViewModel extends ChangeNotifier {
  AchievementViewModel({
    required AchievementRepository achievementRepository,
  }) : _achievementRepository = achievementRepository {
    _achievementRepository.addListener(_notify);
  }

  final AchievementRepository _achievementRepository;

  List<Achievement> get achievements =>
      _achievementRepository.achievements;

  Achievement? get activeBanner =>
      _achievementRepository.activeBannerAchievement;

  void dismissBanner() {
    _achievementRepository.dismissBanner();
    notifyListeners();
  }

  Future<void> load() async {
    await _achievementRepository.load();
  }

  bool isUnlocked(AchievementId id) {
    return _achievementRepository.isUnlocked(id);
  }

  void _notify() {
    notifyListeners();
  }

  @override
  void dispose() {
    _achievementRepository.removeListener(_notify);
    super.dispose();
  }
}
