import 'package:flutter_test/flutter_test.dart';
import 'package:negocios_jm/core/errors/domain_exception.dart';
import 'package:negocios_jm/features/finance/domain/cash_movement.dart';

void main() {
  group('Finanzas dominio', () {
    test('calcula desglose de gastos en porcentajes sin mezclar ingresos extra',
        () {
      final movements = [
        CashMovement.validateDraft(
          id: 1,
          type: CashMovementType.gasto,
          category: 'Insumos',
          amount: 25,
        ),
        CashMovement.validateDraft(
          id: 2,
          type: CashMovementType.gasto,
          category: 'Envases',
          amount: 25,
        ),
        CashMovement.validateDraft(
          id: 3,
          type: CashMovementType.ingresoExtra,
          category: 'Encargo',
          amount: 100,
        ),
      ];

      final breakdown = CategoryExpenseBreakdown.compute(movements);
      expect(breakdown, hasLength(2));
      expect(breakdown[0].percentage, closeTo(50, 0.01));
      expect(breakdown[1].percentage, closeTo(50, 0.01));
    });

    test('rechaza monto <= 0, categoría vacía o nota > 120 caracteres', () {
      expect(
        () => CashMovement.validateDraft(
          type: CashMovementType.gasto,
          category: 'Insumos',
          amount: 0,
        ),
        throwsA(isA<DomainException>().having((e) => e.field, 'field', 'amount')),
      );
      expect(
        () => CashMovement.validateDraft(
          type: CashMovementType.gasto,
          category: '   ',
          amount: 10,
        ),
        throwsA(
          isA<DomainException>().having((e) => e.field, 'field', 'category'),
        ),
      );
      expect(
        () => CashMovement.validateDraft(
          type: CashMovementType.gasto,
          category: 'Insumos',
          amount: 10,
          note: 'A' * 121,
        ),
        throwsA(isA<DomainException>().having((e) => e.field, 'field', 'note')),
      );
    });
  });
}
