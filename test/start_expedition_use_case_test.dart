
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:vp_piaraku_kelompok_10/domain/models/expedition_destination.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/expedition_reward_result.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/pending_reward.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/pet.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/running_expedition.dart';

import 'package:vp_piaraku_kelompok_10/domain/repositories/pet_repository.dart';
import 'package:vp_piaraku_kelompok_10/domain/repositories/game_clock_repository.dart';
import 'package:vp_piaraku_kelompok_10/domain/repositories/expedition_repository.dart';

import 'package:vp_piaraku_kelompok_10/domain/use_cases/start_expedition_use_case.dart';

// Fake Pet Repository
class FakePetRepository extends ChangeNotifier implements PetRepository {
  FakePetRepository({required Pet initialPet}) : _pets = [initialPet];

  final List<Pet> _pets;

  @override
  List<Pet> get pets => List.unmodifiable(_pets);

  @override
  String? selectedPetId;

  @override
  Pet? get selectedPet => selectedPetId == null
      ? null
      : getById(selectedPetId!);

  @override
  Pet? getById(String id) {
    for (final pet in _pets) {
      if (pet.id == id) return pet;
    }
    return null;
  }

  @override
  bool isNameTaken(String name) =>
      _pets.any((pet) => pet.name.toLowerCase() == name.toLowerCase());

  @override
  Future<void> updatePet(Pet updatedPet) async {
    final index = _pets.indexWhere((pet) => pet.id == updatedPet.id);

    if (index == -1) {
      throw StateError('Pet tidak ditemukan.');
    }

    _pets[index] = updatedPet;
    notifyListeners();
  }

  @override
  Future<void> selectPet(String petId) async {
    selectedPetId = petId;
    notifyListeners();
  }

  @override
  Future<void> addPet(Pet pet) async {
    _pets.add(pet);
    notifyListeners();
  }

  @override
  Future<void> updateAllPets(List<Pet> updatedPets) async {
    _pets
      ..clear()
      ..addAll(updatedPets);
    notifyListeners();
  }

  @override
  Future<void> removePet(String petId) async {
    _pets.removeWhere((pet) => pet.id == petId);
    notifyListeners();
  }

  @override
  Future<void> load() async {}
}

// Fake Game Clock Repository
class FakeGameClockRepository extends ChangeNotifier
    implements GameClockRepository {
  FakeGameClockRepository({
    this.currentHour = 10,
    this.isGameStarted = true,
  });

  @override
  int currentHour;

  @override
  bool isGameStarted;

  @override
  int get currentDay => (currentHour ~/ 24) + 1;

  @override
  Future<void> startGame() async {
    currentHour = 0;
    isGameStarted = true;
    notifyListeners();
  }

  @override
  Future<void> advanceHourByOne() async {
    currentHour++;
    notifyListeners();
  }

  @override
  Future<void> load() async {}
}

// Fake Expedition Repository
class FakeExpeditionRepository extends ChangeNotifier
    implements ExpeditionRepository {
  FakeExpeditionRepository({
    required this.destinations,
    this.failOnStart = false,
  });

  @override
  List<ExpeditionDestination> destinations;

  @override
  List<RunningExpedition> runningExpeditions = [];

  @override
  List<PendingReward> pendingRewards = [];

  @override
  int claimedRewardsCount = 0;

  final bool failOnStart;

  @override
  bool isPetOnExpedition(String petId) =>
      runningExpeditions.any((item) => item.petId == petId);

  @override
  RunningExpedition? getActiveExpeditionForPet(String petId) {
    for (final expedition in runningExpeditions) {
      if (expedition.petId == petId) return expedition;
    }
    return null;
  }

  @override
  Future<List<ExpeditionDestination>> fetchDestinations() async =>
      destinations;

  @override
  Future<void> startExpedition(RunningExpedition expedition) async {
    if (failOnStart) {
      throw StateError('Gagal menyimpan ekspedisi.');
    }

    runningExpeditions.add(expedition);
    notifyListeners();
  }

  @override
  Future<int> completeFinishedExpeditions(int currentHour) async => 0;

  @override
  Future<ExpeditionRewardResult> requestServerReward(
    String destinationId,
  ) async {
    return ExpeditionRewardResult(
      coins: 10,
      bonusItemId: null,
    );
  }

  @override
  Future<void> removePendingReward(String rewardId) async {
    pendingRewards.removeWhere((item) => item.id == rewardId);
    claimedRewardsCount++;
    notifyListeners();
  }

  @override
  Future<void> load() async {}
}

