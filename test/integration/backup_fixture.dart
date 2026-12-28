import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:negocios_jm/core/database/app_database.dart';
import 'package:negocios_jm/core/database/database_backup.dart';

class BackupFixture {
  BackupFixture() {
    addTearDown(() async {
      await db.close();
      await dir.delete(recursive: true);
    });
  }

  final db = AppDatabase.forTesting(NativeDatabase.memory());
  final dir = Directory.systemTemp.createTempSync('jm_test_');
  late final backup = DatabaseBackup(db);
  late final file = File('${dir.path}/copy.sqlite');
  late final recovery = File('${dir.path}/recovery.sqlite');

  Future<String> name() async {
    final row = await db.select(db.businessSettingsEntries).getSingle();
    return row.businessName;
  }
}
