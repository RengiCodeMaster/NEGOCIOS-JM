import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:negocios_jm/core/database/app_database.dart';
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

    await repository.archiveProduct(product.id);
    final archived = await repository.getProductById(product.id);
    expect(archived, isNotNull);
    expect(archived!.isActive, isFalse);
  });
}
