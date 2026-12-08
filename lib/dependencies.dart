
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/repositories/achievement_repository_impl.dart';
import 'data/repositories/expedition_repository_impl.dart';
import 'data/repositories/game_clock_repository_impl.dart';
import 'data/repositories/inventory_repository_impl.dart';
import 'data/repositories/pet_repository_impl.dart';
import 'data/repositories/shop_repository_impl.dart';
import 'data/repositories/wallet_repository_impl.dart';

import 'data/services/storage_service.dart';
import 'data/services/shop_service.dart';
import 'data/services/expedition_service.dart';

import 'domain/repositories/achievement_repository.dart';
import 'domain/repositories/expedition_repository.dart';
import 'domain/repositories/game_clock_repository.dart';
import 'domain/repositories/inventory_repository.dart';
import 'domain/repositories/pet_repository.dart';
import 'domain/repositories/shop_repository.dart';
import 'domain/repositories/wallet_repository.dart';

import 'domain/use_cases/achievement_tracker.dart';
import 'domain/use_cases/adopt_pet_use_case.dart';
import 'domain/use_cases/advance_time_use_case.dart';
import 'domain/use_cases/feed_pet_use_case.dart';
import 'domain/use_cases/play_pet_use_case.dart';
import 'domain/use_cases/buy_item_use_case.dart';
import 'domain/use_cases/sell_item_use_case.dart';
import 'domain/use_cases/start_expedition_use_case.dart';
import 'domain/use_cases/claim_reward_use_case.dart';

import 'ui/onboarding/onboarding_view_model.dart';
import 'ui/pets/pet_view_model.dart';
import 'ui/shop/shop_view_model.dart';
import 'ui/wallet/wallet_view_model.dart';
import 'ui/expeditions/expedition_view_model.dart';
import 'ui/achievements/achievement_view_model.dart';
import 'ui/shared/navigation/main_shell_view_model.dart';

class AppDependencies {
  AppDependencies._({
    required this.storage,
    required this.petRepository,
    required this.clockRepository,
    required this.inventoryRepository,
    required this.walletRepository,
    required this.shopRepository,
    required this.expeditionRepository,
    required this.achievementRepository,
    required this.onboardingViewModel,
    required this.petsViewModel,
    required this.shopViewModel,
    required this.walletViewModel,
    required this.expeditionViewModel,
    required this.achievementViewModel,
    required this.mainShellViewModel,
  });

  final StorageService storage;

  final PetRepository petRepository;
  final GameClockRepository clockRepository;
  final InventoryRepository inventoryRepository;
  final WalletRepository walletRepository;
  final ShopRepository shopRepository;
  final ExpeditionRepository expeditionRepository;
  final AchievementRepository achievementRepository;

  final OnboardingViewModel onboardingViewModel;
  final PetsViewModel petsViewModel;
  final ShopViewModel shopViewModel;
  final WalletViewModel walletViewModel;
  final ExpeditionViewModel expeditionViewModel;
  final AchievementViewModel achievementViewModel;
  final MainShellViewModel mainShellViewModel;

