import 'package:intl/intl.dart';

/// Formateador de moneda offline basado en `intl`.
class CurrencyFormatter {
  CurrencyFormatter({String locale = 'es_PE'})
      : _numberFormat = NumberFormat('#,##0.00', locale);

  final NumberFormat _numberFormat;

  String format(num amount, {required String symbol}) {
    final normalizedSymbol = symbol.trim();
    final isNegative = amount < 0;
    final formatted = _numberFormat.format(amount.abs());
    return isNegative ? '-$normalizedSymbol $formatted' : '$normalizedSymbol $formatted';
  }
}
