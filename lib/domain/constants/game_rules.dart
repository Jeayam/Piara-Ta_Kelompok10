class GameRules {
  GameRules._();

  // Initial Game State dari Section 3.3 Modul A
  static const int initialCoins = 100;
  static const int initialHour = 0;
  static const int initialBiskuitCount = 2;
  static const int initialHunger = 20;
  static const int initialHappiness = 80;
  static const int initialEnergy = 80;
  static const int initialAge = 0;
  static const int initialCarePoints = 0;
  static const int minStatValue = 0;
  static const int maxStatValue = 100;

  // Aturan Pet FR-PET-01, FR-PET-07
  static const int maxPets = 3;
  static const int minPetNameLength = 1;
  static const int maxPetNameLength = 12;
  static const int adoptCostCoins = 150;

  // Pet Thresholds Section 3.3
  static const int sickHungerThreshold = 80; // Hunger >= 80
  static const int sickHappinessThreshold = 10; // Happiness <= 10
  static const int lowHappinessThreshold = 25;
  static const int hungryThreshold = 50; // Hunger >= 50
  static const int tiredEnergyThreshold = 20; // Energy <= 20
  static const int runawaySickHours = 24; // FR-PET-09

  // Growth Stage  (Section 3.3) ---
  static const int teenMinAge =
      24; // Age >= 24 dipakai juga untuk baby yang age < 24
  static const int adultMinAge = 72; // Age >= 72
  static const int adultMinCp = 30; // CP >= 30
  static const int playCoinsBaby = 3;
  static const int playCoinsTeen = 5;
  static const int playCoinsAdult = 8;

  //Time & Allowance (FR-WKT-01 s.d. FR-WKT-04) ---
  static const int hoursPerDay = 24;
  static const int dailyAllowanceCoins = 20;
  static const int sleepDurationHours = 3;
  static const int sleepRejectEnergyThreshold =
      90; // Energy >= 90 ditolak (FR-PET-04)
  static const int skipDurationHours = 1; // FR-WKT-01 skip 1 jam

  // Efek per jam saat di rumah (FR-WKT-03)
  static const int homeHungerPerHour = 10;
  static const int homeHappinessPerHour = -5;
  static const int homeEnergyPerHour = -5;

  // Efek per jam saat tidur (FR-WKT-03)
  static const int sleepEnergyPerHour = 20;
  static const int sleepHungerPerHour = 5;

  // Efek per jam saat ekspedisi (FR-WKT-03)
  static const int expeditionHungerPerHour = 5;
  static const int agePerHour = 1;

  // --- Pet Actions (FR-PET-03) ---
  static const int playHappinessBase = 15;
  static const int playHappinessWithBall = 25;
  static const int playEnergyCost = 10;
  static const int playHungerGain = 5;
  static const int playMinEnergy = 15; // Energy < 15 ditolak Terlalu lelah
  static const int playCpGain = 1;

  // Efek item (FR-PET-06 & Section 3.4)
  static const int foodRejectHungerThreshold =
      10; // Hunger < 10 ditolak masih kenyang
  static const int feedCpGain = 1;
  static const int biskuitHungerDelta = -15;
  static const int ikanBakarHungerDelta = -35;
  static const int obatHungerDelta = -30;
  static const int obatHappinessDelta = 30;
  static const int vitaminEnergyDelta = 40;

  //  Shop, Inventory & Wallet (Section 3.4 & SVC-01)
  static const int maxInventoryCapacity = 10; // FR-TKO-02
  static const int minBuyQuantity = 1; // FR-TKO-03
  static const int maxBuyQuantity = 5; // FR-TKO-03
  static const int maxBallOwned = 1; // FR-TKO-03
  static const int recentTransactionsLimit = 20; // FR-TKO-05
  static const int sellPriceDivisor = 2; // 50% dibulatkan ke bawah FR-TKO-04
  static const int fullBagCompensationDivisor = 2;

  static const String biskuitItemId = 'biskuit';
  static const String ikanItemId = 'ikan';
  static const String obatItemId = 'obat';
  static const String vitaminItemId = 'vitamin';
  static const String ballItemId = 'bola';

  static const int biskuitBasePrice = 10;
  static const int ikanBasePrice = 25;
  static const int obatBasePrice = 40;
  static const int vitaminBasePrice = 35;
  static const int ballBasePrice = 30;

  //Achievements (Section 3.5)
  static const int achievementSahabatPertamaReward = 10;
  static const int achievementDokterHewanReward = 15;
  static const int achievementPenjelajahTarget = 3;
  static const int achievementPenjelajahReward = 30;
  static const int achievementKeluargaBesarTarget = 3;
  static const int achievementKeluargaBesarReward = 50;
  static const int achievementTumbuhDewasaReward = 40;
  static const int achievementJuraganBalanceTarget = 300;
  static const int achievementJuraganReward = 20;

  // Group Twist (Appendix A)
  // TW-08: Market Day (Hari ke-3: Jam 48 s.d. 71, diskon 20% dibulatkan ke bawah)
  static const int marketDayStartHour = 48;
  static const int marketDayEndHour = 71;
  static const int marketDayPriceMultiplierPercent = 80;

  static bool isMarketDay(int currentHour) =>
      currentHour >= marketDayStartHour && currentHour <= marketDayEndHour;

  // TW-11: Floating Prices (±10% setiap reload katalog, dibulatkan)
  static const double floatingPriceMinFactor = 0.90;
  static const double floatingPriceMaxFactor = 1.10;
}
