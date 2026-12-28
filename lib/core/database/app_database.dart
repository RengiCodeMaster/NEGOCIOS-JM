import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

/// Tabla de configuración única del negocio (id = 1).
class BusinessSettingsEntries extends Table {
  @override
  String get tableName => 'business_settings';

  IntColumn get id => integer()();
  TextColumn get businessName => text().withLength(min: 1, max: 60)();
  TextColumn get currencySymbol => text().withLength(min: 1, max: 5)();
  IntColumn get defaultLowStockThreshold =>
      integer().withDefault(const Constant(5))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Categorías de productos (ej. Chupetes, Gelatinas, Otros).
class CategoryEntries extends Table {
  @override
  String get tableName => 'categories';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 40)();
  DateTimeColumn get createdAt => dateTime()();
}

/// Productos del negocio con archivado lógico (`isActive`).
class ProductEntries extends Table {
  @override
  String get tableName => 'products';

  IntColumn get id => integer().autoIncrement()();
  IntColumn get categoryId =>
      integer().nullable().references(CategoryEntries, #id)();
  TextColumn get name => text().withLength(min: 1, max: 60)();
  RealColumn get unitCost => real()();
  RealColumn get salePrice => real()();
  TextColumn get unitLabel => text().withLength(min: 1, max: 12)();
  IntColumn get stockQuantity => integer().withDefault(const Constant(0))();
  IntColumn get lowStockThreshold => integer().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get updatedAt => dateTime()();
}

/// Historial inmutable de movimientos de stock.
class StockMovementEntries extends Table {
  @override
  String get tableName => 'stock_movements';

  IntColumn get id => integer().autoIncrement()();
  IntColumn get productId => integer().references(ProductEntries, #id)();
  TextColumn get type => text()(); // entrada | ajuste | merma
  IntColumn get quantityDelta => integer()();
  TextColumn get reason => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
}

/// Clientes para ventas fiadas y control de cuentas por cobrar.
class CustomerEntries extends Table {
  @override
  String get tableName => 'customers';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 60)();
  TextColumn get phone => text().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime()();
}

/// Cabecera de ventas (contado o fiado).
class SaleEntries extends Table {
  @override
  String get tableName => 'sales';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get type => text()(); // contado | fiado
  TextColumn get paymentMethod => text()(); // efectivo | yape_plin | otro
  IntColumn get customerId =>
      integer().nullable().references(CustomerEntries, #id)();
  RealColumn get totalAmount => real()();
  RealColumn get paidAmount => real()();
  RealColumn get debtAmount => real()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
}

/// Líneas de venta con copia histórica de costo y precio al momento de vender.
class SaleItemEntries extends Table {
  @override
  String get tableName => 'sale_items';

  IntColumn get id => integer().autoIncrement()();
  IntColumn get saleId => integer().references(SaleEntries, #id)();
  IntColumn get productId => integer().references(ProductEntries, #id)();
  TextColumn get productName => text()();
  TextColumn get unitLabel => text()();
  RealColumn get unitCostAtSale => real()();
  RealColumn get salePriceAtSale => real()();
  IntColumn get quantity => integer()();
  RealColumn get subtotal => real()();
}

/// Abonos totales o parciales registrados a cuentas fiadas de clientes.
class DebtPaymentEntries extends Table {
  @override
  String get tableName => 'debt_payments';

  IntColumn get id => integer().autoIncrement()();
  IntColumn get customerId => integer().references(CustomerEntries, #id)();
  RealColumn get amount => real()();
  TextColumn get paymentMethod => text()(); // efectivo | yape_plin | otro
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
}

/// Movimientos financieros manuales (gastos operativos e ingresos extra).
class CashMovementEntries extends Table {
  @override
  String get tableName => 'cash_movements';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get type => text()(); // gasto | ingreso_extra
  TextColumn get category => text().withLength(min: 1, max: 40)();
  RealColumn get amount => real()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get occurredAt => dateTime()();
  DateTimeColumn get createdAt => dateTime()();
}

@DriftDatabase(
  tables: [
    BusinessSettingsEntries,
    CategoryEntries,
    ProductEntries,
    StockMovementEntries,
    CustomerEntries,
    SaleEntries,
    SaleItemEntries,
    DebtPaymentEntries,
    CashMovementEntries,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  /// Constructor para pruebas de integración con SQLite en memoria.
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await into(businessSettingsEntries).insert(
            BusinessSettingsEntriesCompanion.insert(
              id: const Value(1),
              businessName: 'Mi Negocio',
              currencySymbol: 'S/',
              defaultLowStockThreshold: const Value(5),
              updatedAt: DateTime.now(),
            ),
          );
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.createTable(categoryEntries);
            await m.createTable(productEntries);
            await m.createTable(stockMovementEntries);
          }
          if (from < 3) {
            await m.createTable(customerEntries);
            await m.createTable(saleEntries);
            await m.createTable(saleItemEntries);
          }
          if (from < 4) {
            await m.createTable(debtPaymentEntries);
          }
          if (from < 5) {
            await m.createTable(cashMovementEntries);
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'negocios_jm.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
