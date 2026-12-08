import 'package:flutter_test/flutter_test.dart';
import 'package:vp_piaraku_kelompok_10/domain/models/shop_item.dart';

void main() {
  ShopItem createShopItem({
    String id = 'item-1',
    String name = 'Kibble Premium',
    ItemType type = ItemType.food, // sesuaikan nama enum di shop_item.dart
    int basePrice = 50,
    int catalogPrice = 55,
  }) {
    return ShopItem(
      id: id,
      name: name,
      type: type,
      basePrice: basePrice,
      catalogPrice: catalogPrice,
    );
  }

  group('ShopItem - Harga 3 Lapis di Luar Market Day (TW-11)', () {
    test('mengembalikan catalogPrice saat jam di luar rentang 48-71', () {
      final item = createShopItem(basePrice: 50, catalogPrice: 55);

      expect(item.effectivePrice(0), 55);
      expect(item.effectivePrice(47), 55);
      expect(item.effectivePrice(72), 55);
      expect(item.effectivePrice(120), 55);
    });

    test('basePrice tetap terpisah dan tidak ikut berubah oleh fluktuasi catalogPrice', () {
      final item = createShopItem(basePrice: 100, catalogPrice: 90);

      expect(item.basePrice, 100);
      expect(item.catalogPrice, 90);
      expect(item.effectivePrice(10), 90);
    });
  });

  group('ShopItem - Diskon Market Day Jam 48-71 (TW-08)', () {
    test(
      'menerapkan diskon 20% pada batas awal, tengah, dan akhir Market Day',
      () {
        final item = createShopItem(basePrice: 100, catalogPrice: 110);

        // 110 * 80 ~/ 100 = 88
        expect(item.effectivePrice(48), 88);
        expect(item.effectivePrice(60), 88);
        expect(item.effectivePrice(71), 88);
      },
    );

    test('harga berubah dinamis lintas batas jam tanpa reload katalog dan tanpa mutasi field', () {
      final item = createShopItem(basePrice: 50, catalogPrice: 45);

      expect(item.effectivePrice(47), 45);
      expect(item.effectivePrice(48), 36); // 45 * 80 ~/ 100 = 36
      expect(item.effectivePrice(71), 36);
      expect(item.effectivePrice(72), 45);

      expect(item.basePrice, 50);
      expect(item.catalogPrice, 45);
    });
  });

  group('ShopItem - Pembulatan ke Bawah Aritmetika Integer (ADR-7)', () {
    test('membulatkan ke bawah secara presisi untuk kelipatan 5 maupun non-kelipatan 5', () {
      // Kelipatan 5 (hasil exact)
      expect(
        createShopItem(basePrice: 25, catalogPrice: 25).effectivePrice(48),
        20,
      );
      expect(
        createShopItem(basePrice: 50, catalogPrice: 50).effectivePrice(48),
        40,
      );

      // Non-kelipatan 5 (floor)
      expect(
        createShopItem(basePrice: 20, catalogPrice: 19).effectivePrice(48),
        15,
      ); // 15.2 -> 15
      expect(
        createShopItem(basePrice: 25, catalogPrice: 24).effectivePrice(48),
        19,
      ); // 19.2 -> 19
      expect(
        createShopItem(basePrice: 10, catalogPrice: 9).effectivePrice(48),
        7,
      ); // 7.2 -> 7
      expect(
        createShopItem(basePrice: 1, catalogPrice: 1).effectivePrice(48),
        0,
      ); // 0.8 -> 0
    });
  });
}
