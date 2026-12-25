import 'package:negocios_jm/core/errors/domain_exception.dart';

enum StockMovementType {
  entrada('entrada', 'Entrada'),
  ajuste('ajuste', 'Ajuste'),
  merma('merma', 'Merma');

  const StockMovementType(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static StockMovementType fromDb(String value) {
    return StockMovementType.values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => StockMovementType.ajuste,
    );
  }
}

class StockMovement {
  const StockMovement({
    required this.id,
    required this.productId,
    required this.type,
    required this.quantityDelta,
    required this.reason,
    required this.createdAt,
  });

  static const int maxReasonLength = 120;

  final int id;
  final int productId;
  final StockMovementType type;
  final int quantityDelta;
  final String? reason;
  final DateTime createdAt;

  static String? validateReason(String? raw) {
    if (raw == null) return null;
    final clean = raw.trim();
    if (clean.isEmpty) return null;
    if (clean.length > maxReasonLength) {
      throw const DomainException(
        'El motivo no puede superar $maxReasonLength caracteres.',
        field: 'reason',
      );
    }
    return clean;
  }

  static int computeSignedDelta({
    required StockMovementType type,
    required int quantity,
  }) {
    if (quantity == 0) {
      throw const DomainException(
        'La cantidad debe ser distinta de 0.',
        field: 'quantity',
      );
    }
    switch (type) {
      case StockMovementType.entrada:
        if (quantity < 0) {
          throw const DomainException(
            'Una entrada debe ser una cantidad positiva.',
            field: 'quantity',
          );
        }
        return quantity;
      case StockMovementType.merma:
        return -quantity.abs();
      case StockMovementType.ajuste:
        return quantity;
    }
  }
}
