import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:negocios_jm/core/widgets/debt_progress_bar.dart';
import 'package:negocios_jm/features/debts/domain/debt.dart';
import 'package:negocios_jm/features/debts/domain/debts_repository.dart';
import 'package:negocios_jm/features/debts/presentation/debts_providers.dart';
import 'package:negocios_jm/features/debts/presentation/debts_screen.dart';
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

class _FakeDebtsRepo implements DebtsRepository {
  _FakeDebtsRepo(this._summaries);

  final List<CustomerDebtSummary> _summaries;

  @override
  Future<void> archiveCustomer(int customerId) async {}

  @override
  Future<List<CustomerDebtSummary>> getActiveCustomerSummaries() async =>
      _summaries;

  @override
  Future<List<CustomerDebtSaleEntry>> getCreditSalesForCustomer(
    int customerId,
  ) async =>
      const [];

  @override
  Future<CustomerDebtSummary?> getCustomerSummary(int customerId) async =>
      _summaries.where((s) => s.customer.id == customerId).firstOrNull;

  @override
  Future<List<DebtPayment>> getPaymentsForCustomer(int customerId) async =>
      const [];

  @override
  Future<DebtPayment> registerPayment({
    required int customerId,
    required double amount,
    required String paymentMethod,
    String? note,
    DateTime? now,
  }) =>
      throw UnimplementedError();

  @override
  Future<DebtCustomer> saveCustomer({
    int? id,
    required String name,
    String? phone,
    DateTime? now,
  }) =>
      throw UnimplementedError();

  @override
  Stream<List<CustomerDebtSummary>> watchActiveCustomerSummaries() =>
      Stream.value(_summaries);

  @override
  Stream<List<DebtPayment>> watchPaymentsForCustomer(int customerId) =>
      Stream.value(const []);
}

void main() {
  testWidgets('muestra DebtProgressBar y filtra Con deuda vs Todos',
      (tester) async {
    final summaries = [
      CustomerDebtSummary(
        customer: DebtCustomer(
          id: 1,
          name: 'Carlos',
          phone: null,
          isActive: true,
          createdAt: DateTime(2026),
        ),
        totalCharged: 10,
        totalPaid: 4,
      ),
      CustomerDebtSummary(
        customer: DebtCustomer(
          id: 2,
          name: 'Ana',
          phone: null,
          isActive: true,
          createdAt: DateTime(2026),
        ),
        totalCharged: 8,
        totalPaid: 8,
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(_FakeSettingsRepo()),
          debtsRepositoryProvider.overrideWithValue(_FakeDebtsRepo(summaries)),
        ],
        child: const MaterialApp(home: DebtsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Carlos'), findsOneWidget);
    expect(find.text('Ana'), findsNothing);
    expect(find.byType(DebtProgressBar), findsWidgets);

    await tester.tap(find.text('Todos (2)'));
    await tester.pumpAndSettle();
    expect(find.text('Ana'), findsOneWidget);
  });
}
