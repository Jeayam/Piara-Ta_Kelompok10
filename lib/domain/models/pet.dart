import '../constants/game_rules.dart';

enum PetStage { bayi, remaja, dewasa }

enum PetStatus { sehat, lapar, lelah, sakit }

enum PetSpecies {
  cat('Kucing'),
  dog('Anjing'),
  rabbit('Kelinci');

  final String label;
  const PetSpecies(this.label);
}

class Pet {
  final String id;
  final String name;
  final PetSpecies species;
  final int hunger;
  final int happiness;
  final int energy;
  final int age;
  final int cp;
  final int sickHours;
  final int? lastVitaminDay;

  const Pet({
    required this.id,
    required this.name,
    this.species = PetSpecies.cat,
    required int hunger,
    required int happiness,
    required int energy,
    required this.age,
    required this.cp,
    this.sickHours = 0,
    this.lastVitaminDay,
  }) : hunger = hunger < GameRules.minStatValue
           ? GameRules.minStatValue
           : (hunger > GameRules.maxStatValue
                 ? GameRules.maxStatValue
                 : hunger),
       happiness = happiness < GameRules.minStatValue
           ? GameRules.minStatValue
           : (happiness > GameRules.maxStatValue
                 ? GameRules.maxStatValue
                 : happiness),
       energy = energy < GameRules.minStatValue
           ? GameRules.minStatValue
           : (energy > GameRules.maxStatValue
                 ? GameRules.maxStatValue
                 : energy);

  /// Derived getter (NFR-ARS-08): cek prioritas dari atas ke bawah.
  PetStatus get status {
    if (hunger >= GameRules.sickHungerThreshold ||
        happiness <= GameRules.sickHappinessThreshold) {
      return PetStatus.sakit;
    }
    if (hunger >= GameRules.hungryThreshold) {
      return PetStatus.lapar;
    }
    if (energy <= GameRules.tiredEnergyThreshold) {
      return PetStatus.lelah;
    }
    return PetStatus.sehat;
  }

  /// Derived getter (NFR-ARS-08): Bayi < 24, Remaja >= 24, Dewasa >= 72 & CP >= 30.
  PetStage get stage {
    if (age >= GameRules.adultMinAge && cp >= GameRules.adultMinCp) {
      return PetStage.dewasa;
    }
    if (age >= GameRules.teenMinAge) {
      return PetStage.remaja;
    }
    return PetStage.bayi;
  }

  int get playCoinReward => switch (stage) {
    PetStage.bayi => GameRules.playCoinsBaby,
    PetStage.remaja => GameRules.playCoinsTeen,
    PetStage.dewasa => GameRules.playCoinsAdult,
  };

  String get stageLabel => switch (stage) {
    PetStage.bayi => 'Bayi',
    PetStage.remaja => 'Remaja',
    PetStage.dewasa => 'Dewasa',
  };

  String get statusLabel => switch (status) {
    PetStatus.sehat => 'Sehat',
    PetStatus.lapar => 'Lapar',
    PetStatus.lelah => 'Lelah',
    PetStatus.sakit => 'Sakit',
  };

  Pet copyWith({
    String? id,
    String? name,
    PetSpecies? species,
    int? hunger,
    int? happiness,
    int? energy,
    int? age,
    int? cp,
    int? sickHours,
    int? lastVitaminDay,
    bool clearLastVitaminDay = false,
  }) {
    return Pet(
      id: id ?? this.id,
      name: name ?? this.name,
      species: species ?? this.species,
      hunger: hunger ?? this.hunger,
      happiness: happiness ?? this.happiness,
      energy: energy ?? this.energy,
      age: age ?? this.age,
      cp: cp ?? this.cp,
      sickHours: sickHours ?? this.sickHours,
      lastVitaminDay: clearLastVitaminDay
          ? null
          : (lastVitaminDay ?? this.lastVitaminDay),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'species': species.name,
    'hunger': hunger,
    'happiness': happiness,
    'energy': energy,
    'age': age,
    'cp': cp,
    'sickHours': sickHours,
    'lastVitaminDay': lastVitaminDay,
  };

  factory Pet.fromJson(Map<String, dynamic> json) {
    final rawSpecies = json['species'];
    final PetSpecies species;
    if (rawSpecies == null) {
      species = PetSpecies.cat;
    } else if (rawSpecies is String) {
      species = PetSpecies.values.firstWhere(
        (e) => e.name == rawSpecies,
        orElse: () => throw FormatException('Unknown PetSpecies: $rawSpecies'),
      );
    } else {
      throw FormatException('Invalid PetSpecies value: $rawSpecies');
    }

    return Pet(
      id: json['id'] as String,
      name: json['name'] as String,
      species: species,
      hunger: json['hunger'] as int,
      happiness: json['happiness'] as int,
      energy: json['energy'] as int,
      age: json['age'] as int,
      cp: json['cp'] as int,
      sickHours: json['sickHours'] as int? ?? 0,
      lastVitaminDay: json['lastVitaminDay'] as int?,
    );
  }
}
