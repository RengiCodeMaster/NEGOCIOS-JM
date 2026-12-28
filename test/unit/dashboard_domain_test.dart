import 'package:flutter_test/flutter_test.dart';
import 'package:negocios_jm/features/dashboard/domain/dashboard_summary.dart';

void main() {
  test('separa exactamente ganancia neta, dinero en caja y por cobrar (CA-01)',
      () {
    // Venta contado: total=10, costo=4 -> margen=6, pagado=10
    // Venta fiada:   total=10, costo=4 -> margen=6, pagado=2, deuda=8
    // Abono:         3
    // Ingreso extra: 5
    // Gasto:         6
    final summary = DashboardSummary.calculate(
      grossSales: 20,
      salesProfit: 12,
      salesPaidInPeriod: 12,
      debtPaymentsInPeriod: 3,
      extraIncomeInPeriod: 5,
      expensesInPeriod: 6,
      totalDebtChargedAllTime: 8,
      totalDebtPaidAllTime: 3,
      dailyPoints: const [],
      topProducts: const [],
      lowStockAlerts: const [],
    );

    expect(summary.netProfit, 11.0); // 12 + 5 - 6
    expect(summary.cashInHand, 14.0); // 12 + 3 + 5 - 6
    expect(summary.pendingDebts, 5.0); // 8 - 3
  });

  test('no devuelve deuda pendiente negativa', () {
    final summary = DashboardSummary.calculate(
      grossSales: 0,
      salesProfit: 0,
      salesPaidInPeriod: 0,
      debtPaymentsInPeriod: 0,
      extraIncomeInPeriod: 0,
      expensesInPeriod: 0,
      totalDebtChargedAllTime: 5,
      totalDebtPaidAllTime: 6,
      dailyPoints: const [],
      topProducts: const [],
      lowStockAlerts: const [],
    );
    expect(summary.pendingDebts, 0.0);
  });
}
