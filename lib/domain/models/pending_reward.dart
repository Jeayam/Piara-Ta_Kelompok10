import 'expedition_reward_result.dart';

class PendingReward {
  final String id;
  final String petId;
  final String petName;
  final String destinationId;
  final String destinationName;
  final int completedHour;
  final ExpeditionRewardResult? rewardResult;

  const PendingReward({
    required this.id,
    required this.petId,
    required this.petName,
    required this.destinationId,
    required this.destinationName,
    required this.completedHour,
    this.rewardResult,
  });

  PendingReward copyWith({
    String? id,
    String? petId,
    String? petName,
    String? destinationId,
    String? destinationName,
    int? completedHour,
    ExpeditionRewardResult? rewardResult,
    bool clearRewardResult = false,
  }) {
    return PendingReward(
      id: id ?? this.id,
      petId: petId ?? this.petId,
      petName: petName ?? this.petName,
      destinationId: destinationId ?? this.destinationId,
      destinationName: destinationName ?? this.destinationName,
      completedHour: completedHour ?? this.completedHour,
      rewardResult: clearRewardResult
          ? null
          : (rewardResult ?? this.rewardResult),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'petId': petId,
    'petName': petName,
    'destinationId': destinationId,
    'destinationName': destinationName,
    'completedHour': completedHour,
    'rewardResult': rewardResult?.toJson(),
  };

  factory PendingReward.fromJson(Map<String, dynamic> json) {
    final rewardJson = json['rewardResult'];

    return PendingReward(
      id: json['id'] as String,
      petId: json['petId'] as String,
      petName: json['petName'] as String,
      destinationId: json['destinationId'] as String,
      destinationName: json['destinationName'] as String,
      completedHour: json['completedHour'] as int,
      rewardResult: rewardJson == null
          ? null
          : ExpeditionRewardResult.fromJson(
              Map<String, dynamic>.from(rewardJson as Map),
            ),
    );
  }
}
