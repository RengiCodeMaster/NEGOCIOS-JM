import 'package:negocios_jm/core/errors/domain_exception.dart';

/// Configuración local del negocio (entidad pura de dominio).
class BusinessSettings {
  const BusinessSettings({
    required this.businessName,
    required this.currencySymbol,
    required this.defaultLowStockThreshold,
    required this.updatedAt,
  });

  static const int maxBusinessNameLength = 60;
  static const int maxCurrencySymbolLength = 5;

  final String businessName;
  final String currencySymbol;
  final int defaultLowStockThreshold;
  final DateTime updatedAt;

  factory BusinessSettings.defaults({DateTime? now}) {
    return BusinessSettings(
      businessName: 'Mi Negocio',
      currencySymbol: 'S/',
      defaultLowStockThreshold: 5,
      updatedAt: now ?? DateTime.now(),
    );
  }

  /// Valida las reglas de negocio antes de persistir.
  static BusinessSettings validated({
    required String businessName,
    required String currencySymbol,
    required int defaultLowStockThreshold,
    DateTime? updatedAt,
  }) {
    final cleanName = businessName.trim();
    if (cleanName.isEmpty) {
      throw const DomainException(
        'Escribe el nombre de tu negocio.',
        field: 'businessName',
      );
    }
    if (cleanName.length > maxBusinessNameLength) {
      throw const DomainException(
        'El nombre no puede superar $maxBusinessNameLength caracteres.',
        field: 'businessName',
      );
    }

    final cleanCurrency = currencySymbol.trim();
    if (cleanCurrency.isEmpty) {
      throw const DomainException(
        'Indica el símbolo de moneda (ej. S/ o \$).',
        field: 'currencySymbol',
      );
    }
    if (cleanCurrency.length > maxCurrencySymbolLength) {
      throw const DomainException(
        'La moneda no puede superar $maxCurrencySymbolLength caracteres.',
        field: 'currencySymbol',
      );
    }

    if (defaultLowStockThreshold < 0) {
      throw const DomainException(
        'El aviso de stock bajo debe ser 0 o mayor.',
        field: 'defaultLowStockThreshold',
      );
    }

    return BusinessSettings(
      businessName: cleanName,
      currencySymbol: cleanCurrency,
      defaultLowStockThreshold: defaultLowStockThreshold,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }
}
