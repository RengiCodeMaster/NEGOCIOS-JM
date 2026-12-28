import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:negocios_jm/features/debts/domain/debt.dart';
import 'package:negocios_jm/features/debts/domain/debt_use_cases.dart';
import 'package:negocios_jm/features/debts/domain/debts_repository.dart';

/// Sobrescrito en la raíz (`lib/app/di/app_providers.dart`).
final debtsRepositoryProvider = Provider<DebtsRepository>(
  (ref) => throw UnimplementedError(
    'debtsRepositoryProvider debe sobrescribirse en ProviderScope.',
  ),
);

final saveCustomerUseCaseProvider = Provider<SaveCustomerUseCase>(
  (ref) => SaveCustomerUseCase(ref.watch(debtsRepositoryProvider)),
);

final archiveCustomerUseCaseProvider = Provider<ArchiveCustomerUseCase>(
  (ref) => ArchiveCustomerUseCase(ref.watch(debtsRepositoryProvider)),
);

final registerDebtPaymentUseCaseProvider = Provider<RegisterDebtPaymentUseCase>(
  (ref) => RegisterDebtPaymentUseCase(ref.watch(debtsRepositoryProvider)),
);

final customerDebtSummariesStreamProvider =
    StreamProvider<List<CustomerDebtSummary>>(
  (ref) => ref.watch(debtsRepositoryProvider).watchActiveCustomerSummaries(),
);

final customerPaymentsStreamProvider =
    StreamProvider.family<List<DebtPayment>, int>(
  (ref, customerId) =>
      ref.watch(debtsRepositoryProvider).watchPaymentsForCustomer(customerId),
);
