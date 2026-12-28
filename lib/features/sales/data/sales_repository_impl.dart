import 'package:drift/drift.dart';
import 'package:negocios_jm/core/database/app_database.dart';
import 'package:negocios_jm/core/errors/domain_exception.dart';
import 'package:negocios_jm/features/sales/domain/sale.dart';
import 'package:negocios_jm/features/sales/domain/sales_repository.dart';

class SalesRepositoryImpl implements SalesRepository {
  const SalesRepositoryImpl(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Customer>> watchCustomers() {
    final query = _db.select(_db.customerEntries)
      ..where((t) => t.isActive.equals(true))
      ..orderBy([(t) => OrderingTerm.asc(t.name)]);
    return query.watch().map((rows) => rows.map(_mapCustomer).toList());
  }

  @override
  Future<List<Customer>> getCustomers() async {
    final query = _db.select(_db.customerEntries)
      ..where((t) => t.isActive.equals(true))
      ..orderBy([(t) => OrderingTerm.asc(t.name)]);
    final rows = await query.get();
    return rows.map(_mapCustomer).toList();
  }

  @override
  Future<Sale> createSale(ValidatedSaleDraft draft) {
    return _db.transaction(() async {
      int? customerId = draft.customerId;
      if (customerId == null && draft.newCustomerName != null) {
        customerId = await _db.into(_db.customerEntries).insert(
              CustomerEntriesCompanion.insert(
                name: draft.newCustomerName!,
                phone: Value(draft.newCustomerPhone),
                isActive: const Value(true),
                createdAt: draft.createdAt,
              ),
            );
      }

      final saleId = await _db.into(_db.saleEntries).insert(
            SaleEntriesCompanion.insert(
              type: draft.type.dbValue,
              paymentMethod: draft.paymentMethod.dbValue,
              customerId: Value(customerId),
              totalAmount: draft.totalAmount,
              paidAmount: draft.paidAmount,
              debtAmount: draft.debtAmount,
              note: Value(draft.note),
              createdAt: draft.createdAt,
            ),
          );

      final createdItems = <SaleItem>[];

      for (final item in draft.items) {
        final productRow = await (_db.select(_db.productEntries)
              ..where((t) => t.id.equals(item.productId)))
            .getSingleOrNull();
        if (productRow == null) {
          throw DomainException(
            'El producto "${item.productName}" ya no existe.',
          );
        }

        final subtotal = double.parse(item.subtotal.toStringAsFixed(2));
        final itemId = await _db.into(_db.saleItemEntries).insert(
              SaleItemEntriesCompanion.insert(
                saleId: saleId,
                productId: item.productId,
                productName: item.productName,
                unitLabel: item.unitLabel,
                unitCostAtSale: item.unitCostAtSale,
                salePriceAtSale: item.salePriceAtSale,
                quantity: item.quantity,
                subtotal: subtotal,
              ),
            );

        createdItems.add(
          SaleItem(
            id: itemId,
            saleId: saleId,
            productId: item.productId,
            productName: item.productName,
            unitLabel: item.unitLabel,
            unitCostAtSale: item.unitCostAtSale,
            salePriceAtSale: item.salePriceAtSale,
            quantity: item.quantity,
            subtotal: subtotal,
          ),
        );

        // Si el usuario confirmó venta sin stock suficiente, se fija en 0 (nunca negativo).
        final rawNextStock = productRow.stockQuantity - item.quantity;
        final nextStock = rawNextStock < 0 ? 0 : rawNextStock;
        final actualDelta = nextStock - productRow.stockQuantity;

        await (_db.update(_db.productEntries)
              ..where((t) => t.id.equals(item.productId)))
            .write(
          ProductEntriesCompanion(
            stockQuantity: Value(nextStock),
            updatedAt: Value(draft.createdAt),
          ),
        );

        if (actualDelta != 0) {
          await _db.into(_db.stockMovementEntries).insert(
                StockMovementEntriesCompanion.insert(
                  productId: item.productId,
                  type: 'ajuste',
                  quantityDelta: actualDelta,
                  reason: Value('Venta #$saleId'),
                  createdAt: draft.createdAt,
                ),
              );
        }
      }

      return Sale(
        id: saleId,
        type: draft.type,
        paymentMethod: draft.paymentMethod,
        customerId: customerId,
        totalAmount: draft.totalAmount,
        paidAmount: draft.paidAmount,
        debtAmount: draft.debtAmount,
        note: draft.note,
        createdAt: draft.createdAt,
        items: createdItems,
      );
    });
  }

  @override
  Future<Sale?> getSaleById(int saleId) async {
    final row = await (_db.select(_db.saleEntries)
          ..where((t) => t.id.equals(saleId)))
        .getSingleOrNull();
    if (row == null) return null;
    final itemRows = await (_db.select(_db.saleItemEntries)
          ..where((t) => t.saleId.equals(saleId)))
        .get();
    return _mapSale(row, itemRows);
  }

  @override
  Future<List<Sale>> getRecentSales({int limit = 20}) async {
    final query = _db.select(_db.saleEntries)
      ..orderBy([(t) => OrderingTerm.desc(t.createdAt)])
      ..limit(limit);
    final rows = await query.get();
    final sales = <Sale>[];
    for (final row in rows) {
      final itemRows = await (_db.select(_db.saleItemEntries)
            ..where((t) => t.saleId.equals(row.id)))
          .get();
      sales.add(_mapSale(row, itemRows));
    }
    return sales;
  }

  Customer _mapCustomer(CustomerEntry row) => Customer(
        id: row.id,
        name: row.name,
        phone: row.phone,
        isActive: row.isActive,
        createdAt: row.createdAt,
      );

  Sale _mapSale(SaleEntry row, List<SaleItemEntry> itemRows) => Sale(
        id: row.id,
        type: SaleType.fromDb(row.type),
        paymentMethod: PaymentMethod.fromDb(row.paymentMethod),
        customerId: row.customerId,
        totalAmount: row.totalAmount,
        paidAmount: row.paidAmount,
        debtAmount: row.debtAmount,
        note: row.note,
        createdAt: row.createdAt,
        items: itemRows
            .map(
              (i) => SaleItem(
                id: i.id,
                saleId: i.saleId,
                productId: i.productId,
                productName: i.productName,
                unitLabel: i.unitLabel,
                unitCostAtSale: i.unitCostAtSale,
                salePriceAtSale: i.salePriceAtSale,
                quantity: i.quantity,
                subtotal: i.subtotal,
              ),
            )
            .toList(),
      );
}
