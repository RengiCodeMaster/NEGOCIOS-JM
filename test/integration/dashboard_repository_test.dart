import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:negocios_jm/core/database/app_database.dart';
import 'package:negocios_jm/features/catalog/data/catalog_repository_impl.dart';
import 'package:negocios_jm/features/catalog/domain/product.dart';
import 'package:negocios_jm/features/dashboard/data/dashboard_repository_impl.dart';
import 'package:negocios_jm/features/dashboard/domain/dashboard_summary.dart';
import 'package:negocios_jm/features/debts/data/debts_repository_impl.dart';
import 'package:negocios_jm/features/finance/data/finance_repository_impl.dart';
import 'package:negocios_jm/features/finance/domain/cash_movement.dart';
import 'package:negocios_jm/features/sales/data/sales_repository_impl.dart';
import 'package:negocios_jm/features/sales/domain/sale.dart';
import 'package:negocios_jm/core/database/database_backup.dart';

import 'backup_fixture.dart';

void main() {
  late AppDatabase db;
  late CatalogRepositoryImpl catalogRepo;
  late SalesRepositoryImpl salesRepo;
  late DebtsRepositoryImpl debtsRepo;
  late FinanceRepositoryImpl financeRepo;
  late DashboardRepositoryImpl dashboardRepo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    catalogRepo = CatalogRepositoryImpl(db);
    salesRepo = SalesRepositoryImpl(db);
    debtsRepo = DebtsRepositoryImpl(db);
    financeRepo = FinanceRepositoryImpl(db);
    dashboardRepo = DashboardRepositoryImpl(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('calcula métricas reales y usa costo histórico congelado (CA-01, CA-02)',
      () async {
    final now = DateTime(2026, 12, 27, 12);
    final p = await catalogRepo.createProduct(
      Product.validateDraft(
        name: 'Chupete fresa',
        unitCost: 4.0,
        salePrice: 10.0,
        unitLabel: 'u.',
        stockQuantity: 10,
        updatedAt: now,
      ),
    );

    // Venta contado: total=10, costo=4
    await salesRepo.createSale(
      ValidatedSaleDraft.validate(
        requestedType: SaleType.contado,
        paymentMethod: PaymentMethod.efectivo,
        now: now,
        items: [
          SaleItemDraft(
            productId: p.id,
            productName: p.name,
            unitLabel: p.unitLabel,
            unitCostAtSale: 4.0,
            salePriceAtSale: 10.0,
            availableStock: 10,
            quantity: 1,
          ),
        ],
      ),
    );

    // Venta fiada: total=10, costo=4, pagado=2, deuda=8
    final credit = await salesRepo.createSale(
      ValidatedSaleDraft.validate(
        requestedType: SaleType.fiado,
        paymentMethod: PaymentMethod.efectivo,
        newCustomerName: 'Carlos',
        initialPayment: 2.0,
        now: now,
        items: [
          SaleItemDraft(
            productId: p.id,
            productName: p.name,
            unitLabel: p.unitLabel,
            unitCostAtSale: 4.0,
            salePriceAtSale: 10.0,
            availableStock: 9,
            quantity: 1,
          ),
        ],
      ),
    );

    // Abono: 3
    await debtsRepo.registerPayment(
      customerId: credit.customerId!,
      amount: 3.0,
      paymentMethod: 'efectivo',
      now: now,
    );

    // Ingreso extra: 5, Gasto: 6
    await financeRepo.saveMovement(
      CashMovement.validateDraft(
        type: CashMovementType.ingresoExtra,
        category: 'Encargo',
        amount: 5.0,
        occurredAt: now,
        createdAt: now,
      ),
    );
    await financeRepo.saveMovement(
      CashMovement.validateDraft(
        type: CashMovementType.gasto,
        category: 'Insumos',
        amount: 6.0,
        occurredAt: now,
        createdAt: now,
      ),
    );

    // Cambiar precio/costo del producto DESPUÉS de vender.
    await catalogRepo.updateProduct(
      Product.validateDraft(
        id: p.id,
        name: p.name,
        unitCost: 8.0,
        salePrice: 20.0,
        unitLabel: p.unitLabel,
        stockQuantity: 3, // Stock bajo (<= 5)
        updatedAt: now,
      ),
    );

    final summary = await dashboardRepo.getSummary(
      DashboardPeriod.hoy,
      now: now,
    );

    expect(summary.netProfit, 11.0);
    expect(summary.cashInHand, 14.0);
    expect(summary.pendingDebts, 5.0);
    expect(summary.topProducts.first.profit, 12.0);
    expect(summary.lowStockAlerts, hasLength(1));

    final clean = BackupFixture();
    await DatabaseBackup(db).snapshot(clean.file);
    await clean.backup.restore(clean.file, clean.recovery);
    for (final table in db.allTables) {
      final query = 'SELECT * FROM ${table.actualTableName} ORDER BY id';
      final before = await db.customSelect(query).get();
      final after = await clean.db.customSelect(query).get();
      expect(after.map((row) => row.data), before.map((row) => row.data));
    }
    final recovered = await DashboardRepositoryImpl(clean.db).getSummary(
      DashboardPeriod.hoy,
      now: now,
    );
    expect(recovered.netProfit, summary.netProfit);
    expect(recovered.cashInHand, summary.cashInHand);
    expect(recovered.pendingDebts, summary.pendingDebts);
    expect(recovered.lowStockAlerts, hasLength(1));
  });
}
