import 'package:flutter_test/flutter_test.dart';

import 'backup_fixture.dart';

void main() {
  test('el error de escritura conserva el destino y el negocio', () async {
    final f = BackupFixture();
    await f.file.writeAsString('ocupado');
    await expectLater(f.backup.snapshot(f.file), throwsA(anything));
    expect(await f.file.readAsString(), 'ocupado');
    expect(await f.name(), 'Mi Negocio');
  });
}
