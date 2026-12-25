import 'package:negocios_jm/features/catalog/domain/category.dart';
import 'package:negocios_jm/features/catalog/domain/product.dart';
import 'package:negocios_jm/features/catalog/domain/stock_movement.dart';

abstract interface class CatalogRepository {
  Stream<List<Category>> watchCategories();
  Future<List<Category>> getCategories();
  Future<Category> createCategory({required String name, DateTime? now});
  Future<Category> updateCategory({required int id, required String name});

  Stream<List<Product>> watchActiveProducts();
  Future<Product?> getProductById(int id);
  Future<Product> createProduct(Product draft);
  Future<Product> updateProduct(Product product);
  Future<void> archiveProduct(int productId);

  Stream<List<StockMovement>> watchMovementsForProduct(int productId);
  Future<List<StockMovement>> getMovementsForProduct(int productId);
  Future<void> adjustStock({
    required int productId,
    required StockMovementType type,
    required int signedDelta,
    String? reason,
    DateTime? now,
  });
}
