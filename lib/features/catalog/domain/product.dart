import 'package:negocios_jm/core/errors/domain_exception.dart';

class Product {
  const Product({
    required this.id,
    required this.categoryId,
    required this.name,
    required this.unitCost,
    required this.salePrice,
    required this.unitLabel,
    required this.stockQuantity,
    required this.lowStockThreshold,
    required this.isActive,
    required this.updatedAt,
  });

  static const int maxNameLength = 60;
  static const int maxUnitLabelLength = 12;

  final int id;
  final int? categoryId;
  final String name;
  final double unitCost;
  final double salePrice;
  final String unitLabel;
  final int stockQuantity;
  final int? lowStockThreshold;
  final bool isActive;
  final DateTime updatedAt;

  /// Ganancia bruta por cada unidad vendida.
  double get unitProfit => salePrice - unitCost;

  int effectiveThreshold(int defaultThreshold) =>
      lowStockThreshold ?? defaultThreshold;

  bool isOutOfStock() => stockQuantity <= 0;

  bool isLowStock(int defaultThreshold) =>
      stockQuantity <= effectiveThreshold(defaultThreshold);

  static Product validateDraft({
    int id = 0,
    int? categoryId,
    required String name,
    required double unitCost,
    required double salePrice,
    required String unitLabel,
    required int stockQuantity,
    int? lowStockThreshold,
    bool isActive = true,
    DateTime? updatedAt,
  }) {
    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      throw const DomainException(
        'Escribe el nombre del producto.',
        field: 'name',
      );
    }
    if (cleanName.length > maxNameLength) {
      throw const DomainException(
        'El nombre no puede superar $maxNameLength caracteres.',
        field: 'name',
      );
    }
    if (unitCost < 0 || unitCost.isNaN || unitCost.isInfinite) {
      throw const DomainException(
        'El costo no puede ser negativo.',
        field: 'unitCost',
      );
    }
    if (salePrice <= 0 || salePrice.isNaN || salePrice.isInfinite) {
      throw const DomainException(
        'El precio de venta debe ser mayor a 0.',
        field: 'salePrice',
      );
    }
    final cleanUnit = unitLabel.trim();
    if (cleanUnit.isEmpty) {
      throw const DomainException(
        'Indica la unidad (ej. u., vaso, paq.).',
        field: 'unitLabel',
      );
    }
    if (cleanUnit.length > maxUnitLabelLength) {
      throw const DomainException(
        'La unidad no puede superar $maxUnitLabelLength caracteres.',
        field: 'unitLabel',
      );
    }
    if (stockQuantity < 0) {
      throw const DomainException(
        'El stock no puede ser negativo.',
        field: 'stockQuantity',
      );
    }
    if (lowStockThreshold != null && lowStockThreshold < 0) {
      throw const DomainException(
        'El aviso de stock bajo debe ser 0 o mayor.',
        field: 'lowStockThreshold',
      );
    }

    return Product(
      id: id,
      categoryId: categoryId,
      name: cleanName,
      unitCost: unitCost,
      salePrice: salePrice,
      unitLabel: cleanUnit,
      stockQuantity: stockQuantity,
      lowStockThreshold: lowStockThreshold,
      isActive: isActive,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }
}
