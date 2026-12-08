import 'dart:math';

class ShopService {
  ShopService({this.failureRate = 0.1, Random? random})
    : _random = random ?? Random();
  final double failureRate;
  final Random _random;

  Future<List<Map<String, dynamic>>> fetchCatalog() async {
    await Future.delayed(const Duration(seconds: 1));

    if (_random.nextDouble() < failureRate) throw Exception('shop_unavailable');

    return [
      {
        'id': 'biskuit',
        'name': 'Biskuit',
        'price': 10,
        'type': 'food',
        'hunger': 15,
      },
      {
        'id': 'ikan',
        'name': 'Ikan Bakar',
        'price': 25,
        'type': 'food',
        'hunger': 35,
      },
      {'id': 'obat', 'name': 'Obat', 'price': 40, 'type': 'medicine'},
      {'id': 'vitamin', 'name': 'Vitamin', 'price': 35, 'type': 'supplement'},
      {'id': 'bola', 'name': 'Bola', 'price': 30, 'type': 'toy'},
    ];
  }

  Future<void> purchase(String itemId, int quantity) async {
    await Future.delayed(const Duration(seconds: 1));
    if (_random.nextDouble() < failureRate) throw Exception('shop_busy');
  }
}
