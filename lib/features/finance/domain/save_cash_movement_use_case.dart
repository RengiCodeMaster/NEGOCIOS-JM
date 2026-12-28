import 'package:negocios_jm/features/finance/domain/cash_movement.dart';
import 'package:negocios_jm/features/finance/domain/finance_repository.dart';

class SaveCashMovementUseCase {
  const SaveCashMovementUseCase(this._repository);

  final FinanceRepository _repository;

  Future<CashMovement> call({
    int? id,
    required CashMovementType type,
    required String category,
    required double amount,
    String? note,
    DateTime? occurredAt,
    DateTime? now,
  }) {
    final draft = CashMovement.validateDraft(
      id: id ?? 0,
      type: type,
      category: category,
      amount: amount,
      note: note,
      occurredAt: occurredAt,
      createdAt: now,
    );
    return _repository.saveMovement(draft);
  }
}
