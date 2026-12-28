enum DashboardPeriod {
  hoy('Hoy'),
  semana('Semana'),
  mes('Mes');

  const DashboardPeriod(this.label);

  final String label;

  DateTime startDate(DateTime reference) {
    final today = DateTime(reference.year, reference.month, reference.day);
    return switch (this) {
      DashboardPeriod.hoy => today,
      DashboardPeriod.semana => today.subtract(const Duration(days: 6)),
      DashboardPeriod.mes => DateTime(reference.year, reference.month),
    };
  }
}

class DailyCashPoint {
  const DailyCashPoint({
    required this.label,
    required this.income,
    required this.expense,
  });

  final String label;
  final double income;
  final double expense;
}

class TopProductProfit {
  const TopProductProfit({
    required this.productId,
    required this.productName,
    required this.quantitySold,
    required this.profit,
  });

  final int productId;
  final String productName;
  final int quantitySold;
  final double profit;
}

class LowStockAlert {
  const LowStockAlert({
    required this.productId,
    required this.productName,
    required this.unitLabel,
    required this.stockQuantity,
    required this.threshold,
  });

  final int productId;
  final String productName;
  final String unitLabel;
  final int stockQuantity;
  final int threshold;
}

class DashboardSummary {
  const DashboardSummary({
    required this.grossSales,
    required this.salesProfit,
    required this.extraIncome,
    required this.expenses,
    required this.netProfit,
    required this.cashInHand,
    required this.pendingDebts,
    required this.dailyPoints,
    required this.topProducts,
    required this.lowStockAlerts,
  });

  final double grossSales;
  final double salesProfit;
  final double extraIncome;
  final double expenses;
  final double netProfit;
  final double cashInHand;
  final double pendingDebts;
  final List<DailyCashPoint> dailyPoints;
  final List<TopProductProfit> topProducts;
  final List<LowStockAlert> lowStockAlerts;

  static double _round2(double v) => double.parse(v.toStringAsFixed(2));

  /// Cálculo financiero puro verificable en aislamiento (CA-01).
  static DashboardSummary calculate({
    required double grossSales,
    required double salesProfit,
    required double salesPaidInPeriod,
    required double debtPaymentsInPeriod,
    required double extraIncomeInPeriod,
    required double expensesInPeriod,
    required double totalDebtChargedAllTime,
    required double totalDebtPaidAllTime,
    required List<DailyCashPoint> dailyPoints,
    required List<TopProductProfit> topProducts,
    required List<LowStockAlert> lowStockAlerts,
  }) {
    final netProfit = salesProfit + extraIncomeInPeriod - expensesInPeriod;
    final cashInHand = salesPaidInPeriod +
        debtPaymentsInPeriod +
        extraIncomeInPeriod -
        expensesInPeriod;
    final rawPending = totalDebtChargedAllTime - totalDebtPaidAllTime;
    final pendingDebts = rawPending < 0.0001 ? 0.0 : rawPending;

    return DashboardSummary(
      grossSales: _round2(grossSales),
      salesProfit: _round2(salesProfit),
      extraIncome: _round2(extraIncomeInPeriod),
      expenses: _round2(expensesInPeriod),
      netProfit: _round2(netProfit),
      cashInHand: _round2(cashInHand),
      pendingDebts: _round2(pendingDebts),
      dailyPoints: dailyPoints,
      topProducts: topProducts,
      lowStockAlerts: lowStockAlerts,
    );
  }
}
