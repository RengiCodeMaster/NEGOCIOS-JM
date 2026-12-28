import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:negocios_jm/core/widgets/income_expense_bar_chart.dart';
import 'package:negocios_jm/core/widgets/stock_level_meter.dart';
import 'package:negocios_jm/core/widgets/top_products_bar_list.dart';
import 'package:negocios_jm/features/dashboard/domain/dashboard_summary.dart';
import 'package:negocios_jm/features/dashboard/presentation/dashboard_providers.dart';
import 'package:negocios_jm/features/settings/presentation/settings_providers.dart';

/// Pantalla maestra «Inicio / Resumen» aprobada en docs/DESIGN.md.
class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  DashboardPeriod _period = DashboardPeriod.semana;

  @override
  Widget build(BuildContext context) {
    final summaryAsync = ref.watch(dashboardSummaryProvider(_period));
    final settings = ref.watch(businessSettingsStreamProvider).valueOrNull;
    final formatter = ref.watch(currencyFormatterProvider);
    final currencySymbol = settings?.currencySymbol ?? 'S/';

    return Material(
      type: MaterialType.transparency,
      child: summaryAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('No se pudo cargar el resumen: $error'),
        ),
      ),
      data: (summary) {
        final barPoints = summary.dailyPoints
            .map(
              (p) => BarPointData(
                label: p.label,
                income: p.income,
                expense: p.expense,
              ),
            )
            .toList();

        final topItems = summary.topProducts
            .map(
              (p) => TopProductBarData(
                name: p.productName,
                quantitySold: p.quantitySold,
                profitLabel: formatter.format(
                  p.profit,
                  symbol: currencySymbol,
                ),
                value: p.profit > 0 ? p.profit : 0.01,
              ),
            )
            .toList();

        final heroCard = Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ganancia neta · ${_period.label}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 4),
                Text(
                  formatter.format(
                    summary.netProfit,
                    symbol: currencySymbol,
                  ),
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        color: summary.netProfit >= 0
                            ? const Color(0xFF2D6A4F)
                            : const Color(0xFF9B2C2C),
                      ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _MiniMetric(
                        label: 'En caja',
                        value: formatter.format(
                          summary.cashInHand,
                          symbol: currencySymbol,
                        ),
                        valueColor: const Color(0xFF231C16),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MiniMetric(
                        label: 'Por cobrar',
                        value: formatter.format(
                          summary.pendingDebts,
                          symbol: currencySymbol,
                        ),
                        valueColor: summary.pendingDebts > 0
                            ? const Color(0xFFB76E00)
                            : const Color(0xFF2D6A4F),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );

        final cashChartCard = Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '¿Cómo voy esta semana?',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                IncomeExpenseBarChart(
                  points: barPoints,
                  currencySymbol: currencySymbol,
                ),
              ],
            ),
          ),
        );

        final topProductsCard = Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Lo que más deja ganancia',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                TopProductsBarList(items: topItems),
              ],
            ),
          ),
        );

        final lowStockCard = Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Stock bajo (${summary.lowStockAlerts.length})',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                if (summary.lowStockAlerts.isEmpty)
                  Text(
                    'Todo tu stock está bien surtido.',
                    style: Theme.of(context).textTheme.bodySmall,
                  )
                else
                  for (final alert in summary.lowStockAlerts) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  alert.productName,
                                  style: Theme.of(context).textTheme.bodyMedium,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Text(
                                alert.stockQuantity <= 0
                                    ? 'Agotado'
                                    : '${alert.stockQuantity} ${alert.unitLabel}',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          StockLevelMeter(
                            quantity: alert.stockQuantity,
                            lowStockThreshold: alert.threshold,
                            height: 6,
                          ),
                        ],
                      ),
                    ),
                  ],
              ],
            ),
          ),
        );

        return LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 600;
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
              children: [
                SegmentedButton<DashboardPeriod>(
                  segments: [
                    for (final p in DashboardPeriod.values)
                      ButtonSegment(value: p, label: Text(p.label)),
                  ],
                  selected: {_period},
                  onSelectionChanged: (s) => setState(() => _period = s.first),
                ),
                const SizedBox(height: 12),
                heroCard,
                const SizedBox(height: 12),
                if (isWide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: cashChartCard),
                      const SizedBox(width: 12),
                      Expanded(child: topProductsCard),
                    ],
                  )
                else ...[
                  cashChartCard,
                  const SizedBox(height: 12),
                  topProductsCard,
                ],
                const SizedBox(height: 12),
                lowStockCard,
              ],
            );
          },
        );
      },
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  const _MiniMetric({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF2ECE2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 2),
          Text(
            value,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: valueColor,
                  fontSize: 16,
                ),
          ),
        ],
      ),
    );
  }
}
