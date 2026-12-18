import 'package:flutter_test/flutter_test.dart';
import 'package:vendo/features/products/domain/catalog_models.dart';

void main() {
  test('parseMxnToCents y formatCentsMxn operan en centavos exactos', () {
    expect(parseMxnToCents('156'), 15600);
    expect(parseMxnToCents('156.5'), 15650);
    expect(parseMxnToCents('28.05'), 2805);
    expect(parseMxnToCents('-10'), isNull);
    expect(formatCentsMxn(15600), contains('156.00'));
  });

  test('parseScaledQuantity y formatScaledQuantity soportan pieza y kg', () {
    expect(parseScaledQuantity('50', 1), 50);
    expect(parseScaledQuantity('1.25', 1000), 1250);
    expect(formatScaledQuantity(50, 1, 'bulto'), '50 bulto');
    expect(formatScaledQuantity(1250, 1000, 'kg'), '1.250 kg');
  });

  test('normalización conserva ceros en código de barras y mayúsculas en SKU',
      () {
    expect(normalizeSku(' mz-100 '), 'MZ-100');
    expect(normalizeBarcode(' 00750105530001 '), '00750105530001');
    expect(normalizeBarcode('   '), isNull);
  });

  test('generateRandomSkuFromName genera SKU corto dependiente del nombre', () {
    final skuCafe = generateRandomSkuFromName('Café Bienestar');
    final skuChicle = generateRandomSkuFromName('Chicle');
    final skuCoca = generateRandomSkuFromName('Coca Cola Light');

    expect(skuCafe, matches(RegExp(r'^CAB-\d{6}$')));
    expect(skuChicle, matches(RegExp(r'^CHI-\d{6}$')));
    expect(skuCoca, matches(RegExp(r'^CCL-\d{6}$')));
    expect(skuCafe.length, 10);
    expect(skuCafe, isNot(generateRandomSkuFromName('Café Bienestar')));
  });
}
