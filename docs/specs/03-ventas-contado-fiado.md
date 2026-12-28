# Spec del corte 03 — Ventas al contado y fiadas con descuento atómico de stock

## Objetivo

El dueño/a del negocio necesita registrar ventas rápidas desde cualquier pantalla (botón `+ Vender` en terracota) tanto **al contado** (Efectivo, Yape/Plin/Transferencia u Otro) como **fiadas** (con cliente obligatorio y pago inicial opcional). Cada venta debe descontar el stock en una sola transacción atómica, congelar el precio y costo histórico de ese momento (para no alterar ganancias pasadas si cambia el precio después) y registrar la deuda exacta en la cuenta del cliente.

Fuentes: [PRODUCT.md](../PRODUCT.md), [ARCHITECTURE.md](../ARCHITECTURE.md) y [DESIGN.md](../DESIGN.md).

## Alcance incluido

- Nuevas tablas en SQLite (`AppDatabase`, migración `schemaVersion = 2 → 3` conservando datos previos):
  - `customers` (tabla mínima de clientes: id, nombre, teléfono opcional, `isActive`, `createdAt`; el módulo completo de abonos se entrega en el corte `04`).
  - `sales` (cabecera: tipo `contado` o `fiado`, medio de pago, `customerId` opcional/obligatorio en fiado, `totalAmount`, `paidAmount`, `debtAmount`, `createdAt`, `note`).
  - `sale_items` (detalle: `saleId`, `productId`, copia congelada de `productName`, `unitLabel`, `unitCostAtSale`, `salePriceAtSale`, `quantity`, `subtotal`).
- Capa `domain` pura (`lib/features/sales/domain/`): entidades, validación estricta de montos/cantidades/stock/fiado y caso de uso `CreateSaleUseCase` que retorna un resultado claro (incluyendo advertencia explícita si no hay stock suficiente antes de confirmar).
- Capa `data` (`lib/features/sales/data/`): `SalesRepositoryImpl` con **transacción ACID** única en Drift que:
  1. Inserta la venta (`sales`) y sus líneas (`sale_items`) con costo y precio congelados.
  2. Descuenta `stockQuantity` en `products` (si el usuario confirmó con falta de stock, descuenta hasta `0` sin dejar stock negativo).
  3. Inserta los `stock_movements` de tipo `ajuste` (motivo: `"Venta #ID"`).
  4. Si la venta es fiada y no existía el cliente, permite crearlo en la misma transacción.
- Capa `presentation` (`lib/features/sales/presentation/`):
  - Botón flotante `+ Vender` en `AppShell` (color `primary` terracota `#C84B31`).
  - Pantalla/hoja **Nueva venta**: selección rápida de productos activos, cantidades `+/-`, resumen de total y ganancia estimada, elección de **Contado** (Efectivo / Yape-Plin / Otro) o **Fiado** (selector/alta rápida de cliente + pago inicial opcional), diálogo de advertencia si falta stock y confirmación con resumen claro.
- Pruebas unitarias de dominio (incluidas pruebas negativas), pruebas de integración SQLite en memoria (rollback transaccional, costo histórico inmutable, migración `v2 → v3`) y widget tests.

## Fuera de alcance

- Gestión completa de clientes, historial de deudas y registro de **abonos** (corte `04`).
- Registro de gastos operativos e ingresos extra (corte `05`).
- Gráficos y tarjeta héroe de la pantalla maestra `Inicio / Resumen` (corte `06`).
- Anulación o devolución de ventas completadas (posible mejora futura).
- Impresión de ticket o envío automático por WhatsApp.

## Datos y entidades

| Entidad o dato | Operación esperada | Restricción |
| --- | --- | --- |
| `Customer` (`customers`) | Lectura y alta rápida desde venta fiada | `name`: obligatorio no vacío (máx. 60 caracteres). `phone`: opcional (máx. 20 caracteres). `isActive`: booleano (por defecto `true`). |
| `Sale` (`sales`) | Creación y lectura | `type`: `contado` o `fiado`. `paymentMethod`: `efectivo`, `yape_plin` u `otro`. `totalAmount`: `> 0`. `paidAmount`: `≥ 0` y `≤ totalAmount`. `debtAmount = totalAmount - paidAmount`. En `contado`, `paidAmount == totalAmount` y `debtAmount == 0`. En `fiado`, `customerId` es obligatorio y `debtAmount > 0` (si el pago inicial cubre el 100 %, se guarda como `contado`). |
| `SaleItem` (`sale_items`) | Creación y lectura | `quantity`: entero `> 0`. `unitCostAtSale`: `≥ 0` (copia histórica del producto). `salePriceAtSale`: `> 0` (copia histórica del producto). `subtotal = salePriceAtSale * quantity`. |

