import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:negocios_jm/core/widgets/income_expense_bar_chart.dart';
import 'package:negocios_jm/core/widgets/stock_level_meter.dart';
import 'package:negocios_jm/core/widgets/top_products_bar_list.dart';
import 'package:negocios_jm/features/dashboard/domain/dashboard_repository.dart';
import 'package:negocios_jm/features/dashboard/domain/dashboard_summary.dart';
import 'package:negocios_jm/features/dashboard/presentation/dashboard_providers.dart';
import 'package:negocios_jm/features/dashboard/presentation/dashboard_screen.dart';
import 'package:negocios_jm/features/settings/domain/business_settings.dart';
import 'package:negocios_jm/features/settings/domain/settings_repository.dart';
import 'package:negocios_jm/features/settings/presentation/settings_providers.dart';

class _FakeSettingsRepo implements SettingsRepository {
  final _s = BusinessSettings.defaults(now: DateTime(2026));

  @override
  Future<BusinessSettings> getSettings() async => _s;

  @override
  Future<void> saveSettings(BusinessSettings settings) async {}

  @override
  Stream<BusinessSettings> watchSettings() => Stream.value(_s);
}

class _FakeDashboardRepo implements DashboardRepository {
  _FakeDashboardRepo(this._summary);

  final DashboardSummary _summary;

  @override
  Future<DashboardSummary> getSummary(
    DashboardPeriod period, {
    DateTime? now,
  }) async =>
      _summary;

  @override
  Stream<DashboardSummary> watchSummary(
    DashboardPeriod period, {
    DateTime? now,
  }) =>
      Stream.value(_summary);
}

void main() {
  const sampleSummary = DashboardSummary(
    grossSales: 80,
    salesProfit: 40,
    extraIncome: 10,
    expenses: 15,
    netProfit: 35,
    cashInHand: 55,
    pendingDebts: 20,
    dailyPoints: [
      DailyCashPoint(label: 'L', income: 20, expense: 5),
      DailyCashPoint(label: 'M', income: 15, expense: 10),
    ],
    topProducts: [
      TopProductProfit(
        productId: 1,
        productName: 'Chupete fresa',
        quantitySold: 20,
        profit: 25,
      ),
    ],
    lowStockAlerts: [
      LowStockAlert(
        productId: 1,
        productName: 'Gelatina fresa',
        unitLabel: 'vaso',
        stockQuantity: 3,
        threshold: 5,
      ),
    ],
  );

  testWidgets(
      'renderiza pantalla maestra con gráficos y alertas en móvil y tablet',
      (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1.0;

    for (final viewport in const [Size(400, 1400), Size(900, 1400)]) {
      tester.view.physicalSize = viewport;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            settingsRepositoryProvider.overrideWithValue(_FakeSettingsRepo()),
            dashboardRepositoryProvider
                .overrideWithValue(_FakeDashboardRepo(sampleSummary)),
          ],
          child: const MaterialApp(
            home: Scaffold(body: DashboardScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(IncomeExpenseBarChart), findsOneWidget);
      expect(find.byType(TopProductsBarList), findsOneWidget);
      expect(find.byType(StockLevelMeter), findsOneWidget);
      expect(find.text('Chupete fresa'), findsOneWidget);
      expect(find.text('Gelatina fresa'), findsOneWidget);
    }
  });
}
