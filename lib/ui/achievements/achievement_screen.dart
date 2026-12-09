import 'package:flutter/material.dart';

import '../../domain/models/achievement.dart';
import 'achievement_view_model.dart';

class AchievementScreen extends StatefulWidget {
  final AchievementViewModel viewModel;

  const AchievementScreen({
    super.key,
    required this.viewModel,
  });

  @override
  State<AchievementScreen> createState() => _AchievementScreenState();
}

class _AchievementScreenState extends State<AchievementScreen> {
  @override
  void initState() {
    super.initState();
    widget.viewModel.load();
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;

    return ListenableBuilder(
      listenable: vm,
      builder: (context, child) {
        final achievements = vm.achievements;
        final unlockedCount = achievements
            .where((achievement) => achievement.isUnlocked)
            .length;

        return Scaffold(
          body: RefreshIndicator(
            onRefresh: vm.load,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text(
                  'Pencapaian Saya',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Selesaikan berbagai tantangan bersama peliharaanmu!',
                  style: TextStyle(color: Colors.grey.shade700),
                ),
                const SizedBox(height: 20),

                Card(
                  color: Colors.amber.shade50,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.emoji_events,
                          size: 42,
                          color: Colors.amber,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '$unlockedCount / ${achievements.length}',
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Text('Pencapaian berhasil dibuka'),
                        const SizedBox(height: 12),
                        LinearProgressIndicator(
                          value: achievements.isEmpty
                              ? 0
                              : unlockedCount / achievements.length,
                          minHeight: 9,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),
                const Text(
                  'Daftar Pencapaian',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),

                ...achievements.map((achievement) {
                  return _achievementCard(achievement);
                }),

                const SizedBox(height: 30),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _achievementCard(Achievement achievement) {
    final unlocked = achievement.isUnlocked;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 25,
              backgroundColor: unlocked
                  ? Colors.amber.shade100
                  : Colors.grey.shade200,
              child: Icon(
                _achievementIcon(achievement.id),
                size: 27,
                color: unlocked ? Colors.amber.shade800 : Colors.grey,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    achievement.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    achievement.description,
                    style: TextStyle(color: Colors.grey.shade700),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(
                        Icons.monetization_on,
                        color: Colors.amber,
                        size: 18,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Hadiah ${achievement.rewardCoins} koin',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  if (unlocked && achievement.unlockedHour != null) ...[
                    const SizedBox(height: 5),
                    Text(
                      'Terbuka pada Jam ${achievement.unlockedHour}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.green.shade700,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 6),
            Icon(
              unlocked ? Icons.check_circle : Icons.lock,
              color: unlocked ? Colors.green : Colors.grey,
            ),
          ],
        ),
      ),
    );
  }

  IconData _achievementIcon(AchievementId id) {
    switch (id) {
      case AchievementId.sahabatPertama:
        return Icons.favorite;
      case AchievementId.dokterHewan:
        return Icons.medical_services;
      case AchievementId.penjelajah:
        return Icons.explore;
      case AchievementId.keluargaBesar:
        return Icons.groups;
      case AchievementId.tumbuhDewasa:
        return Icons.trending_up;
      case AchievementId.juragan:
        return Icons.monetization_on;
    }
  }
}
