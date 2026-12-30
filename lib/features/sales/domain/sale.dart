import 'package:negocios_jm/core/errors/domain_exception.dart';

enum SaleType {
  contado('contado', 'Contado'),
  fiado('fiado', 'Fiado');

  const SaleType(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static SaleType fromDb(String value) {
    return SaleType.values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => SaleType.contado,
    );
  }
}

enum PaymentMethod {
  efectivo('efectivo', 'Efectivo'),
  yapePlin('yape_plin', 'Yape / Plin'),
  otro('otro', 'Otro');

  const PaymentMethod(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static PaymentMethod fromDb(String value) {
    return PaymentMethod.values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => PaymentMethod.efectivo,
    );
  }
}

class Customer {
  const Customer({
    required this.id,
    required this.name,
    required this.phone,
    required this.isActive,
    required this.createdAt,
  });

  static const int maxNameLength = 60;
  static const int maxPhoneLength = 20;

  final int id;
  final String name;
  final String? phone;
  final bool isActive;
  final DateTime createdAt;

  static String validateName(String raw) {
    final clean = raw.trim();
    if (clean.isEmpty) {
      throw const DomainException(
        'Escribe el nombre del cliente.',
        field: 'customerName',
      );
    }
    if (clean.length > maxNameLength) {
      throw const DomainException(
        'El nombre del cliente no puede superar $maxNameLength caracteres.',
        field: 'customerName',
      );
    }
    return clean;
  }
}

class SaleItemDraft {
  const SaleItemDraft({
    required this.productId,
    required this.productName,
    required this.unitLabel,
    required this.unitCostAtSale,
    required this.salePriceAtSale,
    required this.availableStock,
    required this.quantity,
  });

  final int productId;
  final String productName;
  final String unitLabel;
  final double unitCostAtSale;
  final double salePriceAtSale;
  final int availableStock;
  final int quantity;

  double get subtotal =>
      double.parse((salePriceAtSale * quantity).toStringAsFixed(2));
  double get estimatedProfit => (salePriceAtSale - unitCostAtSale) * quantity;
  bool get exceedsStock => quantity > availableStock;
}

class StockWarning {
  const StockWarning({
    required this.productId,
    required this.productName,
    required this.unitLabel,
    required this.availableStock,
    required this.requestedQuantity,
  });

  final int productId;
  final String productName;
  final String unitLabel;
  final int availableStock;
  final int requestedQuantity;
}

class ValidatedSaleDraft {
  const ValidatedSaleDraft({
    required this.type,
    required this.paymentMethod,
    required this.customerId,
    required this.newCustomerName,
    required this.newCustomerPhone,
    required this.items,
    required this.totalAmount,
    required this.paidAmount,
    required this.debtAmount,
    required this.note,
    required this.createdAt,
  });

  final SaleType type;
  final PaymentMethod paymentMethod;
  final int? customerId;
  final String? newCustomerName;
  final String? newCustomerPhone;
  final List<SaleItemDraft> items;
  final double totalAmount;
  final double paidAmount;
  final double debtAmount;
  final String? note;
  final DateTime createdAt;

