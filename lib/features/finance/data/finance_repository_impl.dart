import 'package:drift/drift.dart';
import 'package:negocios_jm/core/database/app_database.dart';
import 'package:negocios_jm/features/finance/domain/cash_movement.dart';
import 'package:negocios_jm/features/finance/domain/finance_repository.dart';

class FinanceRepositoryImpl implements FinanceRepository {
  const FinanceRepositoryImpl(this._db);

  final AppDatabase _db;

  @override
  Stream<List<CashMovement>> watchMovements() {
    final query = _db.select(_db.cashMovementEntries)
      ..orderBy([(t) => OrderingTerm.desc(t.occurredAt)]);
    return query.watch().map((rows) => rows.map(_map).toList());
  }

  @override
  Future<List<CashMovement>> getMovementsInRange({
    required DateTime start,
    required DateTime end,
  }) async {
    final query = _db.select(_db.cashMovementEntries)
      ..where(
        (t) =>
            t.occurredAt.isBiggerOrEqualValue(start) &
            t.occurredAt.isSmallerThanValue(end),
      )
      ..orderBy([(t) => OrderingTerm.desc(t.occurredAt)]);
    final rows = await query.get();
    return rows.map(_map).toList();
  }

  @override
  Future<CashMovement> saveMovement(CashMovement draft) async {
    if (draft.id == 0) {
      final id = await _db.into(_db.cashMovementEntries).insert(
            CashMovementEntriesCompanion.insert(
              type: draft.type.dbValue,
              category: draft.category,
              amount: draft.amount,
              note: Value(draft.note),
              occurredAt: draft.occurredAt,
              createdAt: draft.createdAt,
            ),
          );
      return CashMovement(
        id: id,
        type: draft.type,
        category: draft.category,
        amount: draft.amount,
        note: draft.note,
        occurredAt: draft.occurredAt,
        createdAt: draft.createdAt,
      );
    }

    await (_db.update(_db.cashMovementEntries)
          ..where((t) => t.id.equals(draft.id)))
        .write(
      CashMovementEntriesCompanion(
        type: Value(draft.type.dbValue),
        category: Value(draft.category),
        amount: Value(draft.amount),
        note: Value(draft.note),
        occurredAt: Value(draft.occurredAt),
      ),
    );
    return draft;
  }

  CashMovement _map(CashMovementEntry row) => CashMovement(
        id: row.id,
        type: CashMovementType.fromDb(row.type),
        category: row.category,
        amount: row.amount,
        note: row.note,
        occurredAt: row.occurredAt,
        createdAt: row.createdAt,
      );
}
