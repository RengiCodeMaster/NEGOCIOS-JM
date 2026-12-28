import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

class ExpenseSliceData {
  const ExpenseSliceData({
    required this.label,
    required this.amount,
    required this.percentage,
  });

  final String label;
  final double amount;
  final double percentage;
}

/// Gráfico de anillo «¿En qué se fue mi plata?» construido con `fl_chart` (100 % offline).
class ExpenseDonutChart extends StatelessWidget {
  const ExpenseDonutChart({
    super.key,
    required this.slices,
    required this.totalLabel,
    required this.currencySymbol,
  });

  final List<ExpenseSliceData> slices;
  final String totalLabel;
  final String currencySymbol;

  static const _palette = [
    Color(0xFFC84B31), // Terracota
    Color(0xFFB76E00), // Ámbar lúcuma
    Color(0xFF9B2C2C), // Vino sobrio
    Color(0xFF2D6A4F), // Verde palta
    Color(0xFF6B5E53), // Tostado suave
  ];

  @override
  Widget build(BuildContext context) {
    if (slices.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: Text(
            'Sin gastos en este periodo.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      );
    }

    return Column(
      children: [
        SizedBox(
          height: 180,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: 54,
                  sections: [
                    for (var i = 0; i < slices.length; i++)
                      PieChartSectionData(
                        value: slices[i].amount,
                        color: _palette[i % _palette.length],
                        radius: 26,
                        showTitle: false,
                      ),
                  ],
                ),
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 250),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Total gastado',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  Text(
                    totalLabel,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: const Color(0xFF9B2C2C),
                        ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < slices.length; i++) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: _palette[i % _palette.length],
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    slices[i].label,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
                Text(
                  '${slices[i].percentage.round()}%',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(width: 10),
                Text(
                  '$currencySymbol ${slices[i].amount.toStringAsFixed(2)}',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
