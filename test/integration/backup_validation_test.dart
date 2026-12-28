import 'package:flutter_test/flutter_test.dart';

import 'backup_fixture.dart';

void main() {
  test('rechaza archivos vacíos y corruptos', () async {
    final f = BackupFixture();
    for (final length in [0, 1024]) {
      await f.file.writeAsBytes(List.filled(length, 45));
      await expectLater(f.backup.validate(f.file), throwsA(anything));
      expect(await f.name(), 'Mi Negocio');
    }
  });

  for (final sql in [
    'PRAGMA incoming.user_version = 99',
    'CREATE TABLE incoming.unrelated (id INTEGER)',
    'DELETE FROM incoming.business_settings',
  ]) {
    test('rechaza la copia modificada con $sql', () async {
      final f = BackupFixture();
      await f.backup.snapshot(f.file);
      await f.db.customStatement('ATTACH DATABASE ? AS incoming', [f.file.path]);
      await f.db.customStatement(sql);
      await f.db.customStatement('DETACH DATABASE incoming');
      await expectLater(f.backup.validate(f.file), throwsFormatException);
      expect(await f.name(), 'Mi Negocio');
    });
  }
}
