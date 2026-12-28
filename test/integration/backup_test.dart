import 'package:flutter_test/flutter_test.dart';

import 'backup_fixture.dart';

void main() {
  test('crea y verifica una copia sin conexión', () async {
    final f = BackupFixture();
    await f.backup.snapshot(f.file);
    expect(await f.file.length(), greaterThan(100));
    await f.backup.validate(f.file);
  });
}
