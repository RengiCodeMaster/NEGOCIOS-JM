import 'package:negocios_jm/core/errors/domain_exception.dart';
import 'package:negocios_jm/features/catalog/domain/catalog_repository.dart';
import 'package:negocios_jm/features/catalog/domain/category.dart';
import 'package:negocios_jm/features/catalog/domain/product.dart';
import 'package:negocios_jm/features/catalog/domain/stock_movement.dart';

class SaveCategoryUseCase {
  const SaveCategoryUseCase(this._repository);

  final CatalogRepository _repository;

  Future<Category> call({int? id, required String name, DateTime? now}) async {
    final cleanName = Category.validateName(name);
    final existing = await _repository.getCategories();
    final duplicate = existing.any(
      (c) => c.id != id && c.name.toLowerCase() == cleanName.toLowerCase(),
    );
    if (duplicate) {
      throw const DomainException(
        'Ya existe una categoría con ese nombre.',
        field: 'categoryName',
      );
    }
    if (id == null) {
      return _repository.createCategory(name: cleanName, now: now);
    }
    return _repository.updateCategory(id: id, name: cleanName);
  }
}

class SaveProductUseCase {
  const SaveProductUseCase(this._repository);

  final CatalogRepository _repository;

  Future<Product> call({
    int? id,
    int? categoryId,
    required String name,
    required double unitCost,
    required double salePrice,
    required String unitLabel,
    required int stockQuantity,
    int? lowStockThreshold,
    DateTime? now,
  }) async {
    final draft = Product.validateDraft(
      id: id ?? 0,
      categoryId: categoryId,
      name: name,
      unitCost: unitCost,
      salePrice: salePrice,
      unitLabel: unitLabel,
      stockQuantity: stockQuantity,
      lowStockThreshold: lowStockThreshold,
      updatedAt: now,
    );
    if (id == null) {
      return _repository.createProduct(draft);
    }
    return _repository.updateProduct(draft);
  }
}

class ArchiveProductUseCase {
  const ArchiveProductUseCase(this._repository);

  final CatalogRepository _repository;

  Future<void> call(int productId) => _repository.archiveProduct(productId);
}

class AdjustStockUseCase {
  const AdjustStockUseCase(this._repository);

  final CatalogRepository _repository;

  Future<void> call({
    required int productId,
    required StockMovementType type,
    required int quantity,
    String? reason,
    DateTime? now,
  }) async {
    final signedDelta = StockMovement.computeSignedDelta(
      type: type,
      quantity: quantity,
    );
    final cleanReason = StockMovement.validateReason(reason);
    final product = await _repository.getProductById(productId);
    if (product == null) {
      throw const DomainException('No se encontró el producto.');
    }
    final nextStock = product.stockQuantity + signedDelta;
    if (nextStock < 0) {
      throw DomainException(
        'No puedes restar ${signedDelta.abs()}: solo quedan ${product.stockQuantity} ${product.unitLabel}.',
        field: 'quantity',
      );
    }
    await _repository.adjustStock(
      productId: productId,
      type: type,
      signedDelta: signedDelta,
      reason: cleanReason,
      now: now,
    );
  }
}
