import 'package:flutter_test/flutter_test.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/pet.dart';

void main() {
  Pet createPet({
    String id = 'pet-1',
    String name = 'Mochi',
    PetSpecies species = PetSpecies.cat,
    int hunger = 20,
    int happiness = 80,
    int energy = 70,
    int age = 0,
    int cp = 0,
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
    );
  }

  group('Pet - Clamping Stat 0-100 (ADR-4)', () {
    test('konstruktor melakukan clamp nilai stat di bawah 0 menjadi 0', () {
      final pet = createPet(
        hunger: -15,
        happiness: -1,
        energy: -999,
      );

      expect(pet.hunger, 0);
      expect(pet.happiness, 0);
      expect(pet.energy, 0);
    });

    test('konstruktor melakukan clamp nilai stat di atas 100 menjadi 100', () {
      final pet = createPet(
        hunger: 101,
        happiness: 150,
        energy: 999,
      );

      expect(pet.hunger, 100);
      expect(pet.happiness, 100);
      expect(pet.energy, 100);
    });

    test('konstruktor mempertahankan nilai batas valid 0 dan 100', () {
      final pet = createPet(
        hunger: 0,
        happiness: 100,
        energy: 50,
      );

      expect(pet.hunger, 0);
      expect(pet.happiness, 100);
      expect(pet.energy, 50);
    });

    test('copyWith tetap menjaga invariant clamping 0-100', () {
      final pet = createPet();

      final updated = pet.copyWith(
        hunger: 140,
        happiness: -20,
        energy: 105,
      );

      expect(updated.hunger, 100);
      expect(updated.happiness, 0);
      expect(updated.energy, 100);
    });

    test('fromJson melakukan clamp jika data save memiliki stat di luar 0-100', () {
      final json = createPet().toJson()
        ..['hunger'] = 120
        ..['happiness'] = -5
        ..['energy'] = 250;

      final pet = Pet.fromJson(json);

      expect(pet.hunger, 100);
      expect(pet.happiness, 0);
      expect(pet.energy, 100);
    });
  });

  group('Pet - Validasi Deserialisasi fromJson (ADR-4)', () {
    test('berhasil deserialisasi species yang valid', () {
      final original = createPet(species: PetSpecies.values.last);
      final restored = Pet.fromJson(original.toJson());

      expect(restored.species, original.species);
    });

    test('fallback ke PetSpecies.cat saat key species bernilai null (save lama)', () {
      final json = createPet().toJson()..['species'] = null;

      final restored = Pet.fromJson(json);

      expect(restored.species, PetSpecies.cat);
    });

    test('fallback ke PetSpecies.cat saat key species tidak ada (save lama)', () {
      final json = createPet().toJson()..remove('species');

      final restored = Pet.fromJson(json);

      expect(restored.species, PetSpecies.cat);
    });

    test('melempar FormatException saat species berisi string tidak dikenal', () {
      final json = createPet().toJson()..['species'] = 'dragon';

      expect(
        () => Pet.fromJson(json),
        throwsA(isA<FormatException>()),
      );
    });

    test('melempar FormatException saat species bertipe data invalid', () {
      final json = createPet().toJson()..['species'] = 123;

      expect(
        () => Pet.fromJson(json),
        throwsA(isA<FormatException>()),
      );
    });
  });
}