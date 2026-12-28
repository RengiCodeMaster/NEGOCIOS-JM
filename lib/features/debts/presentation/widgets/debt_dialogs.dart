import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:negocios_jm/core/errors/domain_exception.dart';
import 'package:negocios_jm/features/debts/domain/debt.dart';
import 'package:negocios_jm/features/debts/presentation/debts_providers.dart';

Future<void> showCustomerFormDialog(
  BuildContext context,
  WidgetRef ref, {
  DebtCustomer? existing,
}) async {
  final nameCtrl = TextEditingController(text: existing?.name ?? '');
  final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
  String? errorText;

  await showDialog<void>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        title: Text(existing == null ? 'Nuevo cliente' : 'Editar cliente'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: 'Nombre',
                hintText: 'Ej. Carlos Pérez',
                errorText: errorText,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Teléfono (opcional)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () async {
              try {
                await ref.read(saveCustomerUseCaseProvider)(
                  id: existing?.id,
                  name: nameCtrl.text,
                  phone: phoneCtrl.text,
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
      ),
    ),
  );
  nameCtrl.dispose();
  phoneCtrl.dispose();
}

Future<void> showRegisterDebtPaymentDialog(
  BuildContext context,
  WidgetRef ref, {
  required CustomerDebtSummary summary,
  required String currencySymbol,
}) async {
  final amountCtrl = TextEditingController();
  final noteCtrl = TextEditingController();
  String method = 'efectivo';
  String? amountError;

  await showDialog<void>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        title: Text('Abono · ${summary.customer.name}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Saldo pendiente: $currencySymbol ${summary.pendingBalance.toStringAsFixed(2)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 10),
              TextField(
                controller: amountCtrl,
                autofocus: true,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Monto a abonar ($currencySymbol)',
                  errorText: amountError,
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () {
                    amountCtrl.text = summary.pendingBalance.toStringAsFixed(2);
                    setDialogState(() => amountError = null);
                  },
                  child: const Text('Pagar todo'),
                ),
              ),
              Wrap(
                spacing: 8,
                children: [
                  for (final entry in const {
                    'efectivo': 'Efectivo',
                    'yape_plin': 'Yape / Plin',
                    'otro': 'Otro',
                  }.entries)
                    ChoiceChip(
                      label: Text(entry.value),
                      selected: method == entry.key,
                      onSelected: (_) =>
                          setDialogState(() => method = entry.key),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nota (opcional)',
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
                setDialogState(() => amountError = 'Ingresa un monto válido.');
                return;
              }
              try {
                await ref.read(registerDebtPaymentUseCaseProvider)(
                  customerId: summary.customer.id,
                  amount: amount,
                  paymentMethod: method,
                  note: noteCtrl.text,
                );
                if (dialogContext.mounted) Navigator.of(dialogContext).pop();
              } on DomainException catch (error) {
                setDialogState(() => amountError = error.message);
              }
            },
            style: FilledButton.styleFrom(minimumSize: const Size(120, 44)),
            child: const Text('Registrar'),
          ),
        ],
      ),
    ),
  );
  amountCtrl.dispose();
  noteCtrl.dispose();
}

Future<void> confirmArchiveCustomer(
  BuildContext context,
  WidgetRef ref,
  DebtCustomer customer,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Archivar cliente'),
      content: Text(
        '¿Archivar a "${customer.name}"? Su historial de fiados y abonos se conservará.',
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
    await ref.read(archiveCustomerUseCaseProvider)(customer.id);
  }
}
