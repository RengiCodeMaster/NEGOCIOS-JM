import 'package:flutter/material.dart';

class TopProductBarData {
  const TopProductBarData({
    required this.name,
    required this.quantitySold,
    required this.profitLabel,
    required this.value,
  });

  final String name;
  final int quantitySold;
  final String profitLabel;
  final double value;
}

/// Barras horizontales optimizadas «Lo que más deja ganancia» (60 fps).
class TopProductsBarList extends StatelessWidget {
  const TopProductsBarList({super.key, required this.items});

  final List<TopProductBarData> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: Text(
            'Aún no hay ventas registradas en este periodo.',
            style: Theme.of(context).textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final maxValue = items.fold<double>(
      1,
      (prev, i) => i.value > prev ? i.value : prev,
    );

    return Column(
      children: [
        for (final item in items) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.name,
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      '${item.quantitySold} v. · ',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    Text(
                      item.profitLabel,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: const Color(0xFF2D6A4F),
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    height: 8,
                    width: double.infinity,
                    color: const Color(0xFFE6F2EC),
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor:
                          (item.value / maxValue).clamp(0.06, 1.0).toDouble(),
                      child: Container(
                        height: 8,
                        decoration: BoxDecoration(
                          color: const Color(0xFF2D6A4F),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ),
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
