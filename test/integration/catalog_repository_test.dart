import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:negocios_jm/core/database/app_database.dart';
import 'package:negocios_jm/core/errors/domain_exception.dart';
import 'package:negocios_jm/features/catalog/data/catalog_repository_impl.dart';
import 'package:negocios_jm/features/catalog/domain/product.dart';
import 'package:negocios_jm/features/catalog/domain/stock_movement.dart';

void main() {
  late AppDatabase db;
  late CatalogRepositoryImpl repository;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repository = CatalogRepositoryImpl(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('migra una base v1 real conservando los ajustes del negocio', () async {
    final migrated = AppDatabase.forTesting(
      NativeDatabase.memory(setup: (legacy) {
        legacy.execute('''
          CREATE TABLE business_settings (
            id INTEGER NOT NULL PRIMARY KEY,
            business_name TEXT NOT NULL,
            currency_symbol TEXT NOT NULL,
            default_low_stock_threshold INTEGER NOT NULL DEFAULT 5,
            updated_at INTEGER NOT NULL
          );
          INSERT INTO business_settings VALUES (1, 'Negocio histórico', 'USD', 7, 0);
          PRAGMA user_version = 1;
        ''');
      }),
    );
    addTearDown(migrated.close);
    final settings =
        await migrated.select(migrated.businessSettingsEntries).getSingle();
    expect(settings.businessName, 'Negocio histórico');
    expect(settings.currencySymbol, 'USD');
    expect(settings.defaultLowStockThreshold, 7);
    expect(await migrated.select(migrated.categoryEntries).get(), isEmpty);
    expect(await migrated.select(migrated.productEntries).get(), isEmpty);
    expect(await migrated.select(migrated.stockMovementEntries).get(), isEmpty);
    final version = await migrated.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), migrated.schemaVersion);
  });

  test('crea producto con stock inicial y registra movimiento en transacción',
      () async {
    final category = await repository.createCategory(name: 'Chupetes');
    final product = await repository.createProduct(
      Product.validateDraft(
        categoryId: category.id,
        name: 'Chupete de fresa',
        unitCost: 0.5,
        salePrice: 1.5,
        unitLabel: 'u.',
        stockQuantity: 20,
      ),
    );

    final movements = await repository.getMovementsForProduct(product.id);
    expect(movements, hasLength(1));
    expect(movements.first.type, StockMovementType.entrada);
    expect(movements.first.quantityDelta, 20);
  });

  test('ajusta stock de forma atómica y archiva sin borrar el registro',
      () async {
    final product = await repository.createProduct(
      Product.validateDraft(
        name: 'Gelatina de fresa',
        unitCost: 0.8,
        salePrice: 2.0,
        unitLabel: 'vaso',
        stockQuantity: 10,
      ),
    );

    await repository.adjustStock(
      productId: product.id,
      type: StockMovementType.entrada,
      signedDelta: 15,
      reason: 'Compra',
    );
    await repository.adjustStock(
      productId: product.id,
      type: StockMovementType.merma,
      signedDelta: -5,
      reason: 'Merma',
    );

    expect((await repository.getProductById(product.id))?.stockQuantity, 20);
    expect(await repository.getMovementsForProduct(product.id), hasLength(3));

    await expectLater(
      repository.adjustStock(
        productId: product.id,
        type: StockMovementType.merma,
        signedDelta: -25,
      ),
      throwsA(isA<DomainException>()),
    );
    expect((await repository.getProductById(product.id))?.stockQuantity, 20);
    expect(await repository.getMovementsForProduct(product.id), hasLength(3));

    final updated = await repository.updateProduct(
      Product.validateDraft(
        id: product.id,
        name: product.name,
        unitCost: product.unitCost,
        salePrice: product.salePrice,
        unitLabel: product.unitLabel,
        stockQuantity: 18,
      ),
    );
    expect(updated.stockQuantity, 18);
    final movements = await repository.getMovementsForProduct(product.id);
    expect(movements, hasLength(4));
    expect(movements.singleWhere((m) => m.type == StockMovementType.ajuste)
        .quantityDelta, -2);

    await repository.archiveProduct(product.id);
    final archived = await repository.getProductById(product.id);
    expect(archived, isNotNull);
    expect(archived!.isActive, isFalse);
    expect(await repository.getMovementsForProduct(product.id), hasLength(4));
  });
}
