import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:vp_piaraku_kelompok_10/data/services/expedition_service.dart';

class FixedRandom implements Random {
  FixedRandom({
    List<double>? doubles,
    List<int>? integers,
  }) : _doubles = List.of(doubles ?? []),
       _integers = List.of(integers ?? []);

  final List<double> _doubles;
  final List<int> _integers;

  @override
  double nextDouble() {
    return _doubles.removeAt(0);
  }

  @override
  int nextInt(int max) {
    return _integers.removeAt(0) % max;
  }

  @override
  bool nextBool() {
    return false;
  }
}

void main() {
  group('ExpeditionService', () {
    test('fetchDestinations mengembalikan dua destinasi', () async {
      final service = ExpeditionService(
        failureRate: 0,
        random: FixedRandom(doubles: [0.5]),
      );

      final destinations = await service.fetchDestinations();

      expect(destinations.length, 2);
      expect(destinations[0]['id'], 'taman');
      expect(destinations[1]['id'], 'hutan');
    });

    test('fetchDestinations gagal ketika layanan tidak tersedia', () async {
      final service = ExpeditionService(
        failureRate: 1,
        random: FixedRandom(doubles: [0.5]),
      );

      expect(
        () => service.fetchDestinations(),
        throwsA(
          predicate(
            (error) => error.toString().contains('expedition_unavailable'),
          ),
        ),
      );
    });

    test('claimReward menghasilkan koin dalam rentang Taman Kota', () async {
      final service = ExpeditionService(
        failureRate: 0,
        random: FixedRandom(
          doubles: [0.5, 0.8],
          integers: [0],
        ),
      );

      final reward = await service.claimReward('taman');

      expect(reward['coins'], 10);
      expect(reward['item'], isNull);
    });

    test('claimReward memberikan hadiah barang sesuai destinasi', () async {
      final service = ExpeditionService(
        failureRate: 0,
        random: FixedRandom(
          doubles: [
            0.5, 0.2, // Taman Kota: biskuit
            0.5, 0.05, // Hutan Bambu: obat
            0.5, 0.3, // Hutan Bambu: ikan
            0.5, 0.7, // Hutan Bambu: tanpa barang
          ],
          integers: [0, 0, 0, 0],
        ),
      );

      final biscuitReward = await service.claimReward('taman');
      final medicineReward = await service.claimReward('hutan');
      final fishReward = await service.claimReward('hutan');
      final emptyReward = await service.claimReward('hutan');

      expect(biscuitReward['item'], 'biskuit');
      expect(medicineReward['item'], 'obat');
      expect(fishReward['item'], 'ikan');
      expect(emptyReward['item'], isNull);
    });

    test('claimReward gagal ketika layanan hadiah tidak tersedia', () async {
      final service = ExpeditionService(
        failureRate: 1,
        random: FixedRandom(doubles: [0.5]),
      );

      expect(
        () => service.claimReward('taman'),
        throwsA(
          predicate(
            (error) => error.toString().contains('reward_failed'),
          ),
        ),
      );
    });
  });
}
