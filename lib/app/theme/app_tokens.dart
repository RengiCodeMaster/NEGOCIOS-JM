import 'package:flutter/material.dart';

/// Tokens visuales aprobados en docs/DESIGN.md (estilo libreta de mostrador cálida).
abstract final class AppColors {
  static const Color background = Color(0xFFFAF6F0);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF2ECE2);
  static const Color border = Color(0xFFE6DDD0);

  static const Color primary = Color(0xFFC84B31);
  static const Color onPrimary = Color(0xFFFFFFFF);

  static const Color profit = Color(0xFF2D6A4F);
  static const Color profitSoft = Color(0xFFE6F2EC);

  static const Color warning = Color(0xFFB76E00);
  static const Color warningSoft = Color(0xFFFDF2DC);

  static const Color expense = Color(0xFF9B2C2C);
  static const Color expenseSoft = Color(0xFFFBE9E9);

  static const Color textPrimary = Color(0xFF231C16);
  static const Color textSecondary = Color(0xFF6B5E53);
}

abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
}

abstract final class AppRadii {
  static const double card = 18;
  static const double button = 14;
  static const double input = 12;
  static const double chip = 999;
}

abstract final class AppBreakpoints {
  /// >= 600 dp cambia de NavigationBar inferior a NavigationRail lateral.
  static const double wideLayout = 600;
}
