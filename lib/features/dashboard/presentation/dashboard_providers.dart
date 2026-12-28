import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:negocios_jm/features/dashboard/domain/dashboard_repository.dart';
import 'package:negocios_jm/features/dashboard/domain/dashboard_summary.dart';

/// Sobrescrito en la raíz (`lib/app/di/app_providers.dart`).
final dashboardRepositoryProvider = Provider<DashboardRepository>(
  (ref) => throw UnimplementedError(
    'dashboardRepositoryProvider debe sobrescribirse en ProviderScope.',
  ),
);

final dashboardSummaryProvider =
    StreamProvider.family<DashboardSummary, DashboardPeriod>(
  (ref, period) => ref.watch(dashboardRepositoryProvider).watchSummary(period),
);
