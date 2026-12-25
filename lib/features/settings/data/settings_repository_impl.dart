import 'package:drift/drift.dart';
import 'package:negocios_jm/core/database/app_database.dart';
import 'package:negocios_jm/features/settings/domain/business_settings.dart';
import 'package:negocios_jm/features/settings/domain/settings_repository.dart';

class SettingsRepositoryImpl implements SettingsRepository {
  const SettingsRepositoryImpl(this._db);

  final AppDatabase _db;
  static const int _singletonId = 1;

  @override
  Future<BusinessSettings> getSettings() async {
    final row = await (_db.select(_db.businessSettingsEntries)
          ..where((t) => t.id.equals(_singletonId)))
        .getSingleOrNull();
    if (row == null) {
      final defaults = BusinessSettings.defaults();
      await saveSettings(defaults);
      return defaults;
    }
    return _mapRow(row);
  }

  @override
  Stream<BusinessSettings> watchSettings() {
    final query = _db.select(_db.businessSettingsEntries)
      ..where((t) => t.id.equals(_singletonId));
    return query.watchSingleOrNull().map((row) {
      if (row == null) {
        return BusinessSettings.defaults();
      }
      return _mapRow(row);
    });
  }

  @override
  Future<void> saveSettings(BusinessSettings settings) async {
    await _db.into(_db.businessSettingsEntries).insertOnConflictUpdate(
          BusinessSettingsEntriesCompanion(
            id: const Value(_singletonId),
            businessName: Value(settings.businessName),
            currencySymbol: Value(settings.currencySymbol),
            defaultLowStockThreshold: Value(settings.defaultLowStockThreshold),
            updatedAt: Value(settings.updatedAt),
          ),
        );
  }

  BusinessSettings _mapRow(BusinessSettingsEntry row) {
    return BusinessSettings(
      businessName: row.businessName,
      currencySymbol: row.currencySymbol,
      defaultLowStockThreshold: row.defaultLowStockThreshold,
      updatedAt: row.updatedAt,
    );
  }
}
