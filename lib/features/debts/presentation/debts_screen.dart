import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:negocios_jm/core/errors/domain_exception.dart';
import 'package:negocios_jm/core/widgets/debt_progress_bar.dart';
import 'package:negocios_jm/features/debts/domain/debt.dart';
import 'package:negocios_jm/features/debts/presentation/debts_providers.dart';
import 'package:negocios_jm/features/settings/presentation/settings_providers.dart';

class DebtsScreen extends ConsumerStatefulWidget {
  const DebtsScreen({super.key});

  @override
  ConsumerState<DebtsScreen> createState() => _DebtsScreenState();
}

class _DebtsScreenState extends ConsumerState<DebtsScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  bool _onlyWithDebt = true;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openCustomerDialog({DebtCustomer? existing}) async {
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

  Future<void> _openPaymentDialog(
    CustomerDebtSummary summary,
    String currencySymbol,
  ) async {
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
                      amountCtrl.text =
                          summary.pendingBalance.toStringAsFixed(2);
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

  Future<void> _confirmArchive(DebtCustomer customer) async {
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

  @override
  Widget build(BuildContext context) {
    final summariesAsync = ref.watch(customerDebtSummariesStreamProvider);
    final settings = ref.watch(businessSettingsStreamProvider).valueOrNull;
    final formatter = ref.watch(currencyFormatterProvider);
    final currencySymbol = settings?.currencySymbol ?? 'S/';

    return Scaffold(
      body: summariesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('No se pudieron cargar las deudas: $error'),
          ),
        ),
        data: (summaries) {
          final totalCharged =
              summaries.fold<double>(0, (sum, s) => sum + s.totalCharged);
          final totalPaid =
              summaries.fold<double>(0, (sum, s) => sum + s.totalPaid);
          final totalPending =
              summaries.fold<double>(0, (sum, s) => sum + s.pendingBalance);
          final withDebtCount = summaries.where((s) => s.hasPendingDebt).length;

          final filtered = summaries.where((s) {
            if (_onlyWithDebt && !s.hasPendingDebt) return false;
            if (_searchQuery.isNotEmpty &&
                !s.customer.name.toLowerCase().contains(_searchQuery)) {
              return false;
            }
            return true;
          }).toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Por cobrar',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        formatter.format(totalPending, symbol: currencySymbol),
                        style: Theme.of(context).textTheme.displaySmall?.copyWith(
                              color: totalPending > 0
                                  ? const Color(0xFFB76E00)
                                  : const Color(0xFF2D6A4F),
                            ),
                      ),
                      const SizedBox(height: 8),
                      DebtProgressBar(
                        totalCharged: totalCharged,
                        totalPaid: totalPaid,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Cobrado ${formatter.format(totalPaid, symbol: currencySymbol)} de ${formatter.format(totalCharged, symbol: currencySymbol)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _searchController,
                onChanged: (value) =>
                    setState(() => _searchQuery = value.trim().toLowerCase()),
                decoration: const InputDecoration(
                  hintText: 'Buscar cliente...',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  FilterChip(
                    label: Text('Con deuda ($withDebtCount)'),
                    selected: _onlyWithDebt,
                    onSelected: (_) => setState(() => _onlyWithDebt = true),
                  ),
                  FilterChip(
                    label: Text('Todos (${summaries.length})'),
                    selected: !_onlyWithDebt,
                    onSelected: (_) => setState(() => _onlyWithDebt = false),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.person_add_outlined, size: 18),
                    label: const Text('Cliente'),
                    onPressed: _openCustomerDialog,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (filtered.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      _onlyWithDebt
                          ? 'No hay clientes con deuda pendiente.'
                          : 'Aún no tienes clientes registrados.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              else
                for (final summary in filtered) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      summary.customer.name,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge,
                                    ),
                                    if (summary.customer.phone != null)
                                      Text(
                                        summary.customer.phone!,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                  ],
                                ),
                              ),
                              Text(
                                formatter.format(
                                  summary.pendingBalance,
                                  symbol: currencySymbol,
                                ),
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(
                                      color: summary.hasPendingDebt
                                          ? const Color(0xFFB76E00)
                                          : const Color(0xFF2D6A4F),
                                    ),
                              ),
                              PopupMenuButton<String>(
                                tooltip: 'Más opciones',
                                onSelected: (value) {
                                  if (value == 'edit') {
                                    _openCustomerDialog(
                                      existing: summary.customer,
                                    );
                                  }
                                  if (value == 'archive') {
                                    _confirmArchive(summary.customer);
                                  }
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(
                                    value: 'edit',
                                    child: Text('Editar'),
                                  ),
                                  PopupMenuItem(
                                    value: 'archive',
                                    child: Text('Archivar'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          DebtProgressBar(
                            totalCharged: summary.totalCharged,
                            totalPaid: summary.totalPaid,
                            height: 8,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Pagado ${formatter.format(summary.totalPaid, symbol: currencySymbol)} de ${formatter.format(summary.totalCharged, symbol: currencySymbol)}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          if (summary.hasPendingDebt) ...[
                            const SizedBox(height: 10),
                            OutlinedButton.icon(
                              onPressed: () =>
                                  _openPaymentDialog(summary, currencySymbol),
                              icon: const Icon(Icons.payments_outlined, size: 18),
                              label: const Text('Registrar abono'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
            ],
          );
        },
      ),
    );
  }
}
