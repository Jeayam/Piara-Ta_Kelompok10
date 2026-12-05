import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  final SharedPreferences _prefs;

  StorageService(this._prefs);

  // Daftar key penyimpanan terpusat agar tidak bentrok antar-modul (NFR-DAT-01)
  static const String keyPets = 'piaraku_pets';
  static const String keySelectedPetId = 'piaraku_selected_pet_id';
  static const String keyCurrentHour = 'piaraku_current_hour';
  static const String keyIsGameStarted = 'piaraku_is_game_started';
  static const String keyInventory = 'piaraku_inventory';
  static const String keyWalletBalance = 'piaraku_wallet_balance';
  static const String keyWalletTransactions = 'piaraku_wallet_transactions';
  static const String keyRunningExpeditions = 'piaraku_running_expeditions';
  static const String keyPendingRewards = 'piaraku_pending_rewards';
  static const String keyClaimedRewardsCount = 'piaraku_claimed_rewards_count';
  static const String keyAchievements = 'piaraku_achievements';

  String? getString(String key) => _prefs.getString(key);

  Future<bool> setString(String key, String value) =>
      _prefs.setString(key, value);

  int? getInt(String key) => _prefs.getInt(key);

  Future<bool> setInt(String key, int value) => _prefs.setInt(key, value);

  bool? getBool(String key) => _prefs.getBool(key);

  Future<bool> setBool(String key, bool value) => _prefs.setBool(key, value);

  Future<bool> remove(String key) => _prefs.remove(key);

  static const List<String> allKeys = [
    keyPets,
    keySelectedPetId,
    keyCurrentHour,
    keyIsGameStarted,
    keyInventory,
    keyWalletBalance,
    keyWalletTransactions,
    keyRunningExpeditions,
    keyPendingRewards,
    keyClaimedRewardsCount,
    keyAchievements,
  ];

  Future<bool> clearAll() async {
    var allRemoved = true;
    for (final key in allKeys) {
      final removed = await _prefs.remove(key);
      if (!removed) allRemoved = false;
    }
    return allRemoved;
  }
}
