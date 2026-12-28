import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:negocios_jm/features/settings/domain/backup_repository.dart';
import 'package:negocios_jm/features/settings/presentation/backup_card.dart';
import 'package:negocios_jm/features/settings/presentation/settings_providers.dart';

class _Backup implements BackupRepository {
  bool restored = false;
  bool invalid = false;
  final exports = <bool>[];

  @override
  Future<bool> export({required bool share}) async {
    exports.add(share);
    return false;
  }

  @override
  Future<bool> restore(Future<bool> Function() confirm) async {
    if (invalid) throw const FormatException();
    restored = await confirm();
    return restored;
  }
}

void main() {
  testWidgets('permite cancelar, rechaza archivos inválidos y exige confirmar',
      (tester) async {
    final backup = _Backup();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [backupRepositoryProvider.overrideWithValue(backup)],
        child: MaterialApp(
          home: Scaffold(
            body: BackupCard(saving: false, onBusy: (_) {}),
          ),
        ),
      ),
    );
    Future<void> tap(String label) async {
      await tester.tap(find.text(label));
      // The indeterminate progress bar keeps animating behind the dialog.
      if (label == 'Restaurar respaldo' && !backup.invalid) {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(AlertDialog), findsOneWidget);
        expect(backup.restored, isFalse);
        return;
      }
      await tester.pumpAndSettle();
    }

    await tap('Crear respaldo');
    await tap('Compartir respaldo');
    expect(backup.exports, [false, true]);
    await tap('Restaurar respaldo');
    await tap('Cancelar');
    expect(backup.restored, isFalse);
    backup.invalid = true;
    await tap('Restaurar respaldo');
    expect(find.textContaining('dañado'), findsOneWidget);
    expect(backup.restored, isFalse);
    backup.invalid = false;
    await tap('Restaurar respaldo');
    await tap('Restaurar');
    expect(backup.restored, isTrue);
  });
}
