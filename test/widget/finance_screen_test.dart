import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:negocios_jm/core/widgets/expense_donut_chart.dart';
import 'package:negocios_jm/features/finance/domain/cash_movement.dart';
import 'package:negocios_jm/features/finance/domain/finance_repository.dart';
import 'package:negocios_jm/features/finance/presentation/finance_providers.dart';
import 'package:negocios_jm/features/finance/presentation/finance_screen.dart';
import 'package:negocios_jm/features/settings/domain/business_settings.dart';
import 'package:negocios_jm/features/settings/domain/settings_repository.dart';
import 'package:negocios_jm/features/settings/presentation/settings_providers.dart';

class _FakeSettingsRepo implements SettingsRepository {
  final _s = BusinessSettings.defaults(now: DateTime(2026));

  @override
  Future<BusinessSettings> getSettings() async => _s;

  @override
  Future<void> saveSettings(BusinessSettings settings) async {}

  @override
  Stream<BusinessSettings> watchSettings() => Stream.value(_s);
}

class _FakeFinanceRepo implements FinanceRepository {
  _FakeFinanceRepo(this._items);

  final List<CashMovement> _items;

  @override
  Future<List<CashMovement>> getMovementsInRange({
    required DateTime start,
    required DateTime end,
  }) async =>
      _items;

  @override
  Future<CashMovement> saveMovement(CashMovement draft) async => draft;

  @override
  Stream<List<CashMovement>> watchMovements() => Stream.value(_items);
}

void main() {
  testWidgets('renderiza ExpenseDonutChart y porcentajes de gastos',
      (tester) async {
    final now = DateTime.now();
    final items = [
      CashMovement.validateDraft(
        id: 1,
        type: CashMovementType.gasto,
        category: 'Insumos',
        amount: 25,
        occurredAt: now,
      ),
      CashMovement.validateDraft(
        id: 2,
        type: CashMovementType.gasto,
        category: 'Envases',
        amount: 25,
        occurredAt: now,
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(_FakeSettingsRepo()),
          financeRepositoryProvider.overrideWithValue(_FakeFinanceRepo(items)),
        ],
        child: const MaterialApp(home: FinanceScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('¿En qué se fue mi plata?'), findsOneWidget);
    expect(find.byType(ExpenseDonutChart), findsOneWidget);
    expect(find.text('50%'), findsNWidgets(2));
  });
}
