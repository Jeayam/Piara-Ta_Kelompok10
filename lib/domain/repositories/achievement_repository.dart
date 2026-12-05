import 'package:flutter/foundation.dart';

import '../models/achievement.dart';

abstract class AchievementRepository implements Listenable {
  /// Daftar seluruh 6 pencapaian beserta status terkunci/terbuka dan jam terbukanya (UI-06).
  List<Achievement> get achievements;

  /// Pencapaian terbaru yang sedang ditampilkan pada banner lintas-layar (UI-07, FR-PCP-03).
  Achievement? get activeBannerAchievement;

  /// Mengecek apakah pencapaian [id] sudah pernah dibuka (FR-PCP-01).
  bool isUnlocked(AchievementId id);

  /// Membuka pencapaian [id] pada [currentHour] jika belum terbuka; mengembalikan null jika sudah terbuka.
  Future<Achievement?> unlock({
    required AchievementId id,
    required int currentHour,
  });

  /// Menutup banner notifikasi pencapaian setelah selesai ditampilkan (UI-07).
  void dismissBanner();

  /// Memuat state 6 pencapaian dari StorageService saat aplikasi dibuka (NFR-DAT-01).
  Future<void> load();
}