void main() {
  late FakePetRepository petRepository;
  late FakeGameClockRepository gameClockRepository;
  late FakeExpeditionRepository expeditionRepository;
  late StartExpeditionUseCase useCase;

  final destination = ExpeditionDestination(
    id: 'taman',
    name: 'Taman Kota',
    durationHours: 4,
    minEnergy: 40,
    energyCost: 30,
    minStage: PetStage.remaja,
    minCoins: 10,
    maxCoins: 25,
  );

  Pet createPet({
    int energy = 70,
    int age = 24,
    int cp = 0,
  }) {
    return Pet(
      id: 'pet-1',
      name: 'Mochi',
      species: PetSpecies.cat,
      hunger: 20,
      happiness: 80,
      energy: energy,
      age: age,
      cp: cp,
    );
  }

  void setup({
    Pet? pet,
    bool gameStarted = true,
    bool failOnStart = false,
    int currentHour = 10,
    List<ExpeditionDestination>? destinations,
  }) {
    petRepository = FakePetRepository(
      initialPet: pet ?? createPet(),
    );

    gameClockRepository = FakeGameClockRepository(
      currentHour: currentHour,
      isGameStarted: gameStarted,
    );

    expeditionRepository = FakeExpeditionRepository(
      destinations: destinations ?? [destination],
      failOnStart: failOnStart,
    );

    useCase = StartExpeditionUseCase(
      petRepository: petRepository,
      gameClockRepository: gameClockRepository,
      expeditionRepository: expeditionRepository,
    );
  }

  group('StartExpeditionUseCase', () {
    test('berhasil memulai ekspedisi dengan data waktu yang benar', () async {
      setup(currentHour: 10);

      final result = await useCase(
        petId: 'pet-1',
        destinationId: 'taman',
      );

      expect(result.petId, 'pet-1');
      expect(result.destinationId, 'taman');
      expect(result.startHour, 10);
      expect(result.endHour, 14);

      expect(expeditionRepository.runningExpeditions.length, 1);
    });

    test('mengurangi energi pet sesuai energyCost', () async {
      setup(pet: createPet(energy: 70));

      await useCase(
        petId: 'pet-1',
        destinationId: 'taman',
      );

      expect(petRepository.getById('pet-1')!.energy, 40);
    });

    test('menolak pet dengan energi di bawah minEnergy', () async {
      setup(pet: createPet(energy: 35));

      await expectLater(
        useCase(
          petId: 'pet-1',
          destinationId: 'taman',
        ),
        throwsA(isA<StateError>()),
      );

      expect(petRepository.getById('pet-1')!.energy, 35);
      expect(expeditionRepository.runningExpeditions, isEmpty);
    });

    test('menolak pet yang belum memenuhi stage minimum', () async {
      setup(pet: createPet(energy: 70, age: 0));

      await expectLater(
        useCase(
          petId: 'pet-1',
          destinationId: 'taman',
        ),
        throwsA(isA<StateError>()),
      );

      expect(petRepository.getById('pet-1')!.energy, 70);
      expect(expeditionRepository.runningExpeditions, isEmpty);
    });

    test('menolak ekspedisi jika game belum dimulai', () async {
      setup(gameStarted: false);

      await expectLater(
        useCase(
          petId: 'pet-1',
          destinationId: 'taman',
        ),
        throwsA(isA<StateError>()),
      );

      expect(petRepository.getById('pet-1')!.energy, 70);
      expect(expeditionRepository.runningExpeditions, isEmpty);
    });

    test('mengembalikan energi jika penyimpanan ekspedisi gagal', () async {
      setup(
        pet: createPet(energy: 70),
        failOnStart: true,
      );

      await expectLater(
        useCase(
          petId: 'pet-1',
          destinationId: 'taman',
        ),
        throwsA(isA<StateError>()),
      );

      expect(petRepository.getById('pet-1')!.energy, 70);
      expect(expeditionRepository.runningExpeditions, isEmpty);
    });
  
    test('menolak jika pet tidak ditemukan', () async {
      setup();

      await expectLater(
        useCase(
          petId: 'pet-tidak-ada',
          destinationId: 'taman',
        ),
        throwsA(isA<StateError>()),
      );

      expect(petRepository.pets.length, 1);
      expect(petRepository.getById('pet-1')!.energy, 70);
      expect(expeditionRepository.runningExpeditions, isEmpty);
    });

    test('menolak jika destinasi tidak ditemukan', () async {
      setup(destinations: []);

      await expectLater(
        useCase(
          petId: 'pet-1',
          destinationId: 'destinasi-tidak-ada',
        ),
        throwsA(isA<StateError>()),
      );

      expect(petRepository.getById('pet-1')!.energy, 70);
      expect(expeditionRepository.runningExpeditions, isEmpty);
    });

    test('menolak pet yang sedang menjalani ekspedisi', () async {
      setup();

      expeditionRepository.runningExpeditions.add(
        RunningExpedition(
          id: 'expedition_pet-1_5',
          petId: 'pet-1',
          petName: 'Mochi',
          destinationId: 'taman',
          destinationName: 'Taman Kota',
          startHour: 5,
          endHour: 9,
        ),
      );

      await expectLater(
        useCase(
          petId: 'pet-1',
          destinationId: 'taman',
        ),
        throwsA(isA<StateError>()),
      );

      expect(petRepository.getById('pet-1')!.energy, 70);
      expect(expeditionRepository.runningExpeditions.length, 1);
    });

  });
}