## Flujos o endpoints esperados

| Flujo o método y ruta | Actor y entrada | Resultado observable |
| --- | --- | --- |
| Registrar venta al contado | Dueño/a toca `+ Vender`, agrega 2 chupetes (`S/ 1.50`) y 1 gelatina (`S/ 2.00`), elige `Contado · Efectivo` y confirma | Se crea `Sale` (`totalAmount = 5.00`, `paidAmount = 5.00`, `debtAmount = 0`), 2 `SaleItem` con costo histórico congelado, se descuenta el stock y se registran los `stock_movements`. |
| Registrar venta fiada con pago inicial | Dueño/a agrega productos por `S/ 10.00`, elige `Fiado`, selecciona/crea cliente `"Carlos"`, ingresa pago inicial `S/ 4.00` y confirma | Se crea `Sale` (`type = fiado`, `paidAmount = 4.00`, `debtAmount = 6.00`, `customerId` válido), se descuenta el stock y queda trazabilidad de la deuda para el corte `04`. |
| Vender sin stock suficiente (advertencia) | Dueño/a intenta vender `5` unidades cuando solo quedan `2` | La app muestra advertencia clara (*"Solo quedan 2 u.; ¿confirmar la venta igual?"*). Si cancela, no cambia nada. Si confirma, registra la venta y deja el stock en `0` (sin números negativos). |
| Cambiar precio de un producto después de vender | Dueño/a vende a `S/ 1.50` (costo `0.50`) y luego edita el producto a `S/ 2.00` (costo `0.80`) | El `SaleItem` histórico sigue mostrando `salePriceAtSale = 1.50` y `unitCostAtSale = 0.50`. |
| Error / validación negativa | Carrito vacío, cantidad `≤ 0`, fiado sin cliente, pago inicial `< 0` o pago inicial `> totalAmount` | La operación se rechaza en `domain` con mensaje claro en español; no se inserta venta ni se modifica stock. |

## Reglas de seguridad del corte

- No aplica autenticación ni roles remotos (app local de un solo dueño/a en su dispositivo según `ARCHITECTURE.md`).
- Todas las reglas de dinero, cantidades y deuda se validan en `domain` antes de abrir la transacción.
- Escritura estrictamente atómica (`_db.transaction`): si falla cualquier inserción o actualización intermedia (ej. FK inválida o error de disco), SQLite revierte toda la venta, sus ítems y el descuento de stock.
- Sin borrado físico de ventas ni productos referenciados (`PRAGMA foreign_keys = ON`).

## Criterios de aceptación

- [ ] **CA-01** — Dado una base `v2` existente con `business_settings`, `categories`, `products` y `stock_movements`, al migrar a `schemaVersion = 3`, se crean `customers`, `sales` y `sale_items` sin perder datos previos.
- [ ] **CA-02** — Dado un carrito válido con productos activos, al confirmar una venta **al contado**, se persisten `Sale` y `SaleItem` con `debtAmount == 0`, `paidAmount == totalAmount`, se descuenta el stock y se insertan los `stock_movements` en una sola transacción.
- [ ] **CA-03** — Dado un carrito válido por `10.00`, al confirmar una venta **fiada** con cliente válido y pago inicial `4.00`, se guarda `type = fiado`, `paidAmount = 4.00`, `debtAmount = 6.00` y `customerId` correcto; si el pago inicial es `0`, `debtAmount = 10.00`.
- [ ] **CA-04** — Dado un producto vendido a `salePrice = 1.50` / `unitCost = 0.50`, al cambiar después los precios del producto, la venta histórica conserva `salePriceAtSale = 1.50` y `unitCostAtSale = 0.50`.
- [ ] **CA-05** — Dado una venta cuya cantidad supera el stock disponible, la app solicita confirmación explícita; si el usuario cancela no se altera nada, y si confirma la venta se guarda y el stock queda en `0` (nunca negativo).
- [ ] **CA-06** — Dado un intento inválido (carrito vacío, cantidad `≤ 0`, fiado sin cliente, pago inicial `< 0`, o pago inicial `> totalAmount`), `domain` rechaza la operación con `DomainException` en español y no altera SQLite.
- [ ] **CA-07** — Dado un fallo dentro de la transacción de venta, SQLite revierte por completo `sales`, `sale_items`, `products.stockQuantity` y `stock_movements` (rollback atómico verificado en prueba de integración).
- [ ] **CA-08** — Dado el código completo del corte, `check_layers.py`, `check_placement.py`, pruebas unitarias, de integración y de widget pasan.
