import 'package:flutter_test/flutter_test.dart';
import 'package:negocios_jm/core/errors/domain_exception.dart';
import 'package:negocios_jm/features/catalog/domain/catalog_repository.dart';
import 'package:negocios_jm/features/catalog/domain/catalog_use_cases.dart';
import 'package:negocios_jm/features/catalog/domain/category.dart';
import 'package:negocios_jm/features/catalog/domain/product.dart';
import 'package:negocios_jm/features/catalog/domain/stock_movement.dart';

class _FakeCatalogRepository implements CatalogRepository {
  final List<Category> categories = [];
  final List<Product> products = [];
  final List<StockMovement> movements = [];
  int _nextId = 1;

  @override
  Future<void> adjustStock({
    required int productId,
    required StockMovementType type,
    required int signedDelta,
    String? reason,
    DateTime? now,
  }) async {
    final idx = products.indexWhere((p) => p.id == productId);
    final current = products[idx];
    products[idx] = Product(
      id: current.id,
      categoryId: current.categoryId,
      name: current.name,
      unitCost: current.unitCost,
      salePrice: current.salePrice,
      unitLabel: current.unitLabel,
      stockQuantity: current.stockQuantity + signedDelta,
      lowStockThreshold: current.lowStockThreshold,
      isActive: current.isActive,
      updatedAt: now ?? DateTime(2026),
    );
    movements.add(
      StockMovement(
        id: _nextId++,
        productId: productId,
        type: type,
        quantityDelta: signedDelta,
        reason: reason,
        createdAt: now ?? DateTime(2026),
      ),
    );
  }

  @override
  Future<void> archiveProduct(int productId) async {
    final idx = products.indexWhere((p) => p.id == productId);
    final c = products[idx];
    products[idx] = Product(
      id: c.id,
      categoryId: c.categoryId,
      name: c.name,
      unitCost: c.unitCost,
      salePrice: c.salePrice,
      unitLabel: c.unitLabel,
      stockQuantity: c.stockQuantity,
      lowStockThreshold: c.lowStockThreshold,
      isActive: false,
      updatedAt: DateTime(2026),
    );
  }

  @override
  Future<Category> createCategory({required String name, DateTime? now}) async {
    final c = Category(id: _nextId++, name: name, createdAt: now ?? DateTime(2026));
    categories.add(c);
    return c;
  }

  @override
  Future<Product> createProduct(Product draft) async {
    final p = Product(
      id: _nextId++,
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
    products.add(p);
    if (draft.stockQuantity > 0) {
      movements.add(
        StockMovement(
          id: _nextId++,
          productId: p.id,
          type: StockMovementType.entrada,
          quantityDelta: draft.stockQuantity,
          reason: 'Stock inicial',
          createdAt: draft.updatedAt,
        ),
      );
    }
    return p;
  }

  @override
  Future<List<Category>> getCategories() async => List.of(categories);

  @override
  Future<List<StockMovement>> getMovementsForProduct(int productId) async =>
      movements.where((m) => m.productId == productId).toList();

  @override
  Future<Product?> getProductById(int id) async {
    for (final p in products) {
      if (p.id == id) return p;
    }
    return null;
  }

  @override
  Future<Category> updateCategory({required int id, required String name}) async {
    final idx = categories.indexWhere((c) => c.id == id);
    final updated = Category(
      id: id,
      name: name,
      createdAt: categories[idx].createdAt,
    );
    categories[idx] = updated;
    return updated;
  }

  @override
  Future<Product> updateProduct(Product product) async {
    final idx = products.indexWhere((p) => p.id == product.id);
    products[idx] = product;
    return product;
  }

  @override
  Stream<List<Product>> watchActiveProducts() =>
      Stream.value(products.where((p) => p.isActive).toList());

  @override
  Stream<List<Category>> watchCategories() => Stream.value(List.of(categories));

  @override
  Stream<List<StockMovement>> watchMovementsForProduct(int productId) =>
      Stream.value(movements.where((m) => m.productId == productId).toList());
}

void main() {
  group('Catalogo dominio', () {
    test('calcula ganancia unitaria y alertas de stock bajo/agotado', () {
      final p = Product.validateDraft(
        name: 'Chupete de fresa',
        unitCost: 0.5,
        salePrice: 1.5,
        unitLabel: 'u.',
        stockQuantity: 4,
      );
      expect(p.unitProfit, closeTo(1.0, 0.0001));
      expect(p.isLowStock(5), isTrue);
      expect(p.isOutOfStock(), isFalse);
      expect(p.isLowStock(3), isFalse);
    });

    test('rechaza categoría vacía y duplicada sin distinguir mayúsculas', () async {
      final repo = _FakeCatalogRepository();
      final saveCategory = SaveCategoryUseCase(repo);

      await saveCategory(name: 'Chupetes');
      expect(
        () => saveCategory(name: '   '),
        throwsA(isA<DomainException>()),
      );
      expect(
        () => saveCategory(name: 'chupetes'),
        throwsA(isA<DomainException>()),
      );
    });

    test('rechaza producto con costo negativo, precio 0 o stock negativo', () {
      expect(
        () => Product.validateDraft(
          name: 'Gelatina',
          unitCost: -1,
          salePrice: 2,
          unitLabel: 'vaso',
          stockQuantity: 10,
        ),
        throwsA(isA<DomainException>().having((e) => e.field, 'field', 'unitCost')),
      );
      expect(
        () => Product.validateDraft(
          name: 'Gelatina',
          unitCost: 1,
          salePrice: 0,
          unitLabel: 'vaso',
          stockQuantity: 10,
        ),
        throwsA(isA<DomainException>().having((e) => e.field, 'field', 'salePrice')),
      );
      expect(
        () => Product.validateDraft(
          name: 'Gelatina',
          unitCost: 1,
          salePrice: 2,
          unitLabel: 'vaso',
          stockQuantity: -2,
        ),
        throwsA(
          isA<DomainException>().having((e) => e.field, 'field', 'stockQuantity'),
        ),
      );
    });

    test('entrada, merma y rechazo cuando el stock quedaría negativo', () async {
      final repo = _FakeCatalogRepository();
      final saveProduct = SaveProductUseCase(repo);
      final adjustStock = AdjustStockUseCase(repo);

      final created = await saveProduct(
        name: 'Chupete de coco',
        unitCost: 0.5,
        salePrice: 1.5,
        unitLabel: 'u.',
        stockQuantity: 10,
      );

      await adjustStock(
        productId: created.id,
        type: StockMovementType.entrada,
        quantity: 15,
        reason: 'Producción',
      );
      expect((await repo.getProductById(created.id))?.stockQuantity, 25);

      await adjustStock(
        productId: created.id,
        type: StockMovementType.merma,
        quantity: 5,
        reason: 'Se derritió',
      );
      expect((await repo.getProductById(created.id))?.stockQuantity, 20);

      expect(
        () => adjustStock(
          productId: created.id,
          type: StockMovementType.merma,
          quantity: 25,
        ),
        throwsA(isA<DomainException>()),
      );
      expect((await repo.getProductById(created.id))?.stockQuantity, 20);
    });
  });
}
