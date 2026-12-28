import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:negocios_jm/core/errors/domain_exception.dart';
import 'package:negocios_jm/features/finance/domain/cash_movement.dart';
import 'package:negocios_jm/features/finance/presentation/finance_providers.dart';

Future<void> showNewCashMovementDialog(
  BuildContext context,
  WidgetRef ref, {
  required String currencySymbol,
}) async {
  CashMovementType type = CashMovementType.gasto;
  String category = FinanceCategories.expenseDefaults.first;
  final amountCtrl = TextEditingController();
  final noteCtrl = TextEditingController();
  String? errorText;

  await showDialog<void>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setDialogState) {
        final categories = type == CashMovementType.gasto
            ? FinanceCategories.expenseDefaults
            : FinanceCategories.incomeDefaults;
        if (!categories.contains(category)) {
          category = categories.first;
        }

        return AlertDialog(
          title: const Text('Nuevo movimiento'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SegmentedButton<CashMovementType>(
                  segments: const [
                    ButtonSegment(
                      value: CashMovementType.gasto,
                      label: Text('Gasto'),
                    ),
                    ButtonSegment(
                      value: CashMovementType.ingresoExtra,
                      label: Text('Ingreso'),
                    ),
                  ],
                  selected: {type},
                  onSelectionChanged: (s) {
                    setDialogState(() {
                      type = s.first;
                      errorText = null;
                    });
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'Categoría'),
                  items: [
                    for (final c in categories)
                      DropdownMenuItem(value: c, child: Text(c)),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => category = value);
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountCtrl,
                  autofocus: true,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Monto ($currencySymbol)',
                    errorText: errorText,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nota (opcional)',
                    hintText: 'Ej. Azúcar, bolsas, pasaje',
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
                final amount = double.tryParse(
                  amountCtrl.text.trim().replaceAll(',', '.'),
                );
                if (amount == null) {
                  setDialogState(() => errorText = 'Ingresa un monto válido.');
                  return;
                }
                try {
                  await ref.read(saveCashMovementUseCaseProvider)(
                    type: type,
                    category: category,
                    amount: amount,
                    note: noteCtrl.text,
                  );
                  if (dialogContext.mounted) Navigator.of(dialogContext).pop();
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
    ),
  );
  amountCtrl.dispose();
  noteCtrl.dispose();
}
