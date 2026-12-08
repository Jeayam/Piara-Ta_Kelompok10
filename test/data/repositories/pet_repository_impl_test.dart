import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vp_piaraku_kelompok_10/data/repositories/pet_repository_impl.dart';
import 'package:vp_piaraku_kelompok_10/data/services/storage_service.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/pet.dart';

void main() {
  late StorageService storage;
  late PetRepositoryImpl repository;

  Pet createPet({
    required String id,
    required String name,
    PetSpecies species = PetSpecies.cat,
    int hunger = 20,
    int happiness = 80,
    int energy = 90,
    int age = 0,
    int cp = 0,
    int sickHours = 0,
    int? lastVitaminDay,
  }) {
    return Pet(
      id: id,
      name: name,
      species: species,
      hunger: hunger,
      happiness: happiness,
      energy: energy,
      age: age,
      cp: cp,
      sickHours: sickHours,
      lastVitaminDay: lastVitaminDay,
    );
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    storage = StorageService(prefs);
    repository = PetRepositoryImpl(storage);
  });

  group('PetRepositoryImpl', () {
    test('addPet() menyimpan pet, auto-select pet pertama, dan bertahan saat reload', () async {
      final moci = createPet(id: 'p1', name: 'Moci', species: PetSpecies.cat);
      await repository.addPet(moci);

      expect(repository.pets.length, 1);
      expect(repository.selectedPetId, 'p1');
      expect(repository.selectedPet?.name, 'Moci');

      final reloaded = PetRepositoryImpl(storage);
      await reloaded.load();
      expect(reloaded.pets.length, 1);
      expect(reloaded.selectedPetId, 'p1');
      expect(reloaded.pets.first.species, PetSpecies.cat);
    });

    test('isNameTaken() mengecek secara case-insensitive dan abaikan spasi pinggir', () async {
      await repository.addPet(createPet(id: 'p1', name: 'Moci'));

      expect(repository.isNameTaken('moci'), isTrue);
      expect(repository.isNameTaken('  MOCI  '), isTrue);
      expect(repository.isNameTaken('Bobo'), isFalse);
    });

    test(
      'selectPet() mengganti pet aktif dan melempar error jika id tidak ada',
      () async {
        await repository.addPet(createPet(id: 'p1', name: 'Moci'));
        await repository.addPet(
          createPet(id: 'p2', name: 'Bobo', species: PetSpecies.dog),
        );

        await repository.selectPet('p2');
        expect(repository.selectedPetId, 'p2');
        expect(repository.selectedPet?.name, 'Bobo');

        await expectLater(
          repository.selectPet('tidak-ada'),
          throwsArgumentError,
        );
      },
    );

    test(
      'updatePet() menyimpan perubahan sickHours dan lastVitaminDay',
      () async {
        final moci = createPet(id: 'p1', name: 'Moci');
        await repository.addPet(moci);

        await repository.updatePet(
          moci.copyWith(hunger: 85, sickHours: 3, lastVitaminDay: 2),
        );

        final reloaded = PetRepositoryImpl(storage);
        await reloaded.load();
        final loaded = reloaded.getById('p1')!;
        expect(loaded.hunger, 85);
        expect(loaded.sickHours, 3);
        expect(loaded.lastVitaminDay, 2);
      },
    );

    test(
      'removePet() memindahkan seleksi ke pet tersisa atau null jika habis',
      () async {
        await repository.addPet(createPet(id: 'p1', name: 'Moci'));
        await repository.addPet(createPet(id: 'p2', name: 'Bobo'));

        await repository.removePet('p1');
        expect(repository.pets.length, 1);
        expect(repository.selectedPetId, 'p2');

        await repository.removePet('p2');
        expect(repository.pets, isEmpty);
        expect(repository.selectedPetId, isNull);
        expect(repository.selectedPet, isNull);
      },
    );

    test(
      'load() tetap aman jika JSON korup atau ada 1 entri pet rusak',
      () async {
        // Kasus 1: JSON benar-benar rusak
        await storage.setString(StorageService.keyPets, '{bukan json valid');
        await repository.load();
        expect(repository.pets, isEmpty);
        expect(repository.selectedPetId, isNull);

        // Kasus 2: 1 entri valid + 1 entri species tidak dikenal
        await storage.setString(
          StorageService.keyPets,
          '['
          '{"id":"p1","name":"Moci","species":"cat","hunger":10,"happiness":90,"energy":80,"age":5,"cp":2,"sickHours":0,"lastVitaminDay":null},'
          '{"id":"p2","name":"Rusak","species":"dragon","hunger":10,"happiness":90,"energy":80,"age":5,"cp":2}'
          ']',
        );
        await repository.load();
        expect(repository.pets.length, 1);
        expect(repository.pets.first.id, 'p1');
        expect(repository.selectedPetId, 'p1');
      },
    );
  });
}
