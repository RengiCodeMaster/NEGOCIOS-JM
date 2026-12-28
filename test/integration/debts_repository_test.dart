import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:negocios_jm/core/database/app_database.dart';
import 'package:negocios_jm/core/errors/domain_exception.dart';
import 'package:negocios_jm/features/catalog/data/catalog_repository_impl.dart';
import 'package:negocios_jm/features/catalog/domain/product.dart';
import 'package:negocios_jm/features/debts/data/debts_repository_impl.dart';
import 'package:negocios_jm/features/sales/data/sales_repository_impl.dart';
import 'package:negocios_jm/features/sales/domain/sale.dart';

void main() {
  late AppDatabase db;
  late CatalogRepositoryImpl catalogRepo;
  late SalesRepositoryImpl salesRepo;
  late DebtsRepositoryImpl debtsRepo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    catalogRepo = CatalogRepositoryImpl(db);
    salesRepo = SalesRepositoryImpl(db);
    debtsRepo = DebtsRepositoryImpl(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('registra abono parcial y total, y rechaza sobrepago en transacción',
      () async {
    final p = await catalogRepo.createProduct(
      Product.validateDraft(
        name: 'Chupete',
        unitCost: 0.5,
        salePrice: 2.0,
        unitLabel: 'u.',
        stockQuantity: 20,
      ),
    );
    final sale = await salesRepo.createSale(
      ValidatedSaleDraft.validate(
        requestedType: SaleType.fiado,
        paymentMethod: PaymentMethod.efectivo,
        newCustomerName: 'Carlos',
        initialPayment: 0,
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
      ),
    );
    final customerId = sale.customerId!;

    await debtsRepo.registerPayment(
      customerId: customerId,
      amount: 4.0,
      paymentMethod: 'yape_plin',
    );
    var summary = await debtsRepo.getCustomerSummary(customerId);
    expect(summary!.pendingBalance, 6.0);

    // Prueba negativa: sobrepago dentro de la transacción.
    await expectLater(
      () => debtsRepo.registerPayment(
        customerId: customerId,
        amount: 6.01,
        paymentMethod: 'efectivo',
      ),
      throwsA(isA<DomainException>()),
    );
    summary = await debtsRepo.getCustomerSummary(customerId);
    expect(summary!.pendingBalance, 6.0);

    // Abono total.
    await debtsRepo.registerPayment(
      customerId: customerId,
      amount: 6.0,
      paymentMethod: 'efectivo',
    );
    summary = await debtsRepo.getCustomerSummary(customerId);
    expect(summary!.pendingBalance, 0.0);
    expect(summary.hasPendingDebt, isFalse);

    // Archivar conserva historial.
    await debtsRepo.archiveCustomer(customerId);
    final archivedPayments = await debtsRepo.getPaymentsForCustomer(customerId);
    expect(archivedPayments, hasLength(2));
  });
}
