import 'pet.dart';

class ExpeditionDestination {
  final String id;
  final String name;
  final int durationHours;
  final int minEnergy;
  final int energyCost;
  final PetStage minStage;
  final int minCoins;
  final int maxCoins;

  const ExpeditionDestination({
    required this.id,
    required this.name,
    required this.durationHours,
    required this.minEnergy,
    required this.energyCost,
    required this.minStage,
    required this.minCoins,
    required this.maxCoins,
  });

  ExpeditionDestination copyWith({
    String? id,
    String? name,
    int? durationHours,
    int? minEnergy,
    int? energyCost,
    PetStage? minStage,
    int? minCoins,
    int? maxCoins,
  }) {
    return ExpeditionDestination(
      id: id ?? this.id,
      name: name ?? this.name,
      durationHours: durationHours ?? this.durationHours,
      minEnergy: minEnergy ?? this.minEnergy,
      energyCost: energyCost ?? this.energyCost,
      minStage: minStage ?? this.minStage,
      minCoins: minCoins ?? this.minCoins,
      maxCoins: maxCoins ?? this.maxCoins,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'durationHours': durationHours,
    'minEnergy': minEnergy,
    'energyCost': energyCost,
    'minStage': minStage.name,
    'minCoins': minCoins,
    'maxCoins': maxCoins,
  };

  factory ExpeditionDestination.fromJson(Map<String, dynamic> json) =>
      ExpeditionDestination(
        id: json['id'] as String,
        name: json['name'] as String,
        durationHours: json['durationHours'] as int,
        minEnergy: json['minEnergy'] as int,
        energyCost: json['energyCost'] as int,
        minStage: PetStage.values.firstWhere(
          (e) => e.name == json['minStage'],
          orElse: () => PetStage.bayi,
        ),
        minCoins: json['minCoins'] as int,
        maxCoins: json['maxCoins'] as int,
      );
}
