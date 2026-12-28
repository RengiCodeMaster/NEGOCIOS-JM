import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:negocios_jm/features/sales/domain/create_sale_use_case.dart';
import 'package:negocios_jm/features/sales/domain/sale.dart';
import 'package:negocios_jm/features/sales/domain/sales_repository.dart';

/// Sobrescrito en la raíz (`lib/app/di/app_providers.dart`).
final salesRepositoryProvider = Provider<SalesRepository>(
  (ref) => throw UnimplementedError(
    'salesRepositoryProvider debe sobrescribirse en ProviderScope.',
  ),
);

final createSaleUseCaseProvider = Provider<CreateSaleUseCase>(
  (ref) => CreateSaleUseCase(ref.watch(salesRepositoryProvider)),
);

final customersStreamProvider = StreamProvider<List<Customer>>(
  (ref) => ref.watch(salesRepositoryProvider).watchCustomers(),
);
