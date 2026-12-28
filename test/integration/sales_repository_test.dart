import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:negocios_jm/core/database/app_database.dart';
import 'package:negocios_jm/core/errors/domain_exception.dart';
import 'package:negocios_jm/features/catalog/data/catalog_repository_impl.dart';
import 'package:negocios_jm/features/catalog/domain/product.dart';
import 'package:negocios_jm/features/sales/data/sales_repository_impl.dart';
import 'package:negocios_jm/features/sales/domain/sale.dart';

void main() {
  late AppDatabase db;
  late CatalogRepositoryImpl catalogRepo;
  late SalesRepositoryImpl salesRepo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    catalogRepo = CatalogRepositoryImpl(db);
    salesRepo = SalesRepositoryImpl(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('venta contado descuenta stock y registra movimiento atómicamente',
      () async {
    final p = await catalogRepo.createProduct(
      Product.validateDraft(
        name: 'Chupete fresa',
        unitCost: 0.5,
        salePrice: 1.5,
        unitLabel: 'u.',
        stockQuantity: 10,
      ),
    );

    final draft = ValidatedSaleDraft.validate(
      requestedType: SaleType.contado,
      paymentMethod: PaymentMethod.efectivo,
      items: [
        SaleItemDraft(
          productId: p.id,
          productName: p.name,
          unitLabel: p.unitLabel,
          unitCostAtSale: p.unitCost,
          salePriceAtSale: p.salePrice,
          availableStock: p.stockQuantity,
          quantity: 3,
        ),
      ],
    );

    final sale = await salesRepo.createSale(draft);
    expect(sale.totalAmount, 4.5);
    expect(sale.debtAmount, 0);
    expect((await catalogRepo.getProductById(p.id))?.stockQuantity, 7);

    final movements = await catalogRepo.getMovementsForProduct(p.id);
    expect(movements.any((m) => m.quantityDelta == -3), isTrue);
  });

  test('venta fiada crea cliente rápido y conserva precio/costo histórico',
      () async {
    final p = await catalogRepo.createProduct(
      Product.validateDraft(
        name: 'Gelatina fresa',
        unitCost: 0.5,
        salePrice: 1.5,
        unitLabel: 'vaso',
        stockQuantity: 10,
      ),
    );

    final draft = ValidatedSaleDraft.validate(
      requestedType: SaleType.fiado,
      paymentMethod: PaymentMethod.efectivo,
      newCustomerName: 'Carlos',
      initialPayment: 2.0,
      items: [
        SaleItemDraft(
          productId: p.id,
          productName: p.name,
          unitLabel: p.unitLabel,
          unitCostAtSale: p.unitCost,
          salePriceAtSale: p.salePrice,
          availableStock: p.stockQuantity,
          quantity: 4,
        ),
      ],
    );

    final sale = await salesRepo.createSale(draft);
    expect(sale.type, SaleType.fiado);
    expect(sale.customerId, isNotNull);
    expect(sale.debtAmount, 4.0);

    // Cambiar precio/costo después NO debe alterar la venta histórica.
    await catalogRepo.updateProduct(
      Product.validateDraft(
        id: p.id,
        name: p.name,
        unitCost: 0.9,
        salePrice: 2.5,
        unitLabel: p.unitLabel,
        stockQuantity: 6,
      ),
    );

    final reloaded = await salesRepo.getSaleById(sale.id);
    expect(reloaded, isNotNull);
    expect(reloaded!.items.first.salePriceAtSale, 1.5);
    expect(reloaded.items.first.unitCostAtSale, 0.5);
  });

  test('venta confirmada con stock insuficiente fija stock en 0 (no negativo)',
      () async {
    final p = await catalogRepo.createProduct(
      Product.validateDraft(
        name: 'Chupete coco',
        unitCost: 0.5,
        salePrice: 1.5,
        unitLabel: 'u.',
        stockQuantity: 2,
      ),
    );

    final draft = ValidatedSaleDraft.validate(
      requestedType: SaleType.contado,
      paymentMethod: PaymentMethod.efectivo,
      items: [
        SaleItemDraft(
          productId: p.id,
          productName: p.name,
          unitLabel: p.unitLabel,
          unitCostAtSale: p.unitCost,
          salePriceAtSale: p.salePrice,
          availableStock: p.stockQuantity,
          quantity: 5,
        ),
      ],
    );

    await salesRepo.createSale(draft);
    expect((await catalogRepo.getProductById(p.id))?.stockQuantity, 0);
  });

  test('rollback atómico si un producto del carrito no existe', () async {
    final p = await catalogRepo.createProduct(
      Product.validateDraft(
        name: 'Chupete mango',
        unitCost: 0.5,
        salePrice: 1.5,
        unitLabel: 'u.',
        stockQuantity: 10,
      ),
    );

    final draft = ValidatedSaleDraft.validate(
      requestedType: SaleType.contado,
      paymentMethod: PaymentMethod.efectivo,
      items: [
        SaleItemDraft(
          productId: p.id,
          productName: p.name,
          unitLabel: p.unitLabel,
          unitCostAtSale: p.unitCost,
          salePriceAtSale: p.salePrice,
          availableStock: p.stockQuantity,
          quantity: 3,
        ),
        const SaleItemDraft(
          productId: 99999,
          productName: 'Fantasma',
          unitLabel: 'u.',
          unitCostAtSale: 1,
          salePriceAtSale: 2,
          availableStock: 1,
          quantity: 1,
        ),
      ],
    );

    await expectLater(
      () => salesRepo.createSale(draft),
      throwsA(isA<DomainException>()),
    );

    // Ninguna venta ni descuento de stock debe haber quedado persistido.
    expect(await salesRepo.getRecentSales(), isEmpty);
    expect((await catalogRepo.getProductById(p.id))?.stockQuantity, 10);
  });
}
