import 'package:flutter_test/flutter_test.dart';
import 'package:negocios_jm/core/utils/currency_formatter.dart';

void main() {
  test('formatea montos positivos y negativos con símbolo configurable', () {
    final formatter = CurrencyFormatter(locale: 'en_US');
    expect(formatter.format(48.5, symbol: 'S/'), 'S/ 48.50');
    expect(formatter.format(1250, symbol: '\$'), '\$ 1,250.00');
    expect(formatter.format(-15.25, symbol: 'S/'), '-S/ 15.25');
  });

  test('formatea con locale por defecto es_PE', () {
    final formatter = CurrencyFormatter();
    final result = formatter.format(48.5, symbol: 'S/');
    expect(result, startsWith('S/ '));
    expect(result, contains('48'));
    expect(result, contains('50'));
  });
}
