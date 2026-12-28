import 'package:negocios_jm/features/sales/domain/sale.dart';
import 'package:negocios_jm/features/sales/domain/sales_repository.dart';

sealed class CreateSaleResult {
  const CreateSaleResult();
}

class SaleNeedsStockConfirmation extends CreateSaleResult {
  const SaleNeedsStockConfirmation(this.warnings);

  final List<StockWarning> warnings;
}

class SaleCreated extends CreateSaleResult {
  const SaleCreated(this.sale);

  final Sale sale;
}

class CreateSaleUseCase {
  const CreateSaleUseCase(this._repository);

  final SalesRepository _repository;

  Future<CreateSaleResult> call({
    required SaleType type,
    required PaymentMethod paymentMethod,
    int? customerId,
    String? newCustomerName,
    String? newCustomerPhone,
    required List<SaleItemDraft> items,
    double initialPayment = 0,
    String? note,
    bool confirmStockShortage = false,
    DateTime? now,
  }) async {
    final validated = ValidatedSaleDraft.validate(
      requestedType: type,
      paymentMethod: paymentMethod,
      customerId: customerId,
      newCustomerName: newCustomerName,
      newCustomerPhone: newCustomerPhone,
      items: items,
      initialPayment: initialPayment,
      note: note,
      now: now,
    );

    if (!confirmStockShortage) {
      final warnings = validated.items
          .where((item) => item.exceedsStock)
          .map(
            (item) => StockWarning(
              productId: item.productId,
              productName: item.productName,
              unitLabel: item.unitLabel,
              availableStock: item.availableStock,
              requestedQuantity: item.quantity,
            ),
          )
          .toList();
      if (warnings.isNotEmpty) {
        return SaleNeedsStockConfirmation(warnings);
      }
    }

    final sale = await _repository.createSale(validated);
    return SaleCreated(sale);
  }
}
