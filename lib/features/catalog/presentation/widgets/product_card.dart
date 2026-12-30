import 'package:flutter/material.dart';
import 'package:negocios_jm/core/widgets/stock_level_meter.dart';
import 'package:negocios_jm/features/catalog/domain/product.dart';

class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.product,
    required this.defaultThreshold,
    required this.formattedSale,
    required this.formattedCost,
    required this.formattedProfit,
    required this.onAdjust,
    required this.onEdit,
    required this.onArchive,
  });

  final Product product;
  final int defaultThreshold;
  final String formattedSale;
  final String formattedCost;
  final String formattedProfit;
  final VoidCallback onAdjust;
  final VoidCallback onEdit;
  final VoidCallback onArchive;

  @override
  Widget build(BuildContext context) {
    final threshold = product.effectiveThreshold(defaultThreshold);
    final out = product.isOutOfStock();
    final low = product.isLowStock(defaultThreshold);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Venta $formattedSale · Costo $formattedCost',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Más opciones',
                  onSelected: (value) {
                    if (value == 'edit') onEdit();
                    if (value == 'archive') onArchive();
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Editar')),
                    PopupMenuItem(value: 'archive', child: Text('Archivar')),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 12,
                runSpacing: 4,
                children: [
                  Text(
                    out
                        ? 'Agotado (0 ${product.unitLabel})'
                        : '${product.stockQuantity} ${product.unitLabel}${low ? ' · Stock bajo' : ''}',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  Text(
                    'Ganas $formattedProfit / ${product.unitLabel}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: const Color(0xFF2D6A4F),
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            StockLevelMeter(
              quantity: product.stockQuantity,
              lowStockThreshold: threshold,
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onAdjust,
                icon: const Icon(Icons.swap_vert_rounded, size: 18),
                label: const Text('Mover stock'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
