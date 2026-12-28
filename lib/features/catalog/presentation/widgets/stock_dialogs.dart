import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:negocios_jm/core/errors/domain_exception.dart';
import 'package:negocios_jm/features/catalog/domain/product.dart';
import 'package:negocios_jm/features/catalog/domain/stock_movement.dart';
import 'package:negocios_jm/features/catalog/presentation/catalog_providers.dart';

Future<void> showNewCategoryDialog(
  BuildContext context,
  WidgetRef ref,
) async {
  final controller = TextEditingController();
  String? errorText;

  await showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Nueva categoría'),
            content: TextField(
              controller: controller,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: 'Nombre',
                hintText: 'Ej. Chupetes, Gelatinas',
                errorText: errorText,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () async {
                  try {
                    await ref.read(saveCategoryUseCaseProvider)(
                      name: controller.text,
                    );
                    if (dialogContext.mounted) {
                      Navigator.of(dialogContext).pop();
                    }
                  } on DomainException catch (error) {
                    setDialogState(() => errorText = error.message);
                  }
                },
                style: FilledButton.styleFrom(minimumSize: const Size(110, 44)),
                child: const Text('Guardar'),
              ),
            ],
          );
        },
      );
    },
  );
  controller.dispose();
}

Future<void> showAdjustStockDialog(
  BuildContext context,
  WidgetRef ref,
  Product product,
) async {
  final qtyController = TextEditingController();
  final reasonController = TextEditingController();
  StockMovementType type = StockMovementType.entrada;
  String? qtyError;
  String? reasonError;

  await showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Text('Stock · ${product.name}'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Actual: ${product.stockQuantity} ${product.unitLabel}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<StockMovementType>(
                    segments: const [
                      ButtonSegment(
                        value: StockMovementType.entrada,
                        label: Text('Entrada'),
                      ),
                      ButtonSegment(
                        value: StockMovementType.merma,
                        label: Text('Merma'),
                      ),
                      ButtonSegment(
                        value: StockMovementType.ajuste,
                        label: Text('Ajuste'),
                      ),
                    ],
                    selected: {type},
                    onSelectionChanged: (selection) {
                      setDialogState(() {
                        type = selection.first;
                        qtyError = null;
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: qtyController,
                    keyboardType:
                        const TextInputType.numberWithOptions(signed: true),
                    decoration: InputDecoration(
                      labelText: type == StockMovementType.ajuste
                          ? 'Cantidad (+ o -)'
                          : 'Cantidad',
                      hintText: type == StockMovementType.ajuste
                          ? 'Ej. 5 o -2'
                          : 'Ej. 10',
                      errorText: qtyError,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: reasonController,
                    decoration: InputDecoration(
                      labelText: 'Motivo (opcional)',
                      hintText: type == StockMovementType.merma
                          ? 'Ej. Se derritió / dañado'
                          : 'Ej. Producción del día',
                      errorText: reasonError,
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () async {
                  final parsed = int.tryParse(qtyController.text.trim());
                  if (parsed == null) {
                    setDialogState(() {
                      qtyError = 'Ingresa un número entero válido.';
                    });
                    return;
                  }
                  try {
                    await ref.read(adjustStockUseCaseProvider)(
                      productId: product.id,
                      type: type,
                      quantity: parsed,
                      reason: reasonController.text,
                    );
                    if (dialogContext.mounted) {
                      Navigator.of(dialogContext).pop();
                    }
                  } on DomainException catch (error) {
                    setDialogState(() {
                      if (error.field == 'reason') {
                        reasonError = error.message;
                      } else {
                        qtyError = error.message;
                      }
                    });
                  }
                },
                style: FilledButton.styleFrom(minimumSize: const Size(110, 44)),
                child: const Text('Aplicar'),
              ),
            ],
          );
        },
      );
    },
  );
  qtyController.dispose();
  reasonController.dispose();
}

Future<void> confirmArchiveProduct(
  BuildContext context,
  WidgetRef ref,
  Product product,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Archivar producto'),
      content: Text(
        '¿Archivar "${product.name}"? Dejará de salir en tu lista, pero su historial se conserva.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          style: FilledButton.styleFrom(minimumSize: const Size(110, 44)),
          child: const Text('Archivar'),
        ),
      ],
    ),
  );
  if (confirmed == true) {
    await ref.read(archiveProductUseCaseProvider)(product.id);
  }
}
