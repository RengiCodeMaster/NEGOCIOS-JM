import 'package:flutter/material.dart';

/// Barra visual optimizada de progreso de cobro (verde cobrado vs. ámbar pendiente).
class DebtProgressBar extends StatelessWidget {
  const DebtProgressBar({
    super.key,
    required this.totalCharged,
    required this.totalPaid,
    this.height = 10,
  });

  final double totalCharged;
  final double totalPaid;
  final double height;

  double get _ratio {
    if (totalCharged <= 0) return 1;
    final r = totalPaid / totalCharged;
    if (r < 0) return 0;
    if (r > 1) return 1;
    return r;
  }

  @override
  Widget build(BuildContext context) {
    final pct = (_ratio * 100).round();
    return Semantics(
      label: 'Progreso de cobro: $pct por ciento',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(height),
        child: Container(
          height: height,
          width: double.infinity,
          color: const Color(0xFFFDF2DC), // Ámbar lúcuma suave / pendiente
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: _ratio,
            child: Container(
              height: height,
              decoration: BoxDecoration(
                color: const Color(0xFF2D6A4F), // Verde palta / cobrado
                borderRadius: BorderRadius.circular(height),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
