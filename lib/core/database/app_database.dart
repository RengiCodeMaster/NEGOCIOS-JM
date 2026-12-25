import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

/// Tabla de configuración única del negocio (id = 1).
class BusinessSettingsEntries extends Table {
  @override
  String get tableName => 'business_settings';

  IntColumn get id => integer()();
  TextColumn get businessName => text().withLength(min: 1, max: 60)();
  TextColumn get currencySymbol => text().withLength(min: 1, max: 5)();
  IntColumn get defaultLowStockThreshold => integer().withDefault(const Constant(5))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DriftDatabase(tables: [BusinessSettingsEntries])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  /// Constructor para pruebas de integración con SQLite en memoria.
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await into(businessSettingsEntries).insert(
            BusinessSettingsEntriesCompanion.insert(
              id: const Value(1),
              businessName: 'Mi Negocio',
              currencySymbol: 'S/',
              defaultLowStockThreshold: const Value(5),
              updatedAt: DateTime.now(),
            ),
          );
        },
      );
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'negocios_jm.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