  static ValidatedSaleDraft validate({
    required SaleType requestedType,
    required PaymentMethod paymentMethod,
    int? customerId,
    String? newCustomerName,
    String? newCustomerPhone,
    required List<SaleItemDraft> items,
    double initialPayment = 0,
    String? note,
    DateTime? now,
  }) {
    if (items.isEmpty) {
      throw const DomainException(
        'Agrega al menos un producto para registrar la venta.',
        field: 'items',
      );
    }

    double total = 0;
    for (final item in items) {
      if (item.quantity <= 0) {
        throw DomainException(
          'La cantidad de "${item.productName}" debe ser mayor a 0.',
          field: 'quantity',
        );
      }
      if (!item.salePriceAtSale.isFinite || item.salePriceAtSale <= 0) {
        throw DomainException(
          'El precio de "${item.productName}" debe ser mayor a 0.',
          field: 'salePrice',
        );
      }
      if (!item.unitCostAtSale.isFinite || item.unitCostAtSale < 0) {
        throw DomainException(
          'El costo de "${item.productName}" no puede ser negativo.',
          field: 'unitCost',
        );
      }
      total += item.subtotal;
    }
    if (!total.isFinite) {
      throw const DomainException(
        'El total de la venta no es válido.',
        field: 'items',
      );
    }
    total = double.parse(total.toStringAsFixed(2));
    if (total <= 0) {
      throw const DomainException(
        'El total de la venta debe ser mayor a cero.',
        field: 'items',
      );
    }

    final cleanNote = (note == null || note.trim().isEmpty) ? null : note.trim();
    if (cleanNote != null && cleanNote.length > 140) {
      throw const DomainException(
        'La nota no puede superar 140 caracteres.',
        field: 'note',
      );
    }

    double paid = total;
    double debt = 0;
    SaleType effectiveType = SaleType.contado;
    int? resolvedCustomerId = customerId;
    String? resolvedNewCustomerName;
    String? resolvedNewCustomerPhone;

    if (requestedType == SaleType.fiado) {
      if (initialPayment < 0 ||
          initialPayment.isNaN ||
          initialPayment.isInfinite) {
        throw const DomainException(
          'El pago inicial no puede ser negativo.',
          field: 'initialPayment',
        );
      }
      if (initialPayment > total) {
        throw const DomainException(
          'El pago inicial no puede superar el total de la venta.',
          field: 'initialPayment',
        );
      }

      final hasExistingCustomer = customerId != null && customerId > 0;
      final trimmedNewName = newCustomerName?.trim() ?? '';
      if (!hasExistingCustomer && trimmedNewName.isEmpty) {
        throw const DomainException(
          'Selecciona o crea un cliente para registrar un fiado.',
          field: 'customer',
        );
      }

      if (!hasExistingCustomer) {
        resolvedCustomerId = null;
        resolvedNewCustomerName = Customer.validateName(trimmedNewName);
        final trimmedPhone = newCustomerPhone?.trim() ?? '';
        if (trimmedPhone.length > Customer.maxPhoneLength) {
          throw const DomainException(
            'El teléfono no puede superar ${Customer.maxPhoneLength} caracteres.',
            field: 'customerPhone',
          );
        }
        resolvedNewCustomerPhone = trimmedPhone.isEmpty ? null : trimmedPhone;
      }

      final roundedPayment = double.parse(initialPayment.toStringAsFixed(2));
      // La condición de fiado usa la misma precisión que el importe guardado.
      if (roundedPayment == total) {
        effectiveType = SaleType.contado;
        paid = total;
        debt = 0;
      } else {
        effectiveType = SaleType.fiado;
        paid = roundedPayment;
        debt = total - roundedPayment;
      }
    }

    return ValidatedSaleDraft(
      type: effectiveType,
      paymentMethod: paymentMethod,
      customerId: resolvedCustomerId,
      newCustomerName: resolvedNewCustomerName,
      newCustomerPhone: resolvedNewCustomerPhone,
      items: List.unmodifiable(items),
      totalAmount: total,
      paidAmount: paid,
      debtAmount: double.parse(debt.toStringAsFixed(2)),
      note: cleanNote,
      createdAt: now ?? DateTime.now(),
    );
  }
}

class SaleItem {
  const SaleItem({
    required this.id,
    required this.saleId,
    required this.productId,
    required this.productName,
    required this.unitLabel,
    required this.unitCostAtSale,
    required this.salePriceAtSale,
    required this.quantity,
    required this.subtotal,
  });

  final int id;
  final int saleId;
  final int productId;
  final String productName;
  final String unitLabel;
  final double unitCostAtSale;
  final double salePriceAtSale;
  final int quantity;
  final double subtotal;
}

class Sale {
  const Sale({
    required this.id,
    required this.type,
    required this.paymentMethod,
    required this.customerId,
    required this.totalAmount,
    required this.paidAmount,
    required this.debtAmount,
    required this.note,
    required this.createdAt,
    required this.items,
  });

  final int id;
  final SaleType type;
  final PaymentMethod paymentMethod;
  final int? customerId;
  final double totalAmount;
  final double paidAmount;
  final double debtAmount;
  final String? note;
  final DateTime createdAt;
  final List<SaleItem> items;
}
