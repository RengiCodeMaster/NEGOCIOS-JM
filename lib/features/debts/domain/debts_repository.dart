import 'package:negocios_jm/features/debts/domain/debt.dart';

abstract interface class DebtsRepository {
  Stream<List<CustomerDebtSummary>> watchActiveCustomerSummaries();
  Future<List<CustomerDebtSummary>> getActiveCustomerSummaries();
  Future<CustomerDebtSummary?> getCustomerSummary(int customerId);
  Future<DebtCustomer> saveCustomer({
    int? id,
    required String name,
    String? phone,
    DateTime? now,
  });
  Future<void> archiveCustomer(int customerId);
  Future<DebtPayment> registerPayment({
    required int customerId,
    required double amount,
    required String paymentMethod,
    String? note,
    DateTime? now,
  });
  Stream<List<DebtPayment>> watchPaymentsForCustomer(int customerId);
  Future<List<DebtPayment>> getPaymentsForCustomer(int customerId);
  Future<List<CustomerDebtSaleEntry>> getCreditSalesForCustomer(int customerId);
}
