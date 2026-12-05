class RunningExpedition {
  final String id;
  final String petId;
  final String petName;
  final String destinationId;
  final String destinationName;
  final int startHour;
  final int endHour;

  const RunningExpedition({
    required this.id,
    required this.petId,
    required this.petName,
    required this.destinationId,
    required this.destinationName,
    required this.startHour,
    required this.endHour,
  });

  /// Sisa jam ekspedisi untuk ditampilkan pada ExpeditionScreen (UI-05).
  int remainingHours(int currentHour) {
    final remaining = endHour - currentHour;
    return remaining > 0 ? remaining : 0;
  }

  /// Bernilai true setelah jam simulasi mencapai atau melewati [endHour] (FR-EKS-04).
  bool isFinishedAt(int currentHour) => currentHour >= endHour;

  RunningExpedition copyWith({
    String? id,
    String? petId,
    String? petName,
    String? destinationId,
    String? destinationName,
    int? startHour,
    int? endHour,
  }) {
    return RunningExpedition(
      id: id ?? this.id,
      petId: petId ?? this.petId,
      petName: petName ?? this.petName,
      destinationId: destinationId ?? this.destinationId,
      destinationName: destinationName ?? this.destinationName,
      startHour: startHour ?? this.startHour,
      endHour: endHour ?? this.endHour,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'petId': petId,
    'petName': petName,
    'destinationId': destinationId,
    'destinationName': destinationName,
    'startHour': startHour,
    'endHour': endHour,
  };

  factory RunningExpedition.fromJson(Map<String, dynamic> json) =>
      RunningExpedition(
        id: json['id'] as String,
        petId: json['petId'] as String,
        petName: json['petName'] as String,
        destinationId: json['destinationId'] as String,
        destinationName: json['destinationName'] as String,
        startHour: json['startHour'] as int,
        endHour: json['endHour'] as int,
      );
}
