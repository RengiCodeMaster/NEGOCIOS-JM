import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:negocios_jm/features/catalog/domain/catalog_repository.dart';
import 'package:negocios_jm/features/catalog/domain/catalog_use_cases.dart';
import 'package:negocios_jm/features/catalog/domain/category.dart';
import 'package:negocios_jm/features/catalog/domain/product.dart';
import 'package:negocios_jm/features/catalog/domain/stock_movement.dart';

/// Sobrescrito en la raíz (`lib/app/di/app_providers.dart`).
final catalogRepositoryProvider = Provider<CatalogRepository>(
  (ref) => throw UnimplementedError(
    'catalogRepositoryProvider debe sobrescribirse en ProviderScope.',
  ),
);

final saveCategoryUseCaseProvider = Provider<SaveCategoryUseCase>(
  (ref) => SaveCategoryUseCase(ref.watch(catalogRepositoryProvider)),
);

final saveProductUseCaseProvider = Provider<SaveProductUseCase>(
  (ref) => SaveProductUseCase(ref.watch(catalogRepositoryProvider)),
);

final archiveProductUseCaseProvider = Provider<ArchiveProductUseCase>(
  (ref) => ArchiveProductUseCase(ref.watch(catalogRepositoryProvider)),
);

final adjustStockUseCaseProvider = Provider<AdjustStockUseCase>(
  (ref) => AdjustStockUseCase(ref.watch(catalogRepositoryProvider)),
);

final categoriesStreamProvider = StreamProvider<List<Category>>(
  (ref) => ref.watch(catalogRepositoryProvider).watchCategories(),
);

final activeProductsStreamProvider = StreamProvider<List<Product>>(
  (ref) => ref.watch(catalogRepositoryProvider).watchActiveProducts(),
);

final productMovementsStreamProvider =
    StreamProvider.family<List<StockMovement>, int>(
  (ref, productId) =>
      ref.watch(catalogRepositoryProvider).watchMovementsForProduct(productId),
);
