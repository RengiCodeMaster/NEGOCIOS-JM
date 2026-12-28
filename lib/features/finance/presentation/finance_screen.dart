import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:negocios_jm/core/errors/domain_exception.dart';
import 'package:negocios_jm/core/widgets/expense_donut_chart.dart';
import 'package:negocios_jm/features/finance/domain/cash_movement.dart';
import 'package:negocios_jm/features/finance/presentation/finance_providers.dart';
import 'package:negocios_jm/features/settings/presentation/settings_providers.dart';

enum _FinancePeriod { hoy, semana, mes }

class FinanceScreen extends ConsumerStatefulWidget {
  const FinanceScreen({super.key});

  @override
  ConsumerState<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends ConsumerState<FinanceScreen> {
  _FinancePeriod _period = _FinancePeriod.semana;
  CashMovementType? _typeFilter;

  DateTime _periodStart() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return switch (_period) {
      _FinancePeriod.hoy => today,
      _FinancePeriod.semana => today.subtract(const Duration(days: 6)),
      _FinancePeriod.mes => DateTime(now.year, now.month),
    };
  }

  Future<void> _openMovementDialog(String currencySymbol) async {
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

  @override
  Widget build(BuildContext context) {
    final movementsAsync = ref.watch(cashMovementsStreamProvider);
    final settings = ref.watch(businessSettingsStreamProvider).valueOrNull;
    final formatter = ref.watch(currencyFormatterProvider);
    final currencySymbol = settings?.currencySymbol ?? 'S/';

    return Scaffold(
      body: movementsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Text('No se pudieron cargar los movimientos: $error'),
        ),
        data: (allMovements) {
          final start = _periodStart();
          final inPeriod = allMovements
              .where((m) => !m.occurredAt.isBefore(start))
              .toList();

          final totalExpenses = inPeriod
              .where((m) => m.type == CashMovementType.gasto)
              .fold<double>(0, (sum, m) => sum + m.amount);
          final totalExtraIncome = inPeriod
              .where((m) => m.type == CashMovementType.ingresoExtra)
              .fold<double>(0, (sum, m) => sum + m.amount);

          final breakdown = CategoryExpenseBreakdown.compute(inPeriod);
          final slices = breakdown
              .map(
                (b) => ExpenseSliceData(
                  label: b.category,
                  amount: b.total,
                  percentage: b.percentage,
                ),
              )
              .toList();

          final filtered = _typeFilter == null
              ? inPeriod
              : inPeriod.where((m) => m.type == _typeFilter).toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            children: [
              SegmentedButton<_FinancePeriod>(
                segments: const [
                  ButtonSegment(value: _FinancePeriod.hoy, label: Text('Hoy')),
                  ButtonSegment(
                    value: _FinancePeriod.semana,
                    label: Text('Semana'),
                  ),
                  ButtonSegment(value: _FinancePeriod.mes, label: Text('Mes')),
                ],
                selected: {_period},
                onSelectionChanged: (s) => setState(() => _period = s.first),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Gastos',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              formatter.format(
                                totalExpenses,
                                symbol: currencySymbol,
                              ),
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(color: const Color(0xFF9B2C2C)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Ingresos extra',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              formatter.format(
                                totalExtraIncome,
                                symbol: currencySymbol,
                              ),
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(color: const Color(0xFF2D6A4F)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '¿En qué se fue mi plata?',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 12),
                      ExpenseDonutChart(
                        slices: slices,
                        totalLabel: formatter.format(
                          totalExpenses,
                          symbol: currencySymbol,
                        ),
                        currencySymbol: currencySymbol,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  FilterChip(
                    label: Text('Todos (${inPeriod.length})'),
                    selected: _typeFilter == null,
                    onSelected: (_) => setState(() => _typeFilter = null),
                  ),
                  FilterChip(
                    label: const Text('Gastos'),
                    selected: _typeFilter == CashMovementType.gasto,
                    onSelected: (_) =>
                        setState(() => _typeFilter = CashMovementType.gasto),
                  ),
                  FilterChip(
                    label: const Text('Ingresos'),
                    selected: _typeFilter == CashMovementType.ingresoExtra,
                    onSelected: (_) => setState(
                      () => _typeFilter = CashMovementType.ingresoExtra,
                    ),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Movimiento'),
                    onPressed: () => _openMovementDialog(currencySymbol),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (filtered.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'No hay movimientos en este periodo.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              else
                for (final m in filtered) ...[
                  Card(
                    child: ListTile(
                      leading: Icon(
                        m.type == CashMovementType.gasto
                            ? Icons.arrow_downward_rounded
                            : Icons.arrow_upward_rounded,
                        color: m.type == CashMovementType.gasto
                            ? const Color(0xFF9B2C2C)
                            : const Color(0xFF2D6A4F),
                      ),
                      title: Text(m.category),
                      subtitle: m.note == null ? null : Text(m.note!),
                      trailing: Text(
                        '${m.type == CashMovementType.gasto ? '-' : '+'}${formatter.format(m.amount, symbol: currencySymbol)}',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: m.type == CashMovementType.gasto
                                  ? const Color(0xFF9B2C2C)
                                  : const Color(0xFF2D6A4F),
                            ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
            ],
          );
        },
      ),
    );
  }
}
