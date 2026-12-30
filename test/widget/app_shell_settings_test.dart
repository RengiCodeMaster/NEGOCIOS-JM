import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:negocios_jm/app/app.dart';
import 'package:negocios_jm/features/catalog/domain/catalog_repository.dart';
import 'package:negocios_jm/features/catalog/domain/category.dart';
import 'package:negocios_jm/features/catalog/domain/product.dart';
import 'package:negocios_jm/features/catalog/domain/stock_movement.dart';
import 'package:negocios_jm/features/catalog/presentation/catalog_providers.dart';
import 'package:negocios_jm/features/dashboard/domain/dashboard_repository.dart';
import 'package:negocios_jm/features/dashboard/domain/dashboard_summary.dart';
import 'package:negocios_jm/features/dashboard/presentation/dashboard_providers.dart';
import 'package:negocios_jm/features/debts/domain/debt.dart';
import 'package:negocios_jm/features/debts/domain/debts_repository.dart';
import 'package:negocios_jm/features/debts/presentation/debts_providers.dart';
import 'package:negocios_jm/features/finance/domain/cash_movement.dart';
import 'package:negocios_jm/features/finance/domain/finance_repository.dart';
import 'package:negocios_jm/features/finance/presentation/finance_providers.dart';
import 'package:negocios_jm/features/settings/domain/business_settings.dart';
import 'package:negocios_jm/features/settings/domain/settings_repository.dart';
import 'package:negocios_jm/features/settings/presentation/settings_providers.dart';
import 'package:negocios_jm/features/settings/presentation/settings_screen.dart';

class _EmptyCatalogRepository implements CatalogRepository {
  @override
  Future<void> adjustStock({
    required int productId,
    required StockMovementType type,
    required int signedDelta,
    String? reason,
    DateTime? now,
  }) async {}

  @override
  Future<void> archiveProduct(int productId) async {}

  @override
  Future<Category> createCategory({required String name, DateTime? now}) =>
      throw UnimplementedError();

  @override
  Future<Product> createProduct(Product draft) => throw UnimplementedError();

  @override
  Future<List<Category>> getCategories() async => const [];

  @override
  Future<List<StockMovement>> getMovementsForProduct(int productId) async =>
      const [];

  @override
  Future<Product?> getProductById(int id) async => null;

  @override
  Future<Category> updateCategory({required int id, required String name}) =>
      throw UnimplementedError();

  @override
  Future<Product> updateProduct(Product product) => throw UnimplementedError();

  @override
  Stream<List<Product>> watchActiveProducts() => Stream.value(const []);

  @override
  Stream<List<Category>> watchCategories() => Stream.value(const []);

  @override
  Stream<List<StockMovement>> watchMovementsForProduct(int productId) =>
      Stream.value(const []);
}

class _EmptyDebtsRepository implements DebtsRepository {
  @override
  Future<void> archiveCustomer(int customerId) async {}

  @override
  Future<List<CustomerDebtSummary>> getActiveCustomerSummaries() async =>
      const [];

  @override
  Future<List<CustomerDebtSaleEntry>> getCreditSalesForCustomer(
    int customerId,
  ) async =>
      const [];

  @override
  Future<CustomerDebtSummary?> getCustomerSummary(int customerId) async => null;

  @override
  Future<List<DebtPayment>> getPaymentsForCustomer(int customerId) async =>
      const [];

  @override
  Future<DebtPayment> registerPayment({
    required int customerId,
    required double amount,
    required String paymentMethod,
    String? note,
    DateTime? now,
  }) =>
      throw UnimplementedError();

  @override
  Future<DebtCustomer> saveCustomer({
    int? id,
    required String name,
    String? phone,
    DateTime? now,
  }) =>
      throw UnimplementedError();

  @override
  Stream<List<CustomerDebtSummary>> watchActiveCustomerSummaries() =>
      Stream.value(const []);

  @override
  Stream<List<DebtPayment>> watchPaymentsForCustomer(int customerId) =>
      Stream.value(const []);
}

class _EmptyFinanceRepository implements FinanceRepository {
  @override
  Future<List<CashMovement>> getMovementsInRange({
    required DateTime start,
    required DateTime end,
  }) async =>
      const [];

  @override
  Future<CashMovement> saveMovement(CashMovement draft) async => draft;

  @override
  Stream<List<CashMovement>> watchMovements() => Stream.value(const []);
}

class _EmptyDashboardRepository implements DashboardRepository {
  static const _empty = DashboardSummary(
    grossSales: 0,
    salesProfit: 0,
    extraIncome: 0,
    expenses: 0,
    netProfit: 0,
    cashInHand: 0,
    pendingDebts: 0,
    dailyPoints: [],
    topProducts: [],
    lowStockAlerts: [],
  );

