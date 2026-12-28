import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'backup_fixture.dart';

void main() {
  test('restaura datos y conserva una copia del estado anterior', () async {
    final f = BackupFixture();
    await f.backup.snapshot(f.file);
    await f.db.customStatement("UPDATE business_settings SET business_name = 'Otro'");
    await f.backup.restore(f.file, f.recovery);
    expect(await f.name(), 'Mi Negocio');
    await f.backup.restore(f.recovery, File('${f.dir.path}/second.sqlite'));
    expect(await f.name(), 'Otro');
  });

  test('un fallo tras el borrado revierte el negocio completo', () async {
    final f = BackupFixture();
    await f.backup.snapshot(f.file);
    await f.db.customStatement("UPDATE business_settings SET business_name = 'Actual'");
    await f.db.customStatement(
      "CREATE TEMP TRIGGER interrupt BEFORE INSERT ON main.business_settings "
      "BEGIN SELECT RAISE(ABORT, 'interrumpido'); END",
    );
    await expectLater(f.backup.restore(f.file, f.recovery), throwsA(anything));
    expect(await f.name(), 'Actual');
    await f.backup.validate(f.recovery);
  });
}
