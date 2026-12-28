# Plan del corte 06 — Resumen de ganancias, gráficos comparativos y alertas

- **Spec** — [Spec](../specs/06-resumen-graficos.md)

## Tareas

- [x] **Tarea 1 — Dominio puro (`DashboardSummary`, `DailyCashPoint`, `TopProductProfit`)** con cálculo separado de ganancia neta, dinero en caja y fiados por cobrar (CA-01, CA-02).
  - **Archivos estimados** — `lib/features/dashboard/domain/dashboard_summary.dart`, `lib/features/dashboard/domain/dashboard_repository.dart`
  - **Comando de verificación** — `flutter test test/unit/dashboard_domain_test.dart` (en CI)

- [x] **Tarea 2 — Componentes visuales (`IncomeExpenseBarChart` con `fl_chart` y `TopProductsBarList`)** respetando la paleta cálida de `DESIGN.md` (CA-04).
  - **Archivos estimados** — `lib/core/widgets/income_expense_bar_chart.dart`, `lib/core/widgets/top_products_bar_list.dart`
  - **Comando de verificación** — `flutter test test/widget/dashboard_screen_test.dart` (en CI)

- [x] **Tarea 3 — Repositorio reactivo Drift (`DashboardRepositoryImpl`)** de solo lectura para calcular métricas del periodo y alertas de stock bajo (CA-01, CA-02, CA-03).
  - **Archivos estimados** — `lib/features/dashboard/data/dashboard_repository_impl.dart`, `test/integration/dashboard_repository_test.dart`
  - **Comando de verificación** — `flutter test test/integration/dashboard_repository_test.dart` (en CI)

- [x] **Tarea 4 — Pantalla maestra `DashboardScreen`** responsive (1 columna en móvil `< 600 dp`, 2 columnas en tablet `≥ 600 dp`) y conexión en `AppProviders` y `AppShell` (CA-03, CA-04).
  - **Archivos estimados** — `lib/features/dashboard/presentation/dashboard_providers.dart`, `lib/features/dashboard/presentation/dashboard_screen.dart`, `lib/app/di/app_providers.dart`, `lib/app/navigation/app_shell.dart`
  - **Comando de verificación** — `flutter test test/widget/dashboard_screen_test.dart` (en CI)

- [x] **Tarea 5 — Pruebas y validación** unitarias, integración, widget tests, `check_layers.py`, `check_placement.py`, `verify_cuts.py` y CI en GitHub Actions (CA-01, CA-02, CA-03, CA-04, CA-05).
  - **Archivos estimados** — `test/unit/dashboard_domain_test.dart`, `test/integration/dashboard_repository_test.dart`, `test/widget/dashboard_screen_test.dart`, `test/widget/app_shell_settings_test.dart`
  - **Comando de verificación** — `python scripts/check_layers.py && python scripts/check_placement.py && python scripts/verify_cuts.py ""` (y Actions `--ci`)

## Log de decisiones y bloqueos

| Fecha | Decisión o bloqueo | Motivo o siguiente acción |
| --- | --- | --- |
| 2026-12-27 | Se crea `docs/plans/06-resumen-graficos.md` aunque es corte estándar. | Solicitud del usuario para seguir el avance tarea por tarea con casillas `[x]`. |
