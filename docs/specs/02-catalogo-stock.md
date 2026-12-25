# Spec del corte 02 — Catálogo de productos y control de stock

## Objetivo

El dueño/a del negocio (por ejemplo, quien vende chupetes, gelatinas u otros productos) necesita registrar sus categorías y productos con costo unitario, precio de venta y stock inicial, ver automáticamente cuánto gana por unidad y controlar visualmente su inventario (entradas por producción/compra, ajustes y mermas) con historial trazable y alertas de stock bajo.

Fuentes: [PRODUCT.md](../PRODUCT.md), [ARCHITECTURE.md](../ARCHITECTURE.md) y [DESIGN.md](../DESIGN.md).

## Alcance incluido

- Nuevas tablas en SQLite (`AppDatabase`, migración `schemaVersion = 1 → 2` conservando `business_settings`):
  - `categories` (ej. *Chupetes*, *Gelatinas*, *Otros*).
  - `products` (nombre, categoría, costo unitario, precio de venta, unidad de medida, stock actual, umbral de stock bajo opcional y bandera `isActive` para archivado seguro).
  - `stock_movements` (historial inmutable de entradas, ajustes y mermas con cantidad, motivo y fecha).
- Capa `domain` pura (`lib/features/catalog/domain/`): entidades, validación de reglas de negocio, cálculo de margen unitario y casos de uso (`SaveCategoryUseCase`, `SaveProductUseCase`, `ArchiveProductUseCase`, `AdjustStockUseCase`).
- Capa `data` (`lib/features/catalog/data/`): repositorio con Drift y transacciones atómicas al crear producto con stock inicial o registrar un movimiento de stock.
- Capa `presentation` (`lib/features/catalog/presentation/`): reemplaza el placeholder de la pestaña **Stock** con:
  - Buscador rápido y filtro por categoría (*Todos*, *Stock bajo*, categorías creadas).
  - Tarjetas de producto con **medidor visual de nivel de stock** (`StockLevelMeter`: verde suficiente, ámbar por acabarse, rojo agotado) según `DESIGN.md`, precio de venta, costo y **ganancia unitaria**.
  - Formulario para crear/editar producto y categoría (con opción de crear categoría al vuelo).
  - Hoja/diálogo para **Entrada / Ajuste / Merma** de stock con motivo.
  - Archivado seguro (no borrado físico) para preservar historial futuro de ventas.
- Pruebas unitarias de dominio, pruebas de integración SQLite en memoria (incluyendo migración `v1 → v2` y transacciones de stock) y widget tests de la pantalla `Stock`.

## Fuera de alcance

- Descuento automático de stock por ventas (corte `03`).
- Vínculo automático de reposición con gastos en Finanzas (corte `05`).
- Alertas de stock bajo en la pantalla maestra `Inicio / Resumen` (corte `06`).
- Código de barras, fotos de productos o variantes complejas (talla/color).

## Datos y entidades

| Entidad o dato | Operación esperada | Restricción |
| --- | --- | --- |
| `Category` (`categories`) | Lectura, creación y edición | `name`: texto obligatorio no vacío (máx. 40 caracteres), único sin distinguir mayúsculas/minúsculas. |
| `Product` (`products`) | Lectura, creación, edición y archivado (`isActive = false`) | `name`: obligatorio (máx. 60 caracteres). `unitCost`: `≥ 0`. `salePrice`: `> 0`. `stockQuantity`: entero `≥ 0`. `unitLabel`: obligatorio (ej. `u.`, `vaso`, `paq.`, máx. 12 caracteres). `lowStockThreshold`: entero `≥ 0` opcional (si es nulo usa el umbral de `BusinessSettings`). |
| `StockMovement` (`stock_movements`) | Creación y lectura histórica por producto | `productId`: FK válida. `type`: `entrada`, `ajuste` o `merma`. `quantityDelta`: entero `≠ 0`. `reason`: texto opcional (máx. 120 caracteres). `createdAt`: fecha/hora local. |

## Flujos o endpoints esperados

| Flujo o método y ruta | Actor y entrada | Resultado observable |
| --- | --- | --- |
| Crear categoría | Dueño/a crea `"Chupetes"` o `"Gelatinas"` | Se persiste en SQLite y aparece como filtro en `Stock`; si el nombre ya existe o está vacío, muestra error en español. |
| Crear producto con stock inicial | Dueño/a ingresa nombre `"Chupete de fresa"`, costo `0.50`, venta `1.50`, unidad `u.`, stock inicial `20` | Se guarda el producto, se registra un movimiento inicial de `entrada` (`+20`) en la misma transacción, y la tarjeta muestra **ganancia unitaria `S/ 1.00`** y barra de stock en verde. |
| Editar producto (error de validación) | Dueño/a intenta guardar nombre vacío, costo `< 0`, venta `≤ 0` o stock `< 0` | No se guarda en SQLite; muestra error claro junto al campo inválido. |
| Registrar entrada o merma de stock | Dueño/a abre un producto y registra `+15` (*entrada: producción del día*) o `-2` (*merma: se derritió*) | En transacción atómica se actualiza `stockQuantity` y se guarda el `StockMovement`; si la merma/ajuste dejaría el stock `< 0`, se rechaza con mensaje claro. |
| Archivar producto | Dueño/a elige *Archivar* y confirma | El producto pasa a `isActive = false`, deja de aparecer en la lista activa y no se elimina físicamente de SQLite. |

## Reglas de seguridad del corte

- No aplica autenticación ni roles remotos (uso local de un solo dueño/a en su dispositivo según `ARCHITECTURE.md`).
- Todas las validaciones se ejecutan en `domain` antes de escribir en `data`.
- La actualización de `stockQuantity` y la inserción de `stock_movements` ocurren siempre en una **transacción atómica** de Drift para evitar inconsistencias.
- Sin borrado físico de productos para proteger la integridad de reportes históricos de cortes posteriores.

## Criterios de aceptación

- [ ] **CA-01** — Dado una base `v1` existente con `business_settings`, al migrar a `schemaVersion = 2`, se crean `categories`, `products` y `stock_movements` sin perder la configuración previa del negocio.
- [ ] **CA-02** — Dado un dueño/a en `Stock`, al crear un producto válido con costo `0.50`, precio venta `1.50` y stock inicial `20`, se guarda en SQLite, se crea un `StockMovement` de tipo `entrada` (`+20`) y se muestra la ganancia unitaria (`1.00`) con `StockLevelMeter`.
- [ ] **CA-03** — Dado un intento de crear/editar producto con nombre vacío, costo `< 0`, precio venta `≤ 0` o stock `< 0` (o categoría vacía/duplicada), la validación de dominio rechaza la operación y muestra error en español sin modificar SQLite.
- [ ] **CA-04** — Dado un producto con stock `10`, al registrar una `entrada` de `+15`, el stock pasa a `25`; al registrar una `merma` de `-5`, pasa a `20`; al intentar restar `-25` (quedaría negativo), se rechaza sin alterar stock ni insertar movimiento.
- [ ] **CA-05** — Dado un producto activo con stock `≤ umbral` (o `0`), la vista `Stock` lo identifica en el filtro **Stock bajo** y pinta su `StockLevelMeter` en ámbar (bajo) o rojo (agotado).
- [ ] **CA-06** — Dado un producto activo, al archivarlo, pasa a `isActive = false` y desaparece del listado principal conservando su registro e historial en SQLite.
- [ ] **CA-07** — Dado el código completo del corte, `python scripts/check_layers.py` y `python scripts/check_placement.py` terminan con código `0`, y las pruebas unitarias, de integración y de widget del módulo pasan.
