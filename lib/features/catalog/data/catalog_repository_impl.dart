import 'package:drift/drift.dart';
import 'package:negocios_jm/core/database/app_database.dart';
import 'package:negocios_jm/core/errors/domain_exception.dart';
import 'package:negocios_jm/features/catalog/domain/catalog_repository.dart';
import 'package:negocios_jm/features/catalog/domain/category.dart';
import 'package:negocios_jm/features/catalog/domain/product.dart';
import 'package:negocios_jm/features/catalog/domain/stock_movement.dart';

class CatalogRepositoryImpl implements CatalogRepository {
  const CatalogRepositoryImpl(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Category>> watchCategories() {
    final query = _db.select(_db.categoryEntries)
      ..orderBy([(t) => OrderingTerm.asc(t.name)]);
    return query.watch().map((rows) => rows.map(_mapCategory).toList());
  }

  @override
  Future<List<Category>> getCategories() async {
    final query = _db.select(_db.categoryEntries)
      ..orderBy([(t) => OrderingTerm.asc(t.name)]);
    final rows = await query.get();
    return rows.map(_mapCategory).toList();
  }

  @override
  Future<Category> createCategory({required String name, DateTime? now}) async {
    final createdAt = now ?? DateTime.now();
    final id = await _db.into(_db.categoryEntries).insert(
          CategoryEntriesCompanion.insert(
            name: name,
            createdAt: createdAt,
          ),
        );
    return Category(id: id, name: name, createdAt: createdAt);
  }

  @override
  Future<Category> updateCategory({
    required int id,
    required String name,
  }) async {
    await (_db.update(_db.categoryEntries)..where((t) => t.id.equals(id))).write(
      CategoryEntriesCompanion(name: Value(name)),
    );
    final row = await (_db.select(_db.categoryEntries)
          ..where((t) => t.id.equals(id)))
        .getSingle();
    return _mapCategory(row);
  }

  @override
  Stream<List<Product>> watchActiveProducts() {
    final query = _db.select(_db.productEntries)
      ..where((t) => t.isActive.equals(true))
      ..orderBy([(t) => OrderingTerm.asc(t.name)]);
    return query.watch().map((rows) => rows.map(_mapProduct).toList());
  }

  @override
  Future<Product?> getProductById(int id) async {
    final row = await (_db.select(_db.productEntries)
          ..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    return row == null ? null : _mapProduct(row);
  }

  @override
  Future<Product> createProduct(Product draft) {
    return _db.transaction(() async {
      final id = await _db.into(_db.productEntries).insert(
            ProductEntriesCompanion.insert(
              categoryId: Value(draft.categoryId),
              name: draft.name,
              unitCost: draft.unitCost,
              salePrice: draft.salePrice,
              unitLabel: draft.unitLabel,
              stockQuantity: Value(draft.stockQuantity),
              lowStockThreshold: Value(draft.lowStockThreshold),
              isActive: const Value(true),
              updatedAt: draft.updatedAt,
            ),
          );

      if (draft.stockQuantity > 0) {
        await _db.into(_db.stockMovementEntries).insert(
              StockMovementEntriesCompanion.insert(
                productId: id,
                type: StockMovementType.entrada.dbValue,
                quantityDelta: draft.stockQuantity,
                reason: const Value('Stock inicial'),
                createdAt: draft.updatedAt,
              ),
            );
      }

      return Product(
        id: id,
        categoryId: draft.categoryId,
        name: draft.name,
        unitCost: draft.unitCost,
        salePrice: draft.salePrice,
        unitLabel: draft.unitLabel,
        stockQuantity: draft.stockQuantity,
        lowStockThreshold: draft.lowStockThreshold,
        isActive: true,
        updatedAt: draft.updatedAt,
      );
    });
  }

  @override
  Future<Product> updateProduct(Product product) => _db.transaction(() async {
        final entry = _db.productEntries;
        final current = await (_db.select(entry)
              ..where((t) => t.id.equals(product.id)))
            .getSingleOrNull();
        if (current == null) {
          throw const DomainException('No se encontró el producto.');
        }
        final delta = product.stockQuantity - current.stockQuantity;
        if (delta != 0) {
          await adjustStock(
            productId: product.id,
            type: StockMovementType.ajuste,
            signedDelta: delta,
            reason: 'Edición del producto',
            now: product.updatedAt,
          );
        }
        await (_db.update(entry)..where((t) => t.id.equals(product.id))).write(
          ProductEntriesCompanion(
            categoryId: Value(product.categoryId),
            name: Value(product.name),
            unitCost: Value(product.unitCost),
            salePrice: Value(product.salePrice),
            unitLabel: Value(product.unitLabel),
            lowStockThreshold: Value(product.lowStockThreshold),
            updatedAt: Value(product.updatedAt),
          ),
        );
        return _mapProduct(
          await (_db.select(entry)..where((t) => t.id.equals(product.id)))
              .getSingle(),
        );
      });

  @override
  Future<void> archiveProduct(int productId) async {
    await (_db.update(_db.productEntries)..where((t) => t.id.equals(productId)))
        .write(
      ProductEntriesCompanion(
        isActive: const Value(false),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  @override
  Stream<List<StockMovement>> watchMovementsForProduct(int productId) {
    final query = _db.select(_db.stockMovementEntries)
      ..where((t) => t.productId.equals(productId))
      ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
    return query.watch().map((rows) => rows.map(_mapMovement).toList());
  }

  @override
  Future<List<StockMovement>> getMovementsForProduct(int productId) async {
    final query = _db.select(_db.stockMovementEntries)
      ..where((t) => t.productId.equals(productId))
      ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
    final rows = await query.get();
    return rows.map(_mapMovement).toList();
  }

  @override
  Future<void> adjustStock({
    required int productId,
    required StockMovementType type,
    required int signedDelta,
    String? reason,
    DateTime? now,
  }) {
    final timestamp = now ?? DateTime.now();
    return _db.transaction(() async {
      final row = await (_db.select(_db.productEntries)
            ..where((t) => t.id.equals(productId)))
          .getSingleOrNull();
      if (row == null) {
        throw const DomainException('No se encontró el producto.');
      }
      final nextStock = row.stockQuantity + signedDelta;
      if (nextStock < 0) {
        throw DomainException(
          'No puedes restar ${signedDelta.abs()}: solo quedan ${row.stockQuantity} ${row.unitLabel}.',
          field: 'quantity',
        );
      }

      await (_db.update(_db.productEntries)..where((t) => t.id.equals(productId)))
          .write(
        ProductEntriesCompanion(
          stockQuantity: Value(nextStock),
          updatedAt: Value(timestamp),
        ),
      );

      await _db.into(_db.stockMovementEntries).insert(
            StockMovementEntriesCompanion.insert(
              productId: productId,
              type: type.dbValue,
              quantityDelta: signedDelta,
              reason: Value(reason),
              createdAt: timestamp,
            ),
          );
    });
  }

  Category _mapCategory(CategoryEntry row) => Category(
        id: row.id,
        name: row.name,
        createdAt: row.createdAt,
      );

  Product _mapProduct(ProductEntry row) => Product(
        id: row.id,
        categoryId: row.categoryId,
        name: row.name,
        unitCost: row.unitCost,
        salePrice: row.salePrice,
        unitLabel: row.unitLabel,
        stockQuantity: row.stockQuantity,
        lowStockThreshold: row.lowStockThreshold,
        isActive: row.isActive,
        updatedAt: row.updatedAt,
      );

  StockMovement _mapMovement(StockMovementEntry row) => StockMovement(
        id: row.id,
        productId: row.productId,
        type: StockMovementType.fromDb(row.type),
        quantityDelta: row.quantityDelta,
        reason: row.reason,
        createdAt: row.createdAt,
      );
}
