# Plan del corte 03 — Ventas al contado y fiadas con descuento atómico de stock

- **Spec** — [Spec](../specs/03-ventas-contado-fiado.md)

## Tareas

- [x] **Migración de SQLite `schemaVersion = 2 → 3`** creando tablas `customers`, `sales` y `sale_items` con claves foráneas y preservando todos los datos previos de `v2` (CA-01).
  - **Archivos estimados** — `lib/core/database/app_database.dart`, `test/integration/sales_repository_test.dart`
  - **Comando de verificación** — `flutter test test/integration/sales_repository_test.dart` (en CI)

- [x] **Entidades y validaciones puras de dominio** para `SaleType`, `PaymentMethod`, `Customer`, `Sale`, `SaleItem`, `SaleDraft` y `CreateSaleUseCase` (carrito vacío, cantidades `≤ 0`, fiado sin cliente, pago inicial `< 0` o `> totalAmount`, cálculo de `debtAmount` y detección de falta de stock) (CA-02, CA-03, CA-04, CA-05, CA-06).
  - **Archivos estimados** — `lib/features/sales/domain/sale.dart`, `lib/features/sales/domain/sales_repository.dart`, `lib/features/sales/domain/create_sale_use_case.dart`, `test/unit/sales_domain_test.dart`
  - **Comando de verificación** — `flutter test test/unit/sales_domain_test.dart` (en CI)

- [x] **Repositorio transaccional Drift (`SalesRepositoryImpl`)** que en una única `_db.transaction` inserta `sales` y `sale_items` (con `unitCostAtSale` y `salePriceAtSale` congelados), descuenta `products.stockQuantity` (tope mínimo `0` tras confirmación), registra `stock_movements` (`"Venta #ID"`), y crea cliente rápido si es fiado (CA-02, CA-03, CA-04, CA-05, CA-07).
  - **Archivos estimados** — `lib/features/sales/data/sales_repository_impl.dart`, `test/integration/sales_repository_test.dart`
  - **Comando de verificación** — `flutter test test/integration/sales_repository_test.dart` (en CI)

- [x] **Pruebas negativas y de rollback atómico**: verificar rechazo ante carrito vacío, cantidad `≤ 0`, fiado sin cliente, pago inicial `< 0` / `> totalAmount`, cancelación ante advertencia de stock insuficiente, preservación de precio/costo histórico tras editar un producto y rollback total si falla una operación dentro de la transacción (CA-04, CA-05, CA-06, CA-07).
  - **Archivos estimados** — `test/unit/sales_domain_test.dart`, `test/integration/sales_repository_test.dart`
  - **Comando de verificación** — `flutter test test/unit test/integration` (en CI)

- [x] **Interfaz `+ Vender` y pantalla `NewSaleScreen`** con el tema cálido aprobado (`#C84B31` terracota), selector de productos activos, cantidades `+/-`, resumen de total/ganancia, selector Contado/Fiado con alta rápida de cliente, pago inicial opcional y diálogo de confirmación si falta stock (CA-02, CA-03, CA-05, CA-06).
  - **Archivos estimados** — `lib/features/sales/presentation/sales_providers.dart`, `lib/features/sales/presentation/new_sale_screen.dart`, `lib/app/di/app_providers.dart`, `lib/app/navigation/app_shell.dart`, `test/widget/new_sale_screen_test.dart`
  - **Comando de verificación** — `flutter test test/widget/new_sale_screen_test.dart` (en CI)

- [x] **Validación de arquitectura y CI**: comprobar fronteras de capas y ubicación en local (`check_layers.py`, `check_placement.py`, `verify_cuts.py`) y verificar en GitHub Actions (`verify` + `security` + APK actualizado) (CA-08).
  - **Archivos estimados** — Todo el corte `03`
  - **Comando de verificación** — `python scripts/check_layers.py && python scripts/check_placement.py && python scripts/verify_cuts.py ""` (Run #10 `4f18368` en verde)

## Log de decisiones y bloqueos

| Fecha | Decisión o bloqueo | Motivo o siguiente acción |
| --- | --- | --- |
| 2026-12-27 | Si el usuario confirma una venta sin stock suficiente, `stockQuantity` queda en `0` (nunca negativo). | Mantiene claridad operativa en mostrador sin permitir inventarios negativos corruptos. |
| 2026-12-27 | Si en un flujo `Fiado` el pago inicial cubre el 100 % del total, se registra como `contado` (`debtAmount = 0`). | Evita crear deudas falsas de `S/ 0.00`. |
| 2026-12-27 | Reversión planificada (código y datos). | En código: `git revert` de los commits del corte. En datos: la migración `v2 → 3` es estrictamente aditiva (solo agrega `customers`, `sales` y `sale_items`). |
