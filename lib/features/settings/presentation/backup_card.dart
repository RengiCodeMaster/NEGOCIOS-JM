import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:negocios_jm/features/settings/presentation/settings_providers.dart';

enum _Action { save, share, restore }

class BackupCard extends ConsumerStatefulWidget {
  const BackupCard({super.key, required this.saving, required this.onBusy});

  final bool saving;
  final ValueChanged<bool> onBusy;

  @override
  ConsumerState<BackupCard> createState() => _BackupCardState();
}

class _BackupCardState extends ConsumerState<BackupCard>
    with AutomaticKeepAliveClientMixin {
  bool _busy = false;

  @override
  bool get wantKeepAlive => true;

  Future<bool> _confirm() async {
    if (!mounted) return false;
    final answer = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('¿Reemplazar los datos actuales?'),
        content: const Text(
          'Se reemplazarán todos los datos del negocio por los del respaldo. '
          'Perderás los cambios posteriores a la copia. '
          'Continúa solo si confías en el archivo.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Restaurar'),
          ),
        ],
      ),
    );
    return mounted && answer == true;
  }

  Future<void> _run(_Action action) async {
    if (_busy || widget.saving) return;
    setState(() => _busy = true);
    widget.onBusy(true);
    final restoring = action == _Action.restore;
    var restored = false;
    String? message;
    try {
      final repository = ref.read(backupRepositoryProvider);
      if (restoring) {
        restored = await repository.restore(_confirm);
        if (restored) message = 'Respaldo restaurado correctamente.';
      } else {
        final share = action == _Action.share;
        if (await repository.export(share: share)) {
          message = share ? 'Aplicación seleccionada.' : 'Respaldo guardado.';
        }
      }
    } on FormatException {
      message = 'El archivo está dañado o no es compatible con Negocios JM.';
    } catch (_) {
      message = 'No se pudo completar la operación. Revisa el espacio '
          'disponible y los permisos del archivo.';
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        widget.onBusy(false);
      }
    }
    if (!mounted) return;
    if (message != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    }
    if (restored) Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final disabled = _busy || widget.saving;
    return PopScope(
      canPop: !_busy,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Respaldo y restauración',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              const Text(
                'Guarda una copia fuera del teléfono. Contiene datos privados '
                'sin cifrar. Compártela solo con personas de confianza.',
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: disabled ? null : () => _run(_Action.save),
                icon: const Icon(Icons.save_alt_rounded),
                label: const Text('Crear respaldo'),
              ),
              OutlinedButton.icon(
                onPressed: disabled ? null : () => _run(_Action.share),
                icon: const Icon(Icons.share_rounded),
                label: const Text('Compartir respaldo'),
              ),
              TextButton.icon(
                onPressed: disabled ? null : () => _run(_Action.restore),
                icon: const Icon(Icons.restore_rounded),
                label: const Text('Restaurar respaldo'),
              ),
              if (_busy)
                const LinearProgressIndicator(semanticsLabel: 'Procesando respaldo'),
            ],
          ),
        ),
      ),
    );
  }
}
