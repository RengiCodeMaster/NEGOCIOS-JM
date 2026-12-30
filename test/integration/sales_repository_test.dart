import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:negocios_jm/core/database/app_database.dart';
import 'package:negocios_jm/core/errors/domain_exception.dart';
import 'package:negocios_jm/features/catalog/data/catalog_repository_impl.dart';
import 'package:negocios_jm/features/catalog/domain/product.dart';
import 'package:negocios_jm/features/sales/data/sales_repository_impl.dart';
import 'package:negocios_jm/features/sales/domain/create_sale_use_case.dart';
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

  test('migra datos v2 y crea las tablas de ventas', () async {
    final migrated = AppDatabase.forTesting(
      NativeDatabase.memory(setup: (legacy) {
        legacy.execute('''
          CREATE TABLE business_settings (
            id INTEGER NOT NULL PRIMARY KEY, business_name TEXT NOT NULL,
            currency_symbol TEXT NOT NULL,
            default_low_stock_threshold INTEGER NOT NULL DEFAULT 5,
            updated_at INTEGER NOT NULL
          );
          CREATE TABLE categories (
            id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL,
            created_at INTEGER NOT NULL
          );
          CREATE TABLE products (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            category_id INTEGER REFERENCES categories(id), name TEXT NOT NULL,
            unit_cost REAL NOT NULL, sale_price REAL NOT NULL,
            unit_label TEXT NOT NULL, stock_quantity INTEGER NOT NULL DEFAULT 0,
            low_stock_threshold INTEGER, is_active INTEGER NOT NULL DEFAULT 1,
            updated_at INTEGER NOT NULL
          );
          CREATE TABLE stock_movements (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            product_id INTEGER NOT NULL REFERENCES products(id),
            type TEXT NOT NULL, quantity_delta INTEGER NOT NULL,
            reason TEXT, created_at INTEGER NOT NULL
          );
          INSERT INTO business_settings VALUES (1, 'Negocio v2', 'USD', 6, 0);
          INSERT INTO categories VALUES (7, 'Dulces', 0);
          INSERT INTO products VALUES (9, 7, 'Chupete', 0.5, 1.5, 'u.', 10, NULL, 1, 0);
          INSERT INTO stock_movements VALUES (11, 9, 'entrada', 10, 'Inicial', 0);
          PRAGMA user_version = 2;
        ''');
      }),
    );
    addTearDown(migrated.close);
    expect(
      (await migrated.select(migrated.businessSettingsEntries).getSingle())
          .businessName,
      'Negocio v2',
    );
    expect((await migrated.select(migrated.categoryEntries).getSingle()).id, 7);
    final product = await migrated.select(migrated.productEntries).getSingle();
    expect(product.categoryId, 7);
    expect(product.stockQuantity, 10);
    final movement =
        await migrated.select(migrated.stockMovementEntries).getSingle();
    expect(movement.productId, product.id);
    expect(movement.quantityDelta, 10);
    expect(await migrated.select(migrated.customerEntries).get(), isEmpty);
    expect(await migrated.select(migrated.saleEntries).get(), isEmpty);
    expect(await migrated.select(migrated.saleItemEntries).get(), isEmpty);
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

  test('guarda fiados de 10 con pago inicial de 4 y de 0', () async {
    final p = await catalogRepo.createProduct(
      Product.validateDraft(
        name: 'Chupetes', unitCost: 1, salePrice: 2, unitLabel: 'u.',
        stockQuantity: 20,
      ),
    );
    for (final payment in [4.0, 0.0]) {
      final sale = await salesRepo.createSale(
        ValidatedSaleDraft.validate(
          requestedType: SaleType.fiado,
          paymentMethod: PaymentMethod.efectivo,
          initialPayment: payment,
          newCustomerName: 'Cliente $payment',
          items: [
            SaleItemDraft(
              productId: p.id, productName: p.name, unitLabel: p.unitLabel,
              unitCostAtSale: 1, salePriceAtSale: 2,
              availableStock: 15, quantity: 5,
            ),
          ],
        ),
      );
      final stored = (await salesRepo.getSaleById(sale.id))!;
      expect(stored.type, SaleType.fiado);
      expect(stored.totalAmount, 10);
      expect(stored.paidAmount, payment);
      expect(stored.debtAmount, 10 - payment);
      final customers = await db.select(db.customerEntries).get();
      final customer =
          customers.singleWhere((entry) => entry.id == stored.customerId);
      expect(customer.name, 'Cliente $payment');
    }
  });

  test('el total guardado coincide con los subtotales de líneas redondeados',
      () async {
    final items = <SaleItemDraft>[];
    for (final name in ['Chupete', 'Gelatina']) {
      final product = await catalogRepo.createProduct(
        Product.validateDraft(
          name: name,
          unitCost: 0,
          salePrice: 0.014,
          unitLabel: 'u.',
          stockQuantity: 10,
        ),
      );
      items.add(
        SaleItemDraft(
          productId: product.id,
          productName: name,
          unitLabel: product.unitLabel,
          unitCostAtSale: product.unitCost,
          salePriceAtSale: product.salePrice,
          availableStock: 10,
          quantity: 1,
        ),
      );
    }
    final sale = await salesRepo.createSale(
      ValidatedSaleDraft.validate(
        requestedType: SaleType.contado,
        paymentMethod: PaymentMethod.efectivo,
        items: items,
      ),
    );
    final stored = (await salesRepo.getSaleById(sale.id))!;
    expect(stored.totalAmount, 0.02);
    expect(stored.paidAmount, 0.02);
    expect(stored.items.map((item) => item.subtotal), [0.01, 0.01]);
    expect(stored.items.map((item) => item.salePriceAtSale), [0.014, 0.014]);
  });

  test('rechaza ventas inválidas sin modificar ninguna fila', () async {
    final p = await catalogRepo.createProduct(
      Product.validateDraft(
        name: 'Chupetes', unitCost: 1, salePrice: 2, unitLabel: 'u.',
        stockQuantity: 10,
      ),
    );
    SaleItemDraft item(int quantity) => SaleItemDraft(
          productId: p.id, productName: p.name, unitLabel: p.unitLabel,
          unitCostAtSale: 1, salePriceAtSale: 2,
          availableStock: 10, quantity: quantity,
        );
    final createSale = CreateSaleUseCase(salesRepo);
    for (final (items, name, payment, field) in [
      (<SaleItemDraft>[], 'Carlos', 0.0, 'items'),
      ([item(0)], 'Carlos', 0.0, 'quantity'),
      ([item(5)], '', 0.0, 'customer'),
      ([item(5)], 'Carlos', -1.0, 'initialPayment'),
      ([item(5)], 'Carlos', 10.00005, 'initialPayment'),
    ]) {
      await expectLater(
        () => createSale(
          type: SaleType.fiado, paymentMethod: PaymentMethod.efectivo,
          newCustomerName: name, initialPayment: payment, items: items,
        ),
        throwsA(isA<DomainException>().having((e) => e.field, 'field', field)),
      );
      expect(await db.select(db.saleEntries).get(), isEmpty);
      expect(await db.select(db.saleItemEntries).get(), isEmpty);
      expect(await db.select(db.customerEntries).get(), isEmpty);
      expect((await catalogRepo.getProductById(p.id))?.stockQuantity, 10);
      final movement = (await catalogRepo.getMovementsForProduct(p.id)).single;
      expect(movement.quantityDelta, 10);
    }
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
    expect(await db.select(db.saleItemEntries).get(), isEmpty);
    expect((await catalogRepo.getProductById(p.id))?.stockQuantity, 10);
    final movements = await catalogRepo.getMovementsForProduct(p.id);
    expect(movements, hasLength(1));
    expect(movements.single.quantityDelta, 10);
  });
}
