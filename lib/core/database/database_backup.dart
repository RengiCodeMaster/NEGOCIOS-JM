import 'dart:io';

import 'package:negocios_jm/core/database/app_database.dart';

/// Only app-owned temporary files are attached, never the selected URI.
class DatabaseBackup {
  const DatabaseBackup(this.db);

  final AppDatabase db;

  // Parents first. Never use identifiers supplied by an imported database.
  static const _tables = [
    'business_settings',
    'categories',
    'products',
    'stock_movements',
    'customers',
    'sales',
    'sale_items',
    'debt_payments',
    'cash_movements',
    'sqlite_sequence',
  ];

  Future<void> _attached(File file, Future<void> Function() run) async {
    if (!await file.exists() || await file.length() < 100) {
      throw const FormatException();
    }
    await db.customStatement('PRAGMA trusted_schema = OFF');
    await db.customStatement('ATTACH DATABASE ? AS incoming', [file.path]);
    try {
      await run();
    } finally {
      await db.customStatement('DETACH DATABASE incoming');
    }
  }

  Future<void> _check(String schema) async {
    final integrity = await db.customSelect('PRAGMA $schema.integrity_check').get();
    final broken = await db.customSelect('PRAGMA $schema.foreign_key_check').get();
    if (integrity.length != 1 ||
        integrity.single.data.values.single != 'ok' ||
        broken.isNotEmpty) {
      throw const FormatException();
    }
  }

  Future<void> _validate() async {
    final version = await db.customSelect('PRAGMA incoming.user_version').getSingle();
    if (version.data.values.single != db.schemaVersion) {
      throw const FormatException();
    }
    // Compare both directions, including constraints, views and triggers.
    const objects = 'type, name, tbl_name, sql';
    for (final pair in [('main', 'incoming'), ('incoming', 'main')]) {
      final diff = await db.customSelect(
        'SELECT $objects FROM ${pair.$1}.sqlite_master '
        'EXCEPT SELECT $objects FROM ${pair.$2}.sqlite_master LIMIT 1',
      ).get();
      if (diff.isNotEmpty) throw const FormatException();
    }
    await _check('incoming');
    final settings = await db.customSelect(
      'SELECT id FROM incoming.business_settings LIMIT 2',
    ).get();
    if (settings.length != 1 || settings.single.data['id'] != 1) {
      throw const FormatException();
    }
  }

  Future<void> snapshot(File target) async {
    // Includes committed data still in the write-ahead log.
    await db.customStatement('VACUUM main INTO ?', [target.path]);
    await validate(target);
  }

  Future<void> validate(File file) => _attached(file, _validate);

  Future<void> restore(File source, File recovery) async {
    await snapshot(recovery);
    await _attached(source, () async {
      // The active file stays in place. SQLite's journal also handles a
      // process death before commit. All Drift readers refresh on success.
      await db.transaction(() async {
        await _validate();
        for (final table in _tables.reversed) {
          await db.customStatement('DELETE FROM main.$table');
        }
        for (final table in _tables) {
          await db.customStatement(
            'INSERT INTO main.$table SELECT * FROM incoming.$table',
          );
        }
        await _check('main');
      });
    });
    db.markTablesUpdated(db.allTables.toList());
  }
}