  @override
  Future<DashboardSummary> getSummary(
    DashboardPeriod period, {
    DateTime? now,
  }) async =>
      _empty;

  @override
  Stream<DashboardSummary> watchSummary(
    DashboardPeriod period, {
    DateTime? now,
  }) =>
      Stream.value(_empty);
}

class _InMemorySettingsRepository implements SettingsRepository {
  _InMemorySettingsRepository(this._current) {
    _controller.add(_current);
  }

  BusinessSettings _current;
  final _controller = StreamController<BusinessSettings>.broadcast();

  @override
  Future<BusinessSettings> getSettings() async => _current;

  @override
  Stream<BusinessSettings> watchSettings() async* {
    yield _current;
    yield* _controller.stream;
  }

  @override
  Future<void> saveSettings(BusinessSettings settings) async {
    _current = settings;
    _controller.add(_current);
  }

  Future<void> dispose() => _controller.close();
}

void main() {
  testWidgets('muestra NavigationBar en móvil y el nombre del negocio',
      (tester) async {
    final repo = _InMemorySettingsRepository(
      BusinessSettings.defaults(now: DateTime(2026)),
    );
    addTearDown(repo.dispose);

    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(repo),
          catalogRepositoryProvider
              .overrideWithValue(_EmptyCatalogRepository()),
          debtsRepositoryProvider.overrideWithValue(_EmptyDebtsRepository()),
          financeRepositoryProvider
              .overrideWithValue(_EmptyFinanceRepository()),
          dashboardRepositoryProvider
              .overrideWithValue(_EmptyDashboardRepository()),
        ],
        child: const NegociosJmApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    final theme = Theme.of(tester.element(find.byType(NavigationBar)));
    expect(theme.textTheme.bodyMedium?.fontFamily, 'Plus Jakarta Sans');
    expect(theme.appBarTheme.titleTextStyle?.fontFamily, 'Plus Jakarta Sans');
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.text('Mi Negocio'), findsOneWidget);
    await tester.tap(find.text('Stock'));
    await tester.pumpAndSettle();
    expect(find.text('Producto'), findsOneWidget);
    expect(find.text('Vender'), findsOneWidget);
  });

  testWidgets('muestra NavigationRail en pantalla ancha (>= 600 dp)',
      (tester) async {
    final repo = _InMemorySettingsRepository(
      BusinessSettings.defaults(now: DateTime(2026)),
    );
    addTearDown(repo.dispose);

    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(repo),
          catalogRepositoryProvider
              .overrideWithValue(_EmptyCatalogRepository()),
          debtsRepositoryProvider.overrideWithValue(_EmptyDebtsRepository()),
          financeRepositoryProvider
              .overrideWithValue(_EmptyFinanceRepository()),
          dashboardRepositoryProvider
              .overrideWithValue(_EmptyDashboardRepository()),
        ],
        child: const NegociosJmApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('SettingsScreen valida nombre vacío y guarda cambios válidos',
      (tester) async {
    final repo = _InMemorySettingsRepository(
      BusinessSettings.defaults(now: DateTime(2026)),
    );
    addTearDown(repo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [settingsRepositoryProvider.overrideWithValue(repo)],
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final nameField = find.byType(TextField).at(0);
    await tester.enterText(nameField, '   ');
    await tester.tap(find.text('Guardar cambios'));
    await tester.pumpAndSettle();

    expect(find.text('Escribe el nombre de tu negocio.'), findsOneWidget);
    expect((await repo.getSettings()).businessName, 'Mi Negocio');

    await tester.enterText(nameField, 'Chupetes María');
    final currencyField = find.byType(TextField).at(1);
    final thresholdField = find.byType(TextField).at(2);
    await tester.enterText(currencyField, ' ');
    await tester.tap(find.text('Guardar cambios'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Indica el símbolo de moneda'), findsOneWidget);
    expect((await repo.getSettings()).currencySymbol, 'S/');
    await tester.enterText(currencyField, r'$');
    for (final invalid in ['-1', 'abc']) {
      await tester.enterText(thresholdField, invalid);
      await tester.tap(find.text('Guardar cambios'));
      await tester.pumpAndSettle();
      expect(find.textContaining('0 o mayor'), findsOneWidget);
      expect((await repo.getSettings()).defaultLowStockThreshold, 5);
      expect((await repo.getSettings()).businessName, 'Mi Negocio');
    }
    await tester.enterText(thresholdField, '4');
    await tester.tap(find.text('Guardar cambios'));
    await tester.pumpAndSettle();

    expect((await repo.getSettings()).businessName, 'Chupetes María');
    expect((await repo.getSettings()).currencySymbol, r'$');
    expect((await repo.getSettings()).defaultLowStockThreshold, 4);
  });
}
