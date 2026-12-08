import 'dart:math';

class ExpeditionService {
  ExpeditionService({this.failureRate = 0.1, Random? random})
    : _random = random ?? Random();

  final double failureRate;
  final Random _random;

  static const List<Map<String, Object>> _destinations = [
    {
      'id': 'taman',
      'name': 'Taman Kota',
      'hours': 4,
      'minEnergy': 40,
      'energyCost': 30,
      'minStage': 'remaja',
      'coinMin': 10,
      'coinMax': 25,
    },
    {
      'id': 'hutan',
      'name': 'Hutan Bambu',
      'hours': 8,
      'minEnergy': 60,
      'energyCost': 50,
      'minStage': 'dewasa',
      'coinMin': 30,
      'coinMax': 60,
    },
  ];

  Future<List<Map<String, dynamic>>> fetchDestinations() async {
    await Future.delayed(const Duration(seconds: 1));

    if (_random.nextDouble() < failureRate) {
      throw Exception('expedition_unavailable');
    }

    return _destinations;
  }

  Future<Map<String, dynamic>> claimReward(String destinationId) async {
    await Future.delayed(const Duration(seconds: 1));

    if (_random.nextDouble() < failureRate) {
      throw Exception('reward_failed');
    }

    final destination = _destinations.firstWhere(
      (item) => item['id'] == destinationId,
    );

    final minCoins = destination['coinMin'] as int;
    final maxCoins = destination['coinMax'] as int;

    final coins = minCoins + _random.nextInt(maxCoins - minCoins + 1);

    final roll = _random.nextDouble();

    String? item;

    if (destinationId == 'taman' && roll < 0.30) {
      item = 'biskuit';
    }

    if (destinationId == 'hutan') {
      item = roll < 0.10 ? 'obat' : (roll < 0.50 ? 'ikan' : null);
    }

    return {'coins': coins, 'item': item};
  }
}
