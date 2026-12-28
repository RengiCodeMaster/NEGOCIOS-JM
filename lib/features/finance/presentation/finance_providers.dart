import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:negocios_jm/features/finance/domain/cash_movement.dart';
import 'package:negocios_jm/features/finance/domain/finance_repository.dart';
import 'package:negocios_jm/features/finance/domain/save_cash_movement_use_case.dart';

/// Sobrescrito en la raíz (`lib/app/di/app_providers.dart`).
final financeRepositoryProvider = Provider<FinanceRepository>(
  (ref) => throw UnimplementedError(
    'financeRepositoryProvider debe sobrescribirse en ProviderScope.',
  ),
);

final saveCashMovementUseCaseProvider = Provider<SaveCashMovementUseCase>(
  (ref) => SaveCashMovementUseCase(ref.watch(financeRepositoryProvider)),
);

final cashMovementsStreamProvider = StreamProvider<List<CashMovement>>(
  (ref) => ref.watch(financeRepositoryProvider).watchMovements(),
);
