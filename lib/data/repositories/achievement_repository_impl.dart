import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../domain/models/achievement.dart';
import '../../domain/repositories/achievement_repository.dart';
import '../services/storage_service.dart';

class AchievementRepositoryImpl extends ChangeNotifier
    implements AchievementRepository {
  AchievementRepositoryImpl({required this._storageService});

  final StorageService _storageService;

  List<Achievement> _achievements = Achievement.defaultList();
  Achievement? _activeBannerAchievement;

  @override
  List<Achievement> get achievements => List.unmodifiable(_achievements);

  @override
  Achievement? get activeBannerAchievement => _activeBannerAchievement;

  @override
  bool isUnlocked(AchievementId id) {
    return _achievements.any(
      (achievement) => achievement.id == id && achievement.isUnlocked,
    );
  }

  @override
  Future<Achievement?> unlock({
    required AchievementId id,
    required int currentHour,
  }) async {
    final index = _achievements.indexWhere(
      (achievement) => achievement.id == id,
    );

    if (index == -1 || _achievements[index].isUnlocked) {
      return null;
    }

    final unlockedAchievement = _achievements[index].copyWith(
      isUnlocked: true,
      unlockedHour: currentHour,
    );

    final updatedAchievements = [..._achievements];
    updatedAchievements[index] = unlockedAchievement;

    final json = jsonEncode(
      updatedAchievements.map((item) => item.toJson()).toList(),
    );

    final isSaved = await _storageService.setString(
      StorageService.keyAchievements,
      json,
    );

    if (!isSaved) {
      return null;
    }

    _achievements = updatedAchievements;
    _activeBannerAchievement = unlockedAchievement;

    notifyListeners();

    return unlockedAchievement;
  }

  @override
  void dismissBanner() {
    if (_activeBannerAchievement == null) {
      return;
    }

    _activeBannerAchievement = null;
    notifyListeners();
  }

  @override
  Future<void> load() async {
    final savedJson = _storageService.getString(StorageService.keyAchievements);

    if (savedJson == null) {
      _achievements = Achievement.defaultList();
      await _saveAchievements();
    } else {
      try {
        final decoded = jsonDecode(savedJson) as List<dynamic>;

        final savedAchievements = decoded.map((item) {
          return Achievement.fromJson(Map<String, dynamic>.from(item as Map));
        }).toList();

        final savedById = {
          for (final achievement in savedAchievements)
            achievement.id: achievement,
        };

        _achievements = Achievement.defaultList().map((defaultItem) {
          final savedItem = savedById[defaultItem.id];

          if (savedItem == null) {
            return defaultItem;
          }

          return defaultItem.copyWith(
            isUnlocked: savedItem.isUnlocked,
            unlockedHour: savedItem.unlockedHour,
          );
        }).toList();
      } catch (error) {
        _achievements = Achievement.defaultList();
        await _saveAchievements();
      }
    }

    _activeBannerAchievement = null;

    notifyListeners();
  }

  Future<void> _saveAchievements() async {
    final json = jsonEncode(
      _achievements.map((item) => item.toJson()).toList(),
    );

    await _storageService.setString(StorageService.keyAchievements, json);
  }
}
