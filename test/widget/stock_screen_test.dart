import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:negocios_jm/core/widgets/stock_level_meter.dart';
import 'package:negocios_jm/features/catalog/domain/catalog_repository.dart';
import 'package:negocios_jm/features/catalog/domain/category.dart';
import 'package:negocios_jm/features/catalog/domain/product.dart';
import 'package:negocios_jm/features/catalog/domain/stock_movement.dart';
import 'package:negocios_jm/features/catalog/presentation/catalog_providers.dart';
import 'package:negocios_jm/features/catalog/presentation/stock_screen.dart';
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

void main() {
  testWidgets('muestra productos con StockLevelMeter y filtro Stock bajo',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 1250);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final products = [
      Product.validateDraft(
        id: 1,
        name: 'Chupete de fresa',
        unitCost: 0.5,
        salePrice: 1.5,
        unitLabel: 'u.',
        stockQuantity: 20,
      ),
      Product.validateDraft(
        id: 2,
        name: 'Gelatina de fresa',
        unitCost: 0.8,
        salePrice: 2.0,
        unitLabel: 'vaso',
        stockQuantity: 5,
      ),
      Product.validateDraft(
        id: 3,
        name: 'Gelatina de uva',
        unitCost: 0.8,
        salePrice: 2.0,
        unitLabel: 'vaso',
        stockQuantity: 0,
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(_FakeSettingsRepo()),
          catalogRepositoryProvider.overrideWithValue(_FakeCatalogRepo(products)),
        ],
        child: const MaterialApp(home: StockScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Chupete de fresa'), findsOneWidget);
    expect(find.text('Gelatina de fresa'), findsOneWidget);
    expect(find.byType(StockLevelMeter), findsNWidgets(3));

    for (final (quantity, color) in [
      (20, const Color(0xFF2D6A4F)),
      (5, const Color(0xFFB76E00)),
      (0, const Color(0xFF9B2C2C)),
    ]) {
      final meter = find.byWidgetPredicate(
        (w) => w is StockLevelMeter && w.quantity == quantity,
      );
      expect(
        find.descendant(
          of: meter,
          matching: find.byWidgetPredicate(
            (w) => w is Container &&
                (w.color == color ||
                    (w.decoration is BoxDecoration &&
                        (w.decoration as BoxDecoration).color == color)),
          ),
        ),
        findsWidgets,
      );
    }

    await tester.tap(find.text('Stock bajo (2)'));
    await tester.pumpAndSettle();

    expect(find.text('Gelatina de fresa'), findsOneWidget);
    expect(find.text('Gelatina de uva'), findsOneWidget);
    expect(find.text('Chupete de fresa'), findsNothing);
  });
}
