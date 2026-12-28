import 'package:negocios_jm/core/errors/domain_exception.dart';

class DebtCustomer {
  const DebtCustomer({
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

  static (String name, String? phone) validate({
    required String name,
    String? phone,
  }) {
    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      throw const DomainException(
        'Escribe el nombre del cliente.',
        field: 'name',
      );
    }
    if (cleanName.length > maxNameLength) {
      throw const DomainException(
        'El nombre no puede superar $maxNameLength caracteres.',
        field: 'name',
      );
    }
    final trimmedPhone = phone?.trim() ?? '';
    if (trimmedPhone.length > maxPhoneLength) {
      throw const DomainException(
        'El teléfono no puede superar $maxPhoneLength caracteres.',
        field: 'phone',
      );
    }
    return (cleanName, trimmedPhone.isEmpty ? null : trimmedPhone);
  }
}

class DebtPayment {
  const DebtPayment({
    required this.id,
    required this.customerId,
    required this.amount,
    required this.paymentMethod,
    required this.note,
    required this.createdAt,
  });

  static const int maxNoteLength = 120;

  final int id;
  final int customerId;
  final double amount;
  final String paymentMethod;
  final String? note;
  final DateTime createdAt;

  static void validatePayment({
    required double amount,
    required double pendingBalance,
    String? note,
  }) {
    if (amount <= 0 || amount.isNaN || amount.isInfinite) {
      throw const DomainException(
        'El abono debe ser mayor a 0.',
        field: 'amount',
      );
    }
    if (amount > pendingBalance + 0.0001) {
      throw DomainException(
        'El abono no puede superar el saldo pendiente (${pendingBalance.toStringAsFixed(2)}).',
        field: 'amount',
      );
    }
    final cleanNote = note?.trim() ?? '';
    if (cleanNote.length > maxNoteLength) {
      throw const DomainException(
        'La nota no puede superar $maxNoteLength caracteres.',
        field: 'note',
      );
    }
  }
}

class CustomerDebtSaleEntry {
  const CustomerDebtSaleEntry({
    required this.saleId,
    required this.totalAmount,
    required this.paidAtSale,
    required this.debtAmount,
    required this.createdAt,
  });

  final int saleId;
  final double totalAmount;
  final double paidAtSale;
  final double debtAmount;
  final DateTime createdAt;
}

class CustomerDebtSummary {
  const CustomerDebtSummary({
    required this.customer,
    required this.totalCharged,
    required this.totalPaid,
  });

  final DebtCustomer customer;
  final double totalCharged;
  final double totalPaid;

  double get pendingBalance {
    final raw = totalCharged - totalPaid;
    return raw < 0.0001 ? 0 : double.parse(raw.toStringAsFixed(2));
  }

  bool get hasPendingDebt => pendingBalance > 0;
}
