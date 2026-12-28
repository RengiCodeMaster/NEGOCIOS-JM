import 'package:negocios_jm/features/finance/domain/cash_movement.dart';

abstract interface class FinanceRepository {
  Stream<List<CashMovement>> watchMovements();
  Future<List<CashMovement>> getMovementsInRange({
    required DateTime start,
    required DateTime end,
  });
  Future<CashMovement> saveMovement(CashMovement draft);
}
