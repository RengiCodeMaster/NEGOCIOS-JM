import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:negocios_jm/core/database/app_database.dart';
import 'package:negocios_jm/features/finance/data/finance_repository_impl.dart';
import 'package:negocios_jm/features/finance/domain/cash_movement.dart';

void main() {
  late AppDatabase db;
  late FinanceRepositoryImpl repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = FinanceRepositoryImpl(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('guarda movimientos y filtra correctamente por rango de fechas',
      () async {
    await repo.saveMovement(
      CashMovement.validateDraft(
        type: CashMovementType.gasto,
        category: 'Insumos',
        amount: 25,
        occurredAt: DateTime(2026, 12, 20),
      ),
    );
    await repo.saveMovement(
      CashMovement.validateDraft(
        type: CashMovementType.gasto,
        category: 'Envases',
        amount: 15,
        occurredAt: DateTime(2026, 12, 27),
      ),
    );
    await repo.saveMovement(
      CashMovement.validateDraft(
        type: CashMovementType.ingresoExtra,
        category: 'Encargo',
        amount: 40,
        occurredAt: DateTime(2026, 12, 27),
      ),
    );

    final recent = await repo.getMovementsInRange(
      start: DateTime(2026, 12, 25),
      end: DateTime(2026, 12, 28),
    );
    expect(recent, hasLength(2));
  });
}
