import 'package:flutter/material.dart';

/// Medidor visual optimizado del nivel de stock (60 fps, sin paquetes externos).
class StockLevelMeter extends StatelessWidget {
  const StockLevelMeter({
    super.key,
    required this.quantity,
    required this.lowStockThreshold,
    this.height = 8,
  });

  final int quantity;
  final int lowStockThreshold;
  final double height;

  Color _resolveColor() {
    if (quantity <= 0) return const Color(0xFF9B2C2C); // Vino / agotado
    if (quantity <= lowStockThreshold) {
      return const Color(0xFFB76E00); // Ámbar lúcuma / bajo
    }
    return const Color(0xFF2D6A4F); // Verde palta / suficiente
  }

  Color _resolveTrackColor() {
    if (quantity <= 0) return const Color(0xFFFBE9E9);
    if (quantity <= lowStockThreshold) return const Color(0xFFFDF2DC);
    return const Color(0xFFE6F2EC);
  }

  double _resolveFraction() {
    if (quantity <= 0) return 0;
    final referenceMax = (lowStockThreshold <= 0 ? 10 : lowStockThreshold * 4);
    final ratio = quantity / referenceMax;
    if (ratio < 0.08) return 0.08;
    if (ratio > 1) return 1;
    return ratio;
  }

  @override
  Widget build(BuildContext context) {
    final color = _resolveColor();
    final trackColor = _resolveTrackColor();
    final fraction = _resolveFraction();

    return Semantics(
      label: quantity <= 0
          ? 'Stock agotado'
          : (quantity <= lowStockThreshold ? 'Stock bajo' : 'Stock suficiente'),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(height),
        child: Container(
          height: height,
          width: double.infinity,
          color: trackColor,
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: fraction,
            child: Container(
              height: height,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(height),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
