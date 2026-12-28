# Spec del corte 05 — Finanzas: ingresos extra, gastos y gráfico de anillo

## Objetivo

El dueño/a del negocio necesita registrar sus **gastos operativos** (insumos, envases, transporte, servicios, otros) y sus **ingresos extra** (ej. un encargo o ingreso fuera del catálogo) y ver visualmente **«¿En qué se fue mi plata?»** mediante un **gráfico de anillo interactivo con `fl_chart`** según `DESIGN.md`, con porcentajes claros y el total de gastos en el centro.

Fuentes: [PRODUCT.md](../PRODUCT.md), [ARCHITECTURE.md](../ARCHITECTURE.md) y [DESIGN.md](../DESIGN.md).

## Alcance incluido

- Nueva tabla en SQLite (`AppDatabase`, migración `schemaVersion = 4 → 5` conservando datos previos):
  - `cash_movements` (`id`, `type`: `gasto` o `ingreso_extra`, `category`, `amount`, `note`, `occurredAt`, `createdAt`).
- Componente visual en `lib/core/widgets/expense_donut_chart.dart` usando **`fl_chart`** (`PieChart` con secciones interactivas, centro con total gastado y leyenda con porcentajes legibles, respetando la paleta cálida de `DESIGN.md` y accesibilidad en texto).
- Capa `domain` pura (`lib/features/finance/domain/`):
  - Entidades `CashMovementType`, `ExpenseCategory`, `CashMovement`, `CategoryExpenseBreakdown`.
  - Caso de uso `SaveCashMovementUseCase` (valida monto `> 0`, categoría obligatoria, nota máx. `120` caracteres).
- Capa `data` (`lib/features/finance/data/`): `FinanceRepositoryImpl` con Drift para crear, editar y consultar movimientos por rango de fechas/periodo.
- Capa `presentation` (`lib/features/finance/presentation/`): reemplaza el placeholder de la pestaña **Finanzas** con:
  - Selector de periodo (*Hoy*, *Semana*, *Mes*).
  - Resumen de ingresos extra vs. gastos del periodo.
  - Gráfico de anillo **«¿En qué se fue mi plata?»** (`ExpenseDonutChart`) con leyenda de categorías y porcentajes.
  - Lista cronológica de movimientos con filtro (*Todos*, *Gastos*, *Ingresos*).
  - Hoja/diálogo para registrar un nuevo **Gasto** o **Ingreso extra**.
- Pruebas unitarias de dominio (incluidas pruebas negativas y cálculo exacto de porcentajes del anillo), pruebas de integración SQLite (`v4 → 5`) y widget tests de `FinanceScreen`.

## Fuera de alcance

- Cálculo unificado de ganancia neta y flujo de caja total (ventas + abonos + gastos) en la pantalla maestra `Inicio / Resumen` (corte `06`).
- Vínculo automático de una compra de reposición con el stock de un producto (mejora futura).
- Exportación/restauración de respaldo local (corte `07`).

## Datos y entidades

| Entidad o dato | Operación esperada | Restricción |
| --- | --- | --- |
| `CashMovement` (`cash_movements`) | Creación, lectura y edición | `type`: `gasto` o `ingreso_extra`. `category`: obligatoria (Insumos, Envases, Transporte, Servicios, Otros o personalizada). `amount`: `> 0`. `note`: opcional (máx. 120 caracteres). `occurredAt`: fecha del movimiento. |
| `CategoryExpenseBreakdown` (calculado) | Solo lectura para el gráfico | Agrupa gastos del periodo por categoría y calcula `percentage = categoryTotal / totalExpenses * 100`. |

## Flujos o endpoints esperados

| Flujo o método y ruta | Actor y entrada | Resultado observable |
| --- | --- | --- |
| Registrar un gasto | Dueño/a toca `+ Movimiento`, elige `Gasto`, categoría `Insumos`, monto `S/ 25.00`, nota `"Azúcar y bolsas"` y guarda | Se guarda en SQLite, suma al total gastado del periodo y actualiza inmediatamente el gráfico de anillo y su leyenda. |
| Registrar un ingreso extra | Dueño/a elige `Ingreso extra`, categoría `Otros`, monto `S/ 15.00` y guarda | Se guarda en SQLite, suma a ingresos extra y aparece en la lista con signo `+` en verde palta. |
| Cambiar periodo (`Hoy` / `Semana` / `Mes`) | Dueño/a selecciona `Semana` o `Mes` | Filtra la lista y recalcula el total gastado y el gráfico de anillo únicamente con los movimientos del periodo elegido. |
| Error de validación | Monto `≤ 0`, vacío/no numérico o nota `> 120` caracteres | Rechazado con `DomainException` en español; no se guarda en SQLite. |

## Reglas de seguridad del corte

- No aplica autenticación ni roles remotos (app local de un solo dueño/a según `ARCHITECTURE.md`).
- Todas las validaciones se ejecutan en `domain` antes de escribir en `data`.
- Sin borrado silencioso de movimientos financieros en esta versión (edición controlada si es necesario).

## Criterios de aceptación

- [ ] **CA-01** — Dado una base `v4` existente, al migrar a `schemaVersion = 5`, se crea `cash_movements` sin perder datos previos.
- [ ] **CA-02** — Dado un dueño/a en `Finanzas`, al registrar un `gasto` de `25.00` en `Insumos` y otro de `25.00` en `Envases`, el total gastado es `50.00` y el desglose para el anillo muestra `50 %` cada uno.
- [ ] **CA-03** — Dado un dueño/a en `Finanzas`, al registrar un `ingreso_extra` de `15.00`, aparece en el resumen de ingresos extra y no distorsiona el gráfico de gastos.
- [ ] **CA-04** — Dado un intento de guardar monto `0`, `-5` o nota `> 120` caracteres, `domain` rechaza la operación con `DomainException` en español y no altera SQLite.
- [ ] **CA-05** — Dado el cambio de periodo (`Hoy`, `Semana`, `Mes`), la lista y el gráfico solo incluyen movimientos dentro de ese rango de fechas.
- [ ] **CA-06** — Dado el código completo del corte, `check_layers.py`, `check_placement.py`, pruebas unitarias, de integración y widget tests de `FinanceScreen` con `ExpenseDonutChart` pasan.
