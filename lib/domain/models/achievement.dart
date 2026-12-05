import '../constants/game_rules.dart';

enum AchievementId {
  sahabatPertama,
  dokterHewan,
  penjelajah,
  keluargaBesar,
  tumbuhDewasa,
  juragan,
}

class Achievement {
  final AchievementId id;
  final String title;
  final String description;
  final int rewardCoins;
  final bool isUnlocked;
  final int? unlockedHour;

  const Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.rewardCoins,
    this.isUnlocked = false,
    this.unlockedHour,
  });

  /// Deskripsi transaksi koin saat pencapaian terbuka (FR-PCP-01).
  String get transactionDescription => 'Pencapaian: $title';

  Achievement copyWith({
    AchievementId? id,
    String? title,
    String? description,
    int? rewardCoins,
    bool? isUnlocked,
    int? unlockedHour,
    bool clearUnlockedHour = false,
  }) {
    return Achievement(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      rewardCoins: rewardCoins ?? this.rewardCoins,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      unlockedHour: clearUnlockedHour
          ? null
          : (unlockedHour ?? this.unlockedHour),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id.name,
    'title': title,
    'description': description,
    'rewardCoins': rewardCoins,
    'isUnlocked': isUnlocked,
    'unlockedHour': unlockedHour,
  };

  factory Achievement.fromJson(Map<String, dynamic> json) => Achievement(
    id: AchievementId.values.firstWhere((e) => e.name == json['id']),
    title: json['title'] as String,
    description: json['description'] as String,
    rewardCoins: json['rewardCoins'] as int,
    isUnlocked: json['isUnlocked'] as bool? ?? false,
    unlockedHour: json['unlockedHour'] as int?,
  );

  /// Daftar 6 pencapaian awal dalam kondisi terkunci (Section 3.5 & UI-06).
  static List<Achievement> defaultList() => const [
    Achievement(
      id: AchievementId.sahabatPertama,
      title: 'Sahabat Pertama',
      description: 'Berhasil memberi makan peliharaan untuk pertama kali.',
      rewardCoins: GameRules.achievementSahabatPertamaReward,
    ),
    Achievement(
      id: AchievementId.dokterHewan,
      title: 'Dokter Hewan',
      description:
          'Memberi Obat pada peliharaan Sakit hingga tidak lagi Sakit.',
      rewardCoins: GameRules.achievementDokterHewanReward,
    ),
    Achievement(
      id: AchievementId.penjelajah,
      title: 'Penjelajah',
      description: 'Berhasil mengklaim total 3 hadiah ekspedisi.',
      rewardCoins: GameRules.achievementPenjelajahReward,
    ),
    Achievement(
      id: AchievementId.keluargaBesar,
      title: 'Keluarga Besar',
      description: 'Memiliki 3 peliharaan secara bersamaan.',
      rewardCoins: GameRules.achievementKeluargaBesarReward,
    ),
    Achievement(
      id: AchievementId.tumbuhDewasa,
      title: 'Tumbuh Dewasa',
      description: 'Peliharaan mencapai tahap Dewasa untuk pertama kali.',
      rewardCoins: GameRules.achievementTumbuhDewasaReward,
    ),
    Achievement(
      id: AchievementId.juragan,
      title: 'Juragan',
      description: 'Memiliki saldo koin minimal 300.',
      rewardCoins: GameRules.achievementJuraganReward,
    ),
  ];
}
