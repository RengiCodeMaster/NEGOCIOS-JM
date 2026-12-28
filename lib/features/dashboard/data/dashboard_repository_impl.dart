import 'dart:async';

import 'package:drift/drift.dart';
import 'package:negocios_jm/core/database/app_database.dart';
import 'package:negocios_jm/features/dashboard/domain/dashboard_repository.dart';
import 'package:negocios_jm/features/dashboard/domain/dashboard_summary.dart';

class DashboardRepositoryImpl implements DashboardRepository {
  const DashboardRepositoryImpl(this._db);

  final AppDatabase _db;

  static const _weekdayLabels = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

  @override
  Stream<DashboardSummary> watchSummary(
    DashboardPeriod period, {
    DateTime? now,
  }) {
    final controller = StreamController<DashboardSummary>();

    Future<void> emit() async {
      if (controller.isClosed) return;
      try {
        final summary = await getSummary(period, now: now);
        if (!controller.isClosed) controller.add(summary);
      } catch (error, stack) {
        if (!controller.isClosed) controller.addError(error, stack);
      }
    }

    final subs = [
      _db.select(_db.saleEntries).watch().listen((_) => emit()),
      _db.select(_db.debtPaymentEntries).watch().listen((_) => emit()),
      _db.select(_db.cashMovementEntries).watch().listen((_) => emit()),
      _db.select(_db.productEntries).watch().listen((_) => emit()),
      _db.select(_db.businessSettingsEntries).watch().listen((_) => emit()),
    ];

    controller.onCancel = () async {
      for (final sub in subs) {
        await sub.cancel();
      }
    };

    return controller.stream;
  }

  @override
  Future<DashboardSummary> getSummary(
    DashboardPeriod period, {
    DateTime? now,
  }) async {
    final reference = now ?? DateTime.now();
    final start = period.startDate(reference);

    final settingsRow = await (_db.select(_db.businessSettingsEntries)
          ..where((t) => t.id.equals(1)))
        .getSingleOrNull();
    final defaultThreshold = settingsRow?.defaultLowStockThreshold ?? 5;

    final allSales = await _db.select(_db.saleEntries).get();
    final allPayments = await _db.select(_db.debtPaymentEntries).get();
    final allMovements = await _db.select(_db.cashMovementEntries).get();
    final activeProducts = await (_db.select(_db.productEntries)
          ..where((t) => t.isActive.equals(true)))
        .get();

    final periodSales =
        allSales.where((s) => !s.createdAt.isBefore(start)).toList();
    final periodSaleIds = periodSales.map((s) => s.id).toSet();
    final periodPayments =
        allPayments.where((p) => !p.createdAt.isBefore(start)).toList();
    final periodMovements =
        allMovements.where((m) => !m.occurredAt.isBefore(start)).toList();

    final periodItems = periodSaleIds.isEmpty
        ? const <SaleItemEntry>[]
        : await (_db.select(_db.saleItemEntries)
              ..where((t) => t.saleId.isIn(periodSaleIds)))
            .get();

    double grossSales = 0;
    double salesProfit = 0;
    final productTotals = <int, ({String name, int qty, double profit})>{};

    for (final item in periodItems) {
      grossSales += item.subtotal;
      final profit = (item.salePriceAtSale - item.unitCostAtSale) * item.quantity;
      salesProfit += profit;
      final prev = productTotals[item.productId];
      productTotals[item.productId] = (
        name: item.productName,
        qty: (prev?.qty ?? 0) + item.quantity,
        profit: (prev?.profit ?? 0) + profit,
      );
    }

    final topProducts = productTotals.entries
        .map(
          (e) => TopProductProfit(
            productId: e.key,
            productName: e.value.name,
            quantitySold: e.value.qty,
            profit: double.parse(e.value.profit.toStringAsFixed(2)),
          ),
        )
        .toList()
      ..sort((a, b) => b.profit.compareTo(a.profit));

    final salesPaidInPeriod =
        periodSales.fold<double>(0, (sum, s) => sum + s.paidAmount);
    final debtPaymentsInPeriod =
        periodPayments.fold<double>(0, (sum, p) => sum + p.amount);
    final extraIncomeInPeriod = periodMovements
        .where((m) => m.type == 'ingreso_extra')
        .fold<double>(0, (sum, m) => sum + m.amount);
    final expensesInPeriod = periodMovements
        .where((m) => m.type == 'gasto')
        .fold<double>(0, (sum, m) => sum + m.amount);

    final totalDebtChargedAllTime =
        allSales.fold<double>(0, (sum, s) => sum + s.debtAmount);
    final totalDebtPaidAllTime =
        allPayments.fold<double>(0, (sum, p) => sum + p.amount);

    final dailyPoints = _buildDailyPoints(
      reference: reference,
      sales: allSales,
      payments: allPayments,
      movements: allMovements,
    );

    final lowStockAlerts = activeProducts
        .where(
          (p) => p.stockQuantity <= (p.lowStockThreshold ?? defaultThreshold),
        )
        .map(
          (p) => LowStockAlert(
            productId: p.id,
            productName: p.name,
            unitLabel: p.unitLabel,
            stockQuantity: p.stockQuantity,
            threshold: p.lowStockThreshold ?? defaultThreshold,
          ),
        )
        .toList()
      ..sort((a, b) => a.stockQuantity.compareTo(b.stockQuantity));

    return DashboardSummary.calculate(
      grossSales: grossSales,
      salesProfit: salesProfit,
      salesPaidInPeriod: salesPaidInPeriod,
      debtPaymentsInPeriod: debtPaymentsInPeriod,
      extraIncomeInPeriod: extraIncomeInPeriod,
      expensesInPeriod: expensesInPeriod,
      totalDebtChargedAllTime: totalDebtChargedAllTime,
      totalDebtPaidAllTime: totalDebtPaidAllTime,
      dailyPoints: dailyPoints,
      topProducts: topProducts.take(5).toList(),
      lowStockAlerts: lowStockAlerts,
    );
  }

  List<DailyCashPoint> _buildDailyPoints({
    required DateTime reference,
    required List<SaleEntry> sales,
    required List<DebtPaymentEntry> payments,
    required List<CashMovementEntry> movements,
  }) {
    final today = DateTime(reference.year, reference.month, reference.day);
    final points = <DailyCashPoint>[];

    for (var offset = 6; offset >= 0; offset--) {
      final dayStart = today.subtract(Duration(days: offset));
      final dayEnd = dayStart.add(const Duration(days: 1));

      bool inDay(DateTime dt) => !dt.isBefore(dayStart) && dt.isBefore(dayEnd);

      final saleIncome = sales
          .where((s) => inDay(s.createdAt))
          .fold<double>(0, (sum, s) => sum + s.paidAmount);
      final paymentIncome = payments
          .where((p) => inDay(p.createdAt))
          .fold<double>(0, (sum, p) => sum + p.amount);
      final extraIncome = movements
          .where((m) => m.type == 'ingreso_extra' && inDay(m.occurredAt))
          .fold<double>(0, (sum, m) => sum + m.amount);
      final expense = movements
          .where((m) => m.type == 'gasto' && inDay(m.occurredAt))
          .fold<double>(0, (sum, m) => sum + m.amount);

      points.add(
        DailyCashPoint(
          label: _weekdayLabels[dayStart.weekday - 1],
          income: double.parse(
            (saleIncome + paymentIncome + extraIncome).toStringAsFixed(2),
          ),
          expense: double.parse(expense.toStringAsFixed(2)),
        ),
      );
    }

    return points;
  }
}
