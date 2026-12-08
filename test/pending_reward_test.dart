import 'package:flutter_test/flutter_test.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/expedition_reward_result.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/pending_reward.dart';

void main() {
  group('PendingReward serialization', () {
    test('membaca data lama tanpa rewardResult', () {
      final json = {
        'id': 'reward-1',
        'petId': 'pet-1',
        'petName': 'Milo',
        'destinationId': 'taman_kota',
        'destinationName': 'Taman Kota',
        'completedHour': 12,
      };

      final reward = PendingReward.fromJson(json);

      expect(reward.id, 'reward-1');
      expect(reward.petName, 'Milo');
      expect(reward.rewardResult, isNull);
    });

    test('menyimpan dan membaca rewardResult', () {
      final original = PendingReward(
        id: 'reward-2',
        petId: 'pet-1',
        petName: 'Milo',
        destinationId: 'taman_kota',
        destinationName: 'Taman Kota',
        completedHour: 12,
        rewardResult: const ExpeditionRewardResult(
          coins: 20,
          bonusItemId: 'biskuit',
        ),
      );

      final restored = PendingReward.fromJson(original.toJson());

      expect(restored.id, original.id);
      expect(restored.rewardResult?.coins, 20);
      expect(restored.rewardResult?.bonusItemId, 'biskuit');
    });
  });
}
