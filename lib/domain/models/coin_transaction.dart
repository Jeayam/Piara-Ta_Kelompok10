class CoinTransaction {
  final String id;
  final int hour;
  final int amount;
  final String description;

  const CoinTransaction({
    required this.id,
    required this.hour,
    required this.amount,
    required this.description,
  });

  bool get isIncome => amount > 0;

  String get formattedAmount => amount >= 0 ? '+$amount' : '$amount';

  CoinTransaction copyWith({
    String? id,
    int? hour,
    int? amount,
    String? description,
  }) {
    return CoinTransaction(
      id: id ?? this.id,
      hour: hour ?? this.hour,
      amount: amount ?? this.amount,
      description: description ?? this.description,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'hour': hour,
    'amount': amount,
    'description': description,
  };

  factory CoinTransaction.fromJson(Map<String, dynamic> json) =>
      CoinTransaction(
        id: json['id'] as String,
        hour: json['hour'] as int,
        amount: json['amount'] as int,
        description: json['description'] as String,
      );
}
