class ExpeditionRewardResult {
  final int coins;
  final String? bonusItemId;

  const ExpeditionRewardResult({required this.coins, this.bonusItemId});

  bool get hasBonusItem => bonusItemId != null;

  ExpeditionRewardResult copyWith({
    int? coins,
    String? bonusItemId,
    bool clearBonusItem = false,
  }) {
    return ExpeditionRewardResult(
      coins: coins ?? this.coins,
      bonusItemId: clearBonusItem ? null : (bonusItemId ?? this.bonusItemId),
    );
  }
}
