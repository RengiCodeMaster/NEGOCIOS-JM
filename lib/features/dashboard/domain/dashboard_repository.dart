import 'package:negocios_jm/features/dashboard/domain/dashboard_summary.dart';

abstract interface class DashboardRepository {
  Stream<DashboardSummary> watchSummary(
    DashboardPeriod period, {
    DateTime? now,
  });

  Future<DashboardSummary> getSummary(
    DashboardPeriod period, {
    DateTime? now,
  });
}
