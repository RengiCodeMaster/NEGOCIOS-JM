import 'package:negocios_jm/core/errors/domain_exception.dart';

enum CashMovementType {
  gasto('gasto', 'Gasto'),
  ingresoExtra('ingreso_extra', 'Ingreso extra');

  const CashMovementType(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static CashMovementType fromDb(String value) {
    return CashMovementType.values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => CashMovementType.gasto,
    );
  }
}

abstract final class FinanceCategories {
  static const List<String> expenseDefaults = [
    'Insumos',
    'Envases',
    'Transporte',
    'Servicios',
    'Otros',
  ];

  static const List<String> incomeDefaults = [
    'Encargo',
    'Propina',
    'Otros',
  ];
}

class CashMovement {
  const CashMovement({
    required this.id,
    required this.type,
    required this.category,
    required this.amount,
    required this.note,
    required this.occurredAt,
    required this.createdAt,
  });

  static const int maxCategoryLength = 40;
  static const int maxNoteLength = 120;

  final int id;
  final CashMovementType type;
  final String category;
  final double amount;
  final String? note;
  final DateTime occurredAt;
  final DateTime createdAt;

  static CashMovement validateDraft({
    int id = 0,
    required CashMovementType type,
    required String category,
    required double amount,
    String? note,
    DateTime? occurredAt,
    DateTime? createdAt,
  }) {
    final cleanCategory = category.trim();
    if (cleanCategory.isEmpty) {
      throw const DomainException(
        'Elige o escribe una categoría.',
        field: 'category',
      );
    }
    if (cleanCategory.length > maxCategoryLength) {
      throw const DomainException(
        'La categoría no puede superar $maxCategoryLength caracteres.',
        field: 'category',
      );
    }
    if (amount <= 0 || amount.isNaN || amount.isInfinite) {
      throw const DomainException(
        'El monto debe ser mayor a 0.',
        field: 'amount',
      );
    }
    final trimmedNote = note?.trim() ?? '';
    if (trimmedNote.length > maxNoteLength) {
      throw const DomainException(
        'La nota no puede superar $maxNoteLength caracteres.',
        field: 'note',
      );
    }
    final now = createdAt ?? DateTime.now();
    return CashMovement(
      id: id,
      type: type,
      category: cleanCategory,
      amount: double.parse(amount.toStringAsFixed(2)),
      note: trimmedNote.isEmpty ? null : trimmedNote,
      occurredAt: occurredAt ?? now,
      createdAt: now,
    );
  }
}

class CategoryExpenseBreakdown {
  const CategoryExpenseBreakdown({
    required this.category,
    required this.total,
    required this.percentage,
  });

  final String category;
  final double total;
  final double percentage;

  static List<CategoryExpenseBreakdown> compute(List<CashMovement> movements) {
    final expenses =
        movements.where((m) => m.type == CashMovementType.gasto).toList();
    if (expenses.isEmpty) return const [];

    final byCategory = <String, double>{};
    double grandTotal = 0;
    for (final m in expenses) {
      byCategory[m.category] = (byCategory[m.category] ?? 0) + m.amount;
      grandTotal += m.amount;
    }

    final result = byCategory.entries
        .map(
          (e) => CategoryExpenseBreakdown(
            category: e.key,
            total: double.parse(e.value.toStringAsFixed(2)),
            percentage: grandTotal > 0 ? (e.value / grandTotal) * 100 : 0,
          ),
        )
        .toList()
      ..sort((a, b) => b.total.compareTo(a.total));
    return result;
  }
}
