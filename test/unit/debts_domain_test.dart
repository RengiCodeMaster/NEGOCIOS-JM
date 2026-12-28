import 'package:flutter_test/flutter_test.dart';
import 'package:negocios_jm/core/errors/domain_exception.dart';
import 'package:negocios_jm/features/debts/domain/debt.dart';

void main() {
  group('Deudas dominio (positivas y negativas)', () {
    test('valida nombre y teléfono del cliente', () {
      final (name, phone) = DebtCustomer.validate(
        name: '  Carlos Pérez  ',
        phone: ' 999888777 ',
      );
      expect(name, 'Carlos Pérez');
      expect(phone, '999888777');

      expect(
        () => DebtCustomer.validate(name: '   '),
        throwsA(isA<DomainException>().having((e) => e.field, 'field', 'name')),
      );
      expect(
        () => DebtCustomer.validate(name: 'A' * 61),
        throwsA(isA<DomainException>().having((e) => e.field, 'field', 'name')),
      );
      expect(
        () => DebtCustomer.validate(name: 'Carlos', phone: '9' * 21),
        throwsA(isA<DomainException>().having((e) => e.field, 'field', 'phone')),
      );
    });

    test('rechaza abono 0, negativo o mayor al saldo pendiente', () {
      expect(
        () => DebtPayment.validatePayment(amount: 0, pendingBalance: 6),
        throwsA(
          isA<DomainException>().having((e) => e.field, 'field', 'amount'),
        ),
      );
      expect(
        () => DebtPayment.validatePayment(amount: -2, pendingBalance: 6),
        throwsA(
          isA<DomainException>().having((e) => e.field, 'field', 'amount'),
        ),
      );
      expect(
        () => DebtPayment.validatePayment(amount: 6.01, pendingBalance: 6),
        throwsA(
          isA<DomainException>().having((e) => e.field, 'field', 'amount'),
        ),
      );
    });

    test('calcula saldo pendiente exacto', () {
      final summary = CustomerDebtSummary(
        customer: DebtCustomer(
          id: 1,
          name: 'Carlos',
          phone: null,
          isActive: true,
          createdAt: DateTime(2026),
        ),
        totalCharged: 10,
        totalPaid: 4,
      );
      expect(summary.pendingBalance, 6);
      expect(summary.hasPendingDebt, isTrue);
    });
  });
}
