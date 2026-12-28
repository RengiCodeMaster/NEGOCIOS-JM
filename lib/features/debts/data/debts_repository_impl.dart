import 'dart:async';

import 'package:drift/drift.dart';
import 'package:negocios_jm/core/database/app_database.dart';
import 'package:negocios_jm/core/errors/domain_exception.dart';
import 'package:negocios_jm/features/debts/domain/debt.dart';
import 'package:negocios_jm/features/debts/domain/debts_repository.dart';

class DebtsRepositoryImpl implements DebtsRepository {
  const DebtsRepositoryImpl(this._db);

  final AppDatabase _db;

  @override
  Stream<List<CustomerDebtSummary>> watchActiveCustomerSummaries() {
    final controller = StreamController<List<CustomerDebtSummary>>();

    Future<void> emit() async {
      if (controller.isClosed) return;
      try {
        final data = await getActiveCustomerSummaries();
        if (!controller.isClosed) controller.add(data);
      } catch (error, stack) {
        if (!controller.isClosed) controller.addError(error, stack);
      }
    }

    final s1 = _db.select(_db.customerEntries).watch().listen((_) => emit());
    final s2 = _db.select(_db.saleEntries).watch().listen((_) => emit());
    final s3 = _db.select(_db.debtPaymentEntries).watch().listen((_) => emit());

    controller.onCancel = () async {
      await s1.cancel();
      await s2.cancel();
      await s3.cancel();
    };

    return controller.stream;
  }

  @override
  Future<List<CustomerDebtSummary>> getActiveCustomerSummaries() async {
    final customers = await (_db.select(_db.customerEntries)
          ..where((t) => t.isActive.equals(true))
          ..orderBy([(t) => OrderingTerm.asc(t.name)]))
        .get();

    final summaries = <CustomerDebtSummary>[];
    for (final c in customers) {
      summaries.add(await _computeSummary(c));
    }
    return summaries;
  }

  @override
  Future<CustomerDebtSummary?> getCustomerSummary(int customerId) async {
    final row = await (_db.select(_db.customerEntries)
          ..where((t) => t.id.equals(customerId)))
        .getSingleOrNull();
    if (row == null) return null;
    return _computeSummary(row);
  }

  Future<CustomerDebtSummary> _computeSummary(CustomerEntry customer) async {
    final sales = await (_db.select(_db.saleEntries)
          ..where((t) => t.customerId.equals(customer.id)))
        .get();
    final payments = await (_db.select(_db.debtPaymentEntries)
          ..where((t) => t.customerId.equals(customer.id)))
        .get();

    final totalCharged =
        sales.fold<double>(0, (sum, s) => sum + s.debtAmount);
    final totalPaid = payments.fold<double>(0, (sum, p) => sum + p.amount);

    return CustomerDebtSummary(
      customer: _mapCustomer(customer),
      totalCharged: double.parse(totalCharged.toStringAsFixed(2)),
      totalPaid: double.parse(totalPaid.toStringAsFixed(2)),
    );
  }

  @override
  Future<DebtCustomer> saveCustomer({
    int? id,
    required String name,
    String? phone,
    DateTime? now,
  }) async {
    final timestamp = now ?? DateTime.now();
    if (id == null) {
      final newId = await _db.into(_db.customerEntries).insert(
            CustomerEntriesCompanion.insert(
              name: name,
              phone: Value(phone),
              isActive: const Value(true),
              createdAt: timestamp,
            ),
          );
      return DebtCustomer(
        id: newId,
        name: name,
        phone: phone,
        isActive: true,
        createdAt: timestamp,
      );
    }

    await (_db.update(_db.customerEntries)..where((t) => t.id.equals(id))).write(
      CustomerEntriesCompanion(
        name: Value(name),
        phone: Value(phone),
      ),
    );
    final updated = await (_db.select(_db.customerEntries)
          ..where((t) => t.id.equals(id)))
        .getSingle();
    return _mapCustomer(updated);
  }

  @override
  Future<void> archiveCustomer(int customerId) async {
    await (_db.update(_db.customerEntries)
          ..where((t) => t.id.equals(customerId)))
        .write(
      const CustomerEntriesCompanion(isActive: Value(false)),
    );
  }

  @override
  Future<DebtPayment> registerPayment({
    required int customerId,
    required double amount,
    required String paymentMethod,
    String? note,
    DateTime? now,
  }) {
    final timestamp = now ?? DateTime.now();
    return _db.transaction(() async {
      final summary = await getCustomerSummary(customerId);
      if (summary == null) {
        throw const DomainException('No se encontró el cliente.');
      }
      // Doble comprobación dentro de la transacción para evitar sobrepagos.
      DebtPayment.validatePayment(
        amount: amount,
        pendingBalance: summary.pendingBalance,
        note: note,
      );

      final id = await _db.into(_db.debtPaymentEntries).insert(
            DebtPaymentEntriesCompanion.insert(
              customerId: customerId,
              amount: amount,
              paymentMethod: paymentMethod,
              note: Value(note),
              createdAt: timestamp,
            ),
          );
      return DebtPayment(
        id: id,
        customerId: customerId,
        amount: amount,
        paymentMethod: paymentMethod,
        note: note,
        createdAt: timestamp,
      );
    });
  }

  @override
  Stream<List<DebtPayment>> watchPaymentsForCustomer(int customerId) {
    final query = _db.select(_db.debtPaymentEntries)
      ..where((t) => t.customerId.equals(customerId))
      ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
    return query.watch().map((rows) => rows.map(_mapPayment).toList());
  }

  @override
  Future<List<DebtPayment>> getPaymentsForCustomer(int customerId) async {
    final query = _db.select(_db.debtPaymentEntries)
      ..where((t) => t.customerId.equals(customerId))
      ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
    final rows = await query.get();
    return rows.map(_mapPayment).toList();
  }

  @override
  Future<List<CustomerDebtSaleEntry>> getCreditSalesForCustomer(
    int customerId,
  ) async {
    final query = _db.select(_db.saleEntries)
      ..where(
        (t) =>
            t.customerId.equals(customerId) & t.debtAmount.isBiggerThanValue(0),
      )
      ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
    final rows = await query.get();
    return rows
        .map(
          (r) => CustomerDebtSaleEntry(
            saleId: r.id,
            totalAmount: r.totalAmount,
            paidAtSale: r.paidAmount,
            debtAmount: r.debtAmount,
            createdAt: r.createdAt,
          ),
        )
        .toList();
  }

  DebtCustomer _mapCustomer(CustomerEntry row) => DebtCustomer(
        id: row.id,
        name: row.name,
        phone: row.phone,
        isActive: row.isActive,
        createdAt: row.createdAt,
      );

  DebtPayment _mapPayment(DebtPaymentEntry row) => DebtPayment(
        id: row.id,
        customerId: row.customerId,
        amount: row.amount,
        paymentMethod: row.paymentMethod,
        note: row.note,
        createdAt: row.createdAt,
      );
}
