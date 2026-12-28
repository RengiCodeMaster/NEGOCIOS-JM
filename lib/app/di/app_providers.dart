import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:negocios_jm/core/database/app_database.dart';
import 'package:negocios_jm/features/catalog/data/catalog_repository_impl.dart';
import 'package:negocios_jm/features/catalog/presentation/catalog_providers.dart';
import 'package:negocios_jm/features/dashboard/data/dashboard_repository_impl.dart';
import 'package:negocios_jm/features/dashboard/presentation/dashboard_providers.dart';
import 'package:negocios_jm/features/debts/data/debts_repository_impl.dart';
import 'package:negocios_jm/features/debts/presentation/debts_providers.dart';
import 'package:negocios_jm/features/finance/data/finance_repository_impl.dart';
import 'package:negocios_jm/features/finance/presentation/finance_providers.dart';
import 'package:negocios_jm/features/sales/data/sales_repository_impl.dart';
import 'package:negocios_jm/features/sales/presentation/sales_providers.dart';
import 'package:negocios_jm/features/settings/data/settings_repository_impl.dart';
import 'package:negocios_jm/features/settings/data/backup_repository_impl.dart';
import 'package:negocios_jm/features/settings/presentation/settings_providers.dart';

/// Punto único de composición que conecta `data` con `domain` vía Riverpod.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

List<Override> buildAppOverrides() {
  return [
    backupRepositoryProvider.overrideWith(
      (ref) => BackupRepositoryImpl(ref.watch(appDatabaseProvider)),
    ),
    settingsRepositoryProvider.overrideWith(
      (ref) => SettingsRepositoryImpl(ref.watch(appDatabaseProvider)),
    ),
    catalogRepositoryProvider.overrideWith(
      (ref) => CatalogRepositoryImpl(ref.watch(appDatabaseProvider)),
    ),
    salesRepositoryProvider.overrideWith(
      (ref) => SalesRepositoryImpl(ref.watch(appDatabaseProvider)),
    ),
    debtsRepositoryProvider.overrideWith(
      (ref) => DebtsRepositoryImpl(ref.watch(appDatabaseProvider)),
    ),
    financeRepositoryProvider.overrideWith(
      (ref) => FinanceRepositoryImpl(ref.watch(appDatabaseProvider)),
    ),
    dashboardRepositoryProvider.overrideWith(
      (ref) => DashboardRepositoryImpl(ref.watch(appDatabaseProvider)),
    ),
  ];
}
