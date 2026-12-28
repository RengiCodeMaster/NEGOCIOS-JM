# Spec del corte 06 — Resumen de ganancias, gráficos comparativos y alertas

## Objetivo

El dueño/a del negocio necesita que la pestaña **Inicio / Resumen** muestre en segundos cómo va su negocio en el periodo elegido (*Hoy*, *Semana*, *Mes*): **ganancia neta** (margen de ventas menos gastos operativos), **dinero en caja** (cobrado realmente en ventas + abonos + ingresos extra menos gastos), **total por cobrar (fiados)**, el gráfico comparativo **«¿Cómo voy?» (Entró vs. Gastó)** con `fl_chart`, la lista visual **«Lo que más deja ganancia»** y las **alertas de stock bajo** con `StockLevelMeter`.

Fuentes: [PRODUCT.md](../PRODUCT.md), [ARCHITECTURE.md](../ARCHITECTURE.md) y [DESIGN.md](../DESIGN.md).

## Alcance incluido

- Sin cambios de esquema SQLite (reutiliza las tablas existentes `v5`: `sales`, `sale_items`, `debt_payments`, `cash_movements`, `products`, `business_settings`).
- Dos componentes visuales optimizados en `lib/core/widgets/`:
  - `income_expense_bar_chart.dart` (**`fl_chart`** `BarChart` comparativo de **Entró** en verde palta `#2D6A4F` vs. **Gastó** en vino `#9B2C2C`, con *tooltip* táctil y etiquetas cortas legibles).
  - `top_products_bar_list.dart` (barras horizontales optimizadas a 60 fps con nombre del producto, barra proporcional y ganancia generada).
- Capa `domain` pura (`lib/features/dashboard/domain/`):
  - `DashboardPeriod` (`hoy`, `semana`, `mes`), `DailyCashPoint`, `TopProductProfit`, `DashboardSummary` (cálculo puro y verificable de ganancia neta vs. caja vs. fiados).
  - `dashboard_repository.dart` (interfaz de lectura agregada).
- Capa `data` (`lib/features/dashboard/data/`): `DashboardRepositoryImpl` que consulta Drift de forma reactiva (sin modificar datos) y calcula los indicadores exactos.
- Capa `presentation` (`lib/features/dashboard/presentation/`): reemplaza el placeholder de **Inicio** con la pantalla maestra aprobada en `DESIGN.md`:
  - Selector de periodo (*Hoy*, *Semana*, *Mes*).
  - Cabecera héroe con `Ganancia neta`, `En caja` y `Fiados por cobrar`.
  - Gráfico de barras **«¿Cómo voy?»** (`IncomeExpenseBarChart`).
  - Lista **«Lo que más deja ganancia»** (`TopProductsBarList`).
  - Alertas de **Stock bajo** con `StockLevelMeter`.
  - En tablet/horizontal (`≥ 600 dp`), los gráficos se acomodan en dos columnas lado a lado.
- Pruebas unitarias de cálculo (separación exacta ganancia vs. caja vs. fiados), pruebas de integración con SQLite en memoria y widget tests de `DashboardScreen`.

## Fuera de alcance

- Exportación y restauración local del archivo SQLite (corte `07`).
- Sincronización en la nube o reportes PDF/Excel.

## Datos y entidades

| Entidad o dato | Operación esperada | Restricción |
| --- | --- | --- |
| `DashboardSummary` (calculado) | Solo lectura reactiva | `grossSales = Σ sale_items.subtotal`. `salesProfit = Σ (salePriceAtSale - unitCostAtSale) * quantity`. `expenses = Σ cash_movements(gasto)`. `extraIncome = Σ cash_movements(ingreso_extra)`. `netProfit = salesProfit + extraIncome - expenses`. `cashInHand = Σ sales.paidAmount + Σ debt_payments.amount + extraIncome - expenses`. `pendingDebts = max(0, Σ sales.debtAmount - Σ debt_payments.amount)` (total histórico activo). |
| `DailyCashPoint` (calculado) | Solo lectura para el gráfico | Serie diaria del periodo con `income` y `expense`. |
| `TopProductProfit` (calculado) | Solo lectura para el ranking | Top 3–5 productos ordenados por ganancia generada descendente usando el costo/precio histórico congelado en `sale_items`. |

## Flujos o endpoints esperados

| Flujo o método y ruta | Actor y entrada | Resultado observable |
| --- | --- | --- |
| Consultar `Inicio` sin movimientos | Dueño/a recién instalado | Muestra `S/ 0.00` en ganancia, caja y fiados, estado vacío amable en gráficos y sin alertas de error. |
| Consultar `Inicio` con ventas, fiado, abono y gasto | Dueño/a registra venta contado, venta fiada, abono parcial y gasto de insumos | Separa claramente **Ganancia neta** vs. **En caja** vs. **Por cobrar**, actualiza el gráfico de barras «¿Cómo voy?» y muestra los productos que más ganancia dejaron. |
| Cambiar periodo (`Hoy` / `Semana` / `Mes`) | Dueño/a cambia la pestaña de periodo | Recalcula ganancia, caja, barras comparativas y ranking usando solo los registros del periodo seleccionado (manteniendo `Por cobrar` como deuda total pendiente). |
| Ver alertas de stock bajo | Existen productos activos con `stockQuantity ≤ umbral` | Aparecen listados con `StockLevelMeter` en ámbar o rojo. |

## Reglas de seguridad del corte

- Solo lectura local (`SELECT` sin escrituras) sobre SQLite privado del dispositivo.
- Todos los cálculos de dinero y ganancia viven en `domain` para poder probarlos en aislamiento sin UI ni BD.

## Criterios de aceptación

- [ ] **CA-01** — Dado una venta contado (`total=10`, `costo=4`), una venta fiada (`total=10`, `costo=4`, `pagado=2`, `deuda=8`), un abono (`3`), un ingreso extra (`5`) y un gasto (`6`), el cálculo de dominio devuelve: `netProfit = 11.00`, `cashInHand = 14.00` y `pendingDebts = 5.00`.
- [ ] **CA-02** — Dado un cambio de precio en el catálogo posterior a una venta, `netProfit` y `TopProductProfit` siguen usando `unitCostAtSale` y `salePriceAtSale` congelados en `sale_items`.
- [ ] **CA-03** — Dado una lista de productos activos con stock `≤ umbral`, `DashboardScreen` muestra la sección **Stock bajo** con `StockLevelMeter`.
- [ ] **CA-04** — Dado datos en el periodo, `DashboardScreen` renderiza `IncomeExpenseBarChart` (`fl_chart`) y `TopProductsBarList` sin desbordes ni errores en móvil (`< 600 dp`) ni en tablet (`≥ 600 dp`).
- [ ] **CA-05** — Dado el código completo del corte, `check_layers.py`, `check_placement.py`, pruebas unitarias, de integración y widget tests pasan.
