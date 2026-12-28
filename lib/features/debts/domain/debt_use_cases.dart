import 'package:negocios_jm/core/errors/domain_exception.dart';
import 'package:negocios_jm/features/debts/domain/debt.dart';
import 'package:negocios_jm/features/debts/domain/debts_repository.dart';

class SaveCustomerUseCase {
  const SaveCustomerUseCase(this._repository);

  final DebtsRepository _repository;

  Future<DebtCustomer> call({
    int? id,
    required String name,
    String? phone,
    DateTime? now,
  }) {
    final (cleanName, cleanPhone) = DebtCustomer.validate(
      name: name,
      phone: phone,
    );
    return _repository.saveCustomer(
      id: id,
      name: cleanName,
      phone: cleanPhone,
      now: now,
    );
  }
}

class ArchiveCustomerUseCase {
  const ArchiveCustomerUseCase(this._repository);

  final DebtsRepository _repository;

  Future<void> call(int customerId) => _repository.archiveCustomer(customerId);
}

class RegisterDebtPaymentUseCase {
  const RegisterDebtPaymentUseCase(this._repository);

  final DebtsRepository _repository;

  Future<DebtPayment> call({
    required int customerId,
    required double amount,
    required String paymentMethod,
    String? note,
    DateTime? now,
  }) async {
    final summary = await _repository.getCustomerSummary(customerId);
    if (summary == null) {
      throw const DomainException('No se encontró el cliente.');
    }
    DebtPayment.validatePayment(
      amount: amount,
      pendingBalance: summary.pendingBalance,
      note: note,
    );
    final cleanNote = (note == null || note.trim().isEmpty) ? null : note.trim();
    return _repository.registerPayment(
      customerId: customerId,
      amount: double.parse(amount.toStringAsFixed(2)),
      paymentMethod: paymentMethod,
      note: cleanNote,
      now: now,
    );
  }
}
