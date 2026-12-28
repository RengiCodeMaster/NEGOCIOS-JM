# Plan del corte 04 — Clientes, cuentas por cobrar (fiados) y abonos

- **Spec** — [Spec](../specs/04-fiados-abonos.md)

## Tareas

- [x] **Migración de SQLite `schemaVersion = 3 → 4`** creando la tabla `debt_payments` con FK a `customers` sin perder datos previos de `v3` (CA-01).
  - **Archivos estimados** — `lib/core/database/app_database.dart`, `test/integration/debts_repository_test.dart`
  - **Comando de verificación** — `flutter test test/integration/debts_repository_test.dart` (en CI)

- [x] **Componente visual `DebtProgressBar`** optimizado (60 fps) mostrando cobrado (`#2D6A4F`) vs. pendiente (`#B76E00`) con etiqueta accesible (CA-02, CA-03, CA-07).
  - **Archivos estimados** — `lib/core/widgets/debt_progress_bar.dart`
  - **Comando de verificación** — `flutter test test/widget/debts_screen_test.dart` (en CI)

- [x] **Entidades y casos de uso puros de dominio** (`DebtPayment`, `CustomerDebtSummary`, `SaveCustomerUseCase`, `ArchiveCustomerUseCase`, `RegisterDebtPaymentUseCase`) validando nombre/teléfono, abono `> 0` y `≤ pendingBalance` (CA-02, CA-03, CA-04, CA-05).
  - **Archivos estimados** — `lib/features/debts/domain/debt.dart`, `lib/features/debts/domain/debts_repository.dart`, `lib/features/debts/domain/debt_use_cases.dart`, `test/unit/debts_domain_test.dart`
  - **Comando de verificación** — `flutter test test/unit/debts_domain_test.dart` (en CI)

- [x] **Repositorio transaccional Drift (`DebtsRepositoryImpl`)** que verifica el saldo real dentro de `_db.transaction` antes de insertar en `debt_payments`, calcula `CustomerDebtSummary` reactivo y archiva clientes sin borrar historial (CA-02, CA-03, CA-04, CA-06).
  - **Archivos estimados** — `lib/features/debts/data/debts_repository_impl.dart`, `test/integration/debts_repository_test.dart`
  - **Comando de verificación** — `flutter test test/integration/debts_repository_test.dart` (en CI)

- [x] **Interfaz `DebtsScreen` y detalle de cliente** con resumen total, `DebtProgressBar`, filtro *Con deuda / Todos*, buscador, alta/edición/archivado de cliente, modal de abono (con botón rápido *Pagar todo*) e historial de ventas fiadas y abonos (CA-02, CA-03, CA-04, CA-05, CA-06, CA-07).
  - **Archivos estimados** — `lib/features/debts/presentation/debts_providers.dart`, `lib/features/debts/presentation/debts_screen.dart`, `lib/app/di/app_providers.dart`, `lib/app/navigation/app_shell.dart`, `test/widget/debts_screen_test.dart`
  - **Comando de verificación** — `flutter test test/widget/debts_screen_test.dart` (en CI)

- [x] **Validación de arquitectura y CI**: comprobar fronteras de capas y ubicación en local (`check_layers.py`, `check_placement.py`, `verify_cuts.py`) y verificar en GitHub Actions (`verify` + `security` + APK actualizado) (CA-07).
  - **Archivos estimados** — Todo el corte `04`
  - **Comando de verificación** — `python scripts/check_layers.py && python scripts/check_placement.py && python scripts/verify_cuts.py ""` (Run #11 `6fd75ee` en verde)

## Log de decisiones y bloqueos

| Fecha | Decisión o bloqueo | Motivo o siguiente acción |
| --- | --- | --- |
| 2026-12-27 | La validación de sobrepago (`amount <= pendingBalance`) se duplica dentro de `_db.transaction`. | Protege la integridad financiera incluso si se intenta abonar dos veces seguidas. |
| 2026-12-27 | Reversión planificada (código y datos). | En código: `git revert` de los commits del corte. En datos: la migración `v3 → 4` es estrictamente aditiva (solo agrega `debt_payments`). |
