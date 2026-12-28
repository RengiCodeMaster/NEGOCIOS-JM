import 'package:negocios_jm/features/sales/domain/sale.dart';

abstract interface class SalesRepository {
  Stream<List<Customer>> watchCustomers();
  Future<List<Customer>> getCustomers();
  Future<Sale> createSale(ValidatedSaleDraft draft);
  Future<Sale?> getSaleById(int saleId);
  Future<List<Sale>> getRecentSales({int limit = 20});
}