  static Future<AppDependencies> create() async {
    // 1. Initialize local storage.
    final preferences = await SharedPreferences.getInstance();
    final storage = StorageService(preferences);

    // 2. Initialize services.
    final shopService = ShopService();
    final expeditionService = ExpeditionService();

    // 3. Initialize repository implementations.
    final petRepository = PetRepositoryImpl(storage);
    final clockRepository = GameClockRepositoryImpl(storage);
    final inventoryRepository = InventoryRepositoryImpl(storage);
    final walletRepository = WalletRepositoryImpl(storage);

    final shopRepository = ShopRepositoryImpl(shopService);

    final expeditionRepository = ExpeditionRepositoryImpl(
      storageService: storage,
      expeditionService: expeditionService,
    );

    final achievementRepository = AchievementRepositoryImpl(
      storageService: storage,
    );

    // 4. Initialize domain use cases.
    final achievementTracker = AchievementTracker(
      achievementRepository: achievementRepository,
      walletRepository: walletRepository,
    );

    final adoptPetUseCase = AdoptPetUseCase(
      petRepo: petRepository,
      walletRepo: walletRepository,
      clockRepo: clockRepository,
      achievementTracker: achievementTracker,
    );

    final advanceTimeUseCase = AdvanceTimeUseCase(
      clockRepo: clockRepository,
      petRepo: petRepository,
      expeditionRepo: expeditionRepository,
      walletRepo: walletRepository,
      achievementTracker: achievementTracker,
    );

    final feedPetUseCase = FeedPetUseCase(
      petRepo: petRepository,
      inventoryRepo: inventoryRepository,
      expeditionRepo: expeditionRepository,
      clockRepo: clockRepository,
      walletRepo: walletRepository,
      achievementTracker: achievementTracker,
    );

    final playPetUseCase = PlayPetUseCase(
      petRepo: petRepository,
      inventoryRepo: inventoryRepository,
      expeditionRepo: expeditionRepository,
      clockRepo: clockRepository,
      walletRepo: walletRepository,
      achievementTracker: achievementTracker,
    );

    final buyItemUseCase = BuyItemUseCase(
      shopRepo: shopRepository,
      walletRepo: walletRepository,
      inventoryRepo: inventoryRepository,
      clockRepo: clockRepository,
      achievementTracker: achievementTracker,
    );

    final sellItemUseCase = SellItemUseCase(
      inventoryRepo: inventoryRepository,
      walletRepo: walletRepository,
      clockRepo: clockRepository,
      achievementTracker: achievementTracker,
    );

    final startExpeditionUseCase = StartExpeditionUseCase(
      petRepository: petRepository,
      gameClockRepository: clockRepository,
      expeditionRepository: expeditionRepository,
    );

    final claimRewardUseCase = ClaimRewardUseCase(
      expeditionRepository: expeditionRepository,
      walletRepository: walletRepository,
      inventoryRepository: inventoryRepository,
      shopRepository: shopRepository,
      achievementTracker: achievementTracker,
    );

    // 5. Load saved data before showing the application.
    await Future.wait([
      petRepository.load(),
      clockRepository.load(),
      inventoryRepository.load(),
      walletRepository.load(),
      expeditionRepository.load(),
      achievementRepository.load(),
    ]);

    // 6. Initialize presentation ViewModels.
    final onboardingViewModel = OnboardingViewModel(
      adoptPetUseCase: adoptPetUseCase,
      petRepo: petRepository,
      clockRepo: clockRepository,
    );

    final petsViewModel = PetsViewModel(
      petRepo: petRepository,
      clockRepo: clockRepository,
      walletRepo: walletRepository,
      inventoryRepo: inventoryRepository,
      expeditionRepo: expeditionRepository,
      achievementRepo: achievementRepository,
      feedPetUseCase: feedPetUseCase,
      playPetUseCase: playPetUseCase,
      adoptPetUseCase: adoptPetUseCase,
      advanceTimeUseCase: advanceTimeUseCase,
    );

    final shopViewModel = ShopViewModel(
      shopRepo: shopRepository,
      inventoryRepo: inventoryRepository,
      clockRepo: clockRepository,
      buyItemUseCase: buyItemUseCase,
      sellItemUseCase: sellItemUseCase,
    );

    final walletViewModel = WalletViewModel(
      walletRepo: walletRepository,
      clockRepo: clockRepository,
    );

    final expeditionViewModel = ExpeditionViewModel(
      expeditionRepository: expeditionRepository,
      petRepository: petRepository,
      gameClockRepository: clockRepository,
      startExpeditionUseCase: startExpeditionUseCase,
      claimRewardUseCase: claimRewardUseCase,
      shopRepository: shopRepository,
    );

    final achievementViewModel = AchievementViewModel(
      achievementRepository: achievementRepository,
    );

    final mainShellViewModel = MainShellViewModel(
      walletRepo: walletRepository,
      clockRepo: clockRepository,
      achievementRepo: achievementRepository,
      advanceTimeUseCase: advanceTimeUseCase,
    );

    return AppDependencies._(
      storage: storage,
      petRepository: petRepository,
      clockRepository: clockRepository,
      inventoryRepository: inventoryRepository,
      walletRepository: walletRepository,
      shopRepository: shopRepository,
      expeditionRepository: expeditionRepository,
      achievementRepository: achievementRepository,
      onboardingViewModel: onboardingViewModel,
      petsViewModel: petsViewModel,
      shopViewModel: shopViewModel,
      walletViewModel: walletViewModel,
      expeditionViewModel: expeditionViewModel,
      achievementViewModel: achievementViewModel,
      mainShellViewModel: mainShellViewModel,
    );
  }

  // 7. Register dependencies with Provider.
  List<SingleChildWidget> get providers => [
    Provider<AppDependencies>.value(value: this),

    ListenableProvider<PetRepository>.value(value: petRepository),
    ListenableProvider<GameClockRepository>.value(value: clockRepository),
    ListenableProvider<InventoryRepository>.value(value: inventoryRepository),
    ListenableProvider<WalletRepository>.value(value: walletRepository),
    ListenableProvider<ShopRepository>.value(value: shopRepository),
    ListenableProvider<ExpeditionRepository>.value(value: expeditionRepository),
    ListenableProvider<AchievementRepository>.value(value: achievementRepository),

    ChangeNotifierProvider<OnboardingViewModel>.value(
      value: onboardingViewModel,
    ),
    ChangeNotifierProvider<PetsViewModel>.value(
      value: petsViewModel,
    ),
    ChangeNotifierProvider<ShopViewModel>.value(
      value: shopViewModel,
    ),
    ChangeNotifierProvider<WalletViewModel>.value(
      value: walletViewModel,
    ),
    ChangeNotifierProvider<ExpeditionViewModel>.value(
      value: expeditionViewModel,
    ),
    ChangeNotifierProvider<AchievementViewModel>.value(
      value: achievementViewModel,
    ),
    ChangeNotifierProvider<MainShellViewModel>.value(
      value: mainShellViewModel,
    ),
  ];
}

