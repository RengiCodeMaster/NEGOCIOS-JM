import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:negocios_jm/core/database/app_database.dart';
import 'package:negocios_jm/core/database/database_backup.dart';
import 'package:negocios_jm/features/settings/domain/backup_repository.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class BackupRepositoryImpl implements BackupRepository {
  BackupRepositoryImpl(AppDatabase db) : _backup = DatabaseBackup(db);

  final DatabaseBackup _backup;
  bool _busy = false;

  Future<bool> _run(Future<bool> Function(Directory) operation) async {
    if (_busy) return false;
    _busy = true;
    try {
      final root = await getTemporaryDirectory();
      final work = await root.createTemp('jm_backup_');
      try {
        return await operation(work);
      } finally {
        try {
          await work.delete(recursive: true);
        } on FileSystemException {
          // A cache cleanup failure does not undo a committed restore.
        }
      }
    } finally {
      _busy = false;
    }
  }

  @override
  Future<bool> export({required bool share}) => _run((work) async {
        final stamp = DateFormat('yyyy-MM-dd_HHmmss').format(DateTime.now());
        final name = 'NegociosJM_$stamp.sqlite';
        final file = File(p.join(work.path, name));
        await _backup.snapshot(file);
        if (share) {
          final result = await SharePlus.instance.share(
            ShareParams(files: [XFile(file.path)], title: 'Respaldo de Negocios JM'),
          );
          return result.status == ShareResultStatus.success;
        }
        final destination = await FilePicker.platform.saveFile(
          dialogTitle: 'Guardar respaldo',
          fileName: name,
          bytes: await file.readAsBytes(),
        );
        return destination != null;
      });

  @override
  Future<bool> restore(Future<bool> Function() confirm) => _run((work) async {
        final choice = await FilePicker.platform.pickFiles(withReadStream: true);
        if (choice == null) return false;
        final stream = choice.files.single.readStream;
        if (stream == null) throw const FormatException();
        final source = File(p.join(work.path, 'incoming.sqlite'));
        await stream.pipe(source.openWrite());
        try {
          await _backup.validate(source);
        } on Exception {
          throw const FormatException();
        }
        if (!await confirm()) return false;
        await _backup.restore(source, File(p.join(work.path, 'recovery.sqlite')));
        return true;
      });
}
