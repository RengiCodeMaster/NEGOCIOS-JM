import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:negocios_jm/core/database/app_database.dart';
import 'package:negocios_jm/features/settings/data/settings_repository_impl.dart';
import 'package:negocios_jm/features/settings/domain/business_settings.dart';

void main() {
  late AppDatabase db;
  late SettingsRepositoryImpl repository;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repository = SettingsRepositoryImpl(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('inicializa valores por defecto en el primer arranque', () async {
    final settings = await repository.getSettings();
    expect(settings.businessName, 'Mi Negocio');
    expect(settings.currencySymbol, 'S/');
    expect(settings.defaultLowStockThreshold, 5);
  });

  test('persiste cambios de nombre, moneda y umbral en SQLite', () async {
    final updated = BusinessSettings.validated(
      businessName: 'Chupetes María',
      currencySymbol: '\$',
      defaultLowStockThreshold: 4,
      updatedAt: DateTime(2026, 12, 25),
    );
    await repository.saveSettings(updated);

    final reloaded = await repository.getSettings();
    expect(reloaded.businessName, 'Chupetes María');
    expect(reloaded.currencySymbol, '\$');
    expect(reloaded.defaultLowStockThreshold, 4);
  });
}
