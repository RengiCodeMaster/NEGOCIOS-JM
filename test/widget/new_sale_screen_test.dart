import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:negocios_jm/features/catalog/domain/catalog_repository.dart';
import 'package:negocios_jm/features/catalog/domain/category.dart';
import 'package:negocios_jm/features/catalog/domain/product.dart';
import 'package:negocios_jm/features/catalog/domain/stock_movement.dart';
import 'package:negocios_jm/features/catalog/presentation/catalog_providers.dart';
import 'package:negocios_jm/features/sales/domain/sale.dart';
import 'package:negocios_jm/features/sales/domain/sales_repository.dart';
import 'package:negocios_jm/features/sales/presentation/new_sale_screen.dart';
import 'package:negocios_jm/features/sales/presentation/sales_providers.dart';
import 'package:negocios_jm/features/settings/domain/business_settings.dart';
import 'package:negocios_jm/features/settings/domain/settings_repository.dart';
import 'package:negocios_jm/features/settings/presentation/settings_providers.dart';

class _FakeSettingsRepo implements SettingsRepository {
  final _settings = BusinessSettings.defaults(now: DateTime(2026));

  @override
  Future<BusinessSettings> getSettings() async => _settings;

  @override
  Future<void> saveSettings(BusinessSettings settings) async {}

  @override
  Stream<BusinessSettings> watchSettings() => Stream.value(_settings);
}

class _FakeCatalogRepo implements CatalogRepository {
  _FakeCatalogRepo(this._products);

  final List<Product> _products;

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
  Stream<List<Product>> watchActiveProducts() => Stream.value(_products);

  @override
  Stream<List<Category>> watchCategories() => Stream.value(const []);

  @override
  Stream<List<StockMovement>> watchMovementsForProduct(int productId) =>
      Stream.value(const []);
}

class _FakeSalesRepo implements SalesRepository {
  final List<Sale> created = [];

  @override
  Future<Sale> createSale(ValidatedSaleDraft draft) async {
    final sale = Sale(
      id: 1,
      type: draft.type,
      paymentMethod: draft.paymentMethod,
      customerId: draft.customerId,
      totalAmount: draft.totalAmount,
      paidAmount: draft.paidAmount,
      debtAmount: draft.debtAmount,
      note: draft.note,
      createdAt: draft.createdAt,
      items: const [],
    );
    created.add(sale);
    return sale;
  }

  @override
  Future<List<Customer>> getCustomers() async => const [];

  @override
  Future<List<Sale>> getRecentSales({int limit = 20}) async => created;

  @override
  Future<Sale?> getSaleById(int saleId) async => null;

  @override
  Stream<List<Customer>> watchCustomers() => Stream.value(const []);
}

void main() {
  testWidgets('valida fiado sin cliente y muestra advertencia de stock',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final salesRepo = _FakeSalesRepo();
    final products = [
      Product.validateDraft(
        id: 1,
        name: 'Chupete fresa',
        unitCost: 0.5,
        salePrice: 1.5,
        unitLabel: 'u.',
        stockQuantity: 1,
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(_FakeSettingsRepo()),
          catalogRepositoryProvider.overrideWithValue(_FakeCatalogRepo(products)),
          salesRepositoryProvider.overrideWithValue(salesRepo),
        ],
        child: const MaterialApp(home: NewSaleScreen()),
      ),
    );
    await tester.pumpAndSettle();

    // Agregar 2 unidades cuando solo hay 1 en stock.
    await tester.tap(find.byTooltip('Agregar Chupete fresa'));
    await tester.tap(find.byTooltip('Agregar Chupete fresa'));
    await tester.pumpAndSettle();

    // Cambiar a Fiado sin cliente.
    final fiadoTab = find.text('Fiado');
    await tester.ensureVisible(fiadoTab);
    await tester.tap(fiadoTab);
    await tester.pumpAndSettle();

    final submitFiado = find.text('Registrar fiado');
    await tester.ensureVisible(submitFiado);
    await tester.tap(submitFiado);
    await tester.pumpAndSettle();

    expect(
      find.text('Selecciona o crea un cliente para registrar un fiado.'),
      findsOneWidget,
    );
    expect(salesRepo.created, isEmpty);

    // Volver a Contado y confirmar venta: debe aparecer diálogo de stock insuficiente.
    final contadoTab = find.text('Contado');
    await tester.ensureVisible(contadoTab);
    await tester.tap(contadoTab);
    await tester.pumpAndSettle();

    final submitContado = find.text('Confirmar venta');
    await tester.ensureVisible(submitContado);
    await tester.tap(submitContado);
    await tester.pumpAndSettle();

    expect(find.text('Stock insuficiente'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(salesRepo.created, isEmpty);
  });
}
