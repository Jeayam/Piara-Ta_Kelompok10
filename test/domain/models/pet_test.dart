import 'package:flutter_test/flutter_test.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/pet.dart';

import '../../helpers/fake_repositories.dart';

void main() {
  group('Pet model', () {
    test('melakukan clamping stat pada rentang 0..100', () {
      final low = makePet(hunger: -20, happiness: -1, energy: -50);
      expect(low.hunger, 0);
      expect(low.happiness, 0);
      expect(low.energy, 0);

      final high = makePet(hunger: 150, happiness: 101, energy: 999);
      expect(high.hunger, 100);
      expect(high.happiness, 100);
      expect(high.energy, 100);
    });

    test('batas status Sakit: hunger >= 80 atau happiness <= 10', () {
      expect(makePet(hunger: 80, happiness: 80).status, PetStatus.sakit);
      expect(makePet(hunger: 79, happiness: 80).status, PetStatus.lapar);
      expect(makePet(hunger: 20, happiness: 10).status, PetStatus.sakit);
      expect(makePet(hunger: 20, happiness: 11).status, PetStatus.sehat);
    });

    test('prioritas status: Sakit > Lapar > Lelah > Sehat', () {
      expect(
        makePet(hunger: 80, happiness: 5, energy: 10).status,
        PetStatus.sakit,
      );
      expect(
        makePet(hunger: 50, happiness: 80, energy: 10).status,
        PetStatus.lapar,
      );
      expect(
        makePet(hunger: 49, happiness: 80, energy: 20).status,
        PetStatus.lelah,
      );
      expect(
        makePet(hunger: 49, happiness: 11, energy: 21).status,
        PetStatus.sehat,
      );
    });

    test('tahap pertumbuhan dan reward koin bermain per stage', () {
      final bayi = makePet(age: 23, cp: 50);
      expect(bayi.stage, PetStage.bayi);
      expect(bayi.playCoinReward, 3);

      final remaja = makePet(age: 24, cp: 0);
      expect(remaja.stage, PetStage.remaja);
      expect(remaja.playCoinReward, 5);

      // Age >= 72 tetapi CP < 30 tetap Remaja
      final remajaTua = makePet(age: 72, cp: 29);
      expect(remajaTua.stage, PetStage.remaja);
      expect(remajaTua.playCoinReward, 5);

      final dewasa = makePet(age: 72, cp: 30);
      expect(dewasa.stage, PetStage.dewasa);
      expect(dewasa.playCoinReward, 8);
    });

    test('serialisasi toJson dan fromJson menjaga seluruh field', () {
      final original = makePet(
        id: 'pet_9',
        name: 'Boba',
        species: PetSpecies.rabbit,
        hunger: 45,
        happiness: 75,
        energy: 60,
        age: 30,
        cp: 12,
        sickHours: 3,
        lastVitaminDay: 2,
      );

      final restored = Pet.fromJson(original.toJson());
      expect(restored.id, original.id);
      expect(restored.name, original.name);
      expect(restored.species, PetSpecies.rabbit);
      expect(restored.hunger, 45);
      expect(restored.happiness, 75);
      expect(restored.energy, 60);
      expect(restored.age, 30);
      expect(restored.cp, 12);
      expect(restored.sickHours, 3);
      expect(restored.lastVitaminDay, 2);
    });
  });
}
