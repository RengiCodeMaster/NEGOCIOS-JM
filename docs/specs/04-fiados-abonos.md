# Spec del corte 04 — Clientes, cuentas por cobrar (fiados) y abonos

## Objetivo

El dueño/a del negocio necesita ver con claridad **quién le debe dinero (fiados)**, cuánto ha pagado cada cliente y cuánto le falta pagar, usando una **barra visual de progreso de cobro** (verde cobrado, ámbar pendiente) según `DESIGN.md`. Además debe poder registrar **abonos totales o parciales** en efectivo, Yape/Plin u otro medio, con validación estricta y transacción atómica para que nunca se cobre de más ni se pierda el historial.

Fuentes: [PRODUCT.md](../PRODUCT.md), [ARCHITECTURE.md](../ARCHITECTURE.md) y [DESIGN.md](../DESIGN.md).

## Alcance incluido

- Nueva tabla en SQLite (`AppDatabase`, migración `schemaVersion = 3 → 4` conservando datos previos):
  - `debt_payments` (abonos: `id`, `customerId`, `amount`, `paymentMethod`, `note`, `createdAt`).
- Componente visual optimizado en `lib/core/widgets/debt_progress_bar.dart` (barra de progreso cobrado verde palta `#2D6A4F` vs. pendiente ámbar lúcuma `#B76E00`).
- Capa `domain` pura (`lib/features/debts/domain/`):
  - Entidades `CustomerDebtSummary` (total fiado histórico, total cobrado = abonos, saldo pendiente), `DebtPayment`.
  - Casos de uso `SaveCustomerUseCase`, `ArchiveCustomerUseCase` y `RegisterDebtPaymentUseCase` (valida monto `> 0` y `≤ saldo pendiente`).
- Capa `data` (`lib/features/debts/data/`): `DebtsRepositoryImpl` con **transacción ACID** al registrar un abono (consulta saldo real dentro de la transacción antes de insertar en `debt_payments`, impidiendo sobrepagos incluso en llamadas seguidas).
- Capa `presentation` (`lib/features/debts/presentation/`): reemplaza el placeholder de la pestaña **Deudas** con:
  - Cabecera resumen con total por cobrar, total cobrado y `DebtProgressBar`.
  - Filtro rápido (*Con deuda* / *Todos*) y buscador por nombre de cliente.
  - Lista de clientes con saldo pendiente, barra de progreso individual y botón **Registrar abono**.
  - Vista de detalle del cliente con sus ventas fiadas e historial de abonos.
  - Alta/edición/archivado seguro de clientes (nunca borrado físico si tiene historial).
- Pruebas unitarias de dominio (incluidas pruebas negativas), pruebas de integración SQLite en memoria (saldo exacto, rechazo de sobrepago, migración `v3 → 4`, archivado seguro) y widget tests.

## Fuera de alcance

- Ingresos extra, gastos operativos y gráfico de anillo (corte `05`).
- Integración del total por cobrar y flujo de caja en la pantalla maestra `Inicio / Resumen` (corte `06`).
- Envío automático de recordatorios por WhatsApp API.
- Anulación o edición de abonos históricos (mejora futura).

## Datos y entidades

| Entidad o dato | Operación esperada | Restricción |
| --- | --- | --- |
| `Customer` (`customers`, ya existe desde `v3`) | Lectura, creación, edición y archivado (`isActive = false`) | `name`: obligatorio no vacío (máx. 60 caracteres). `phone`: opcional (máx. 20 caracteres). |
| `DebtPayment` (`debt_payments`) | Creación y lectura histórica | `customerId`: FK válida a `customers`. `amount`: `> 0` y `≤ saldo pendiente actual`. `paymentMethod`: `efectivo`, `yape_plin` u `otro`. `note`: opcional (máx. 120 caracteres). `createdAt`: fecha/hora local. |
| `CustomerDebtSummary` (calculado) | Solo lectura reactiva | `totalCharged = Σ sales.debtAmount` del cliente (saldo que quedó fiado al momento de cada venta). `totalAbonos = Σ debt_payments.amount`. `pendingBalance = totalCharged - totalAbonos` (siempre `≥ 0`). |

## Flujos o endpoints esperados

| Flujo o método y ruta | Actor y entrada | Resultado observable |
| --- | --- | --- |
| Consultar lista de deudores | Dueño/a abre la pestaña `Deudas` | Ve el resumen general con `DebtProgressBar`, la lista de clientes con deuda `> 0` (por defecto) y puede alternar a `Todos` o buscar por nombre. |
| Registrar abono parcial | Cliente debe `S/ 10.00`; dueño/a registra abono de `S/ 4.00` por `Yape / Plin` | Se inserta `DebtPayment`, el saldo baja a `S/ 6.00` y la `DebtProgressBar` avanza a `40 %` cobrado. |
| Registrar abono total | Cliente debe `S/ 6.00`; dueño/a toca `Pagar todo` (`S/ 6.00`) y confirma | Saldo queda en `S/ 0.00` y el cliente sale del filtro `Con deuda`, conservando su historial. |
| Intentar abono inválido (error) | Monto `≤ 0`, no numérico, o mayor al saldo pendiente (ej. abonar `S/ 7.00` debiendo `S/ 6.00`) | Rechazado con mensaje claro en español; no se inserta pago ni cambia el saldo. |
| Archivar cliente | Dueño/a archiva un cliente | Pasa a `isActive = false` y conserva intactas sus ventas fiadas y abonos históricos en SQLite. |

## Reglas de seguridad del corte

- No aplica autenticación ni roles remotos (app local de un solo dueño/a según `ARCHITECTURE.md`).
- La comprobación `amount <= pendingBalance` se ejecuta tanto en `domain` como dentro de la transacción SQLite en `data` para impedir sobrepagos bajo cualquier condición.
- Sin borrado físico de clientes ni de abonos históricos (`PRAGMA foreign_keys = ON`).

## Criterios de aceptación

- [ ] **CA-01** — Dado una base `v3` existente con clientes y ventas fiadas, al migrar a `schemaVersion = 4`, se crea `debt_payments` sin perder ningún dato previo.
- [ ] **CA-02** — Dado un cliente con una venta fiada de `debtAmount = 10.00` y sin abonos, al registrar un abono de `4.00`, su `pendingBalance` pasa a `6.00` y se guarda el `DebtPayment` con fecha y medio de cobro.
- [ ] **CA-03** — Dado un cliente con `pendingBalance = 6.00`, al registrar un abono de `6.00`, su saldo pasa a `0.00` y deja de aparecer en el filtro **Con deuda** (sigue visible en **Todos** con historial).
- [ ] **CA-04** — Dado un cliente con `pendingBalance = 6.00`, al intentar registrar un abono de `0`, `-2` o `6.01`, se rechaza con `DomainException` en español sin insertar registro ni alterar el saldo.
- [ ] **CA-05** — Dado un intento de guardar un cliente con nombre vacío o mayor a `60` caracteres (o teléfono `> 20`), se rechaza en `domain` con mensaje en español.
- [ ] **CA-06** — Dado un cliente archivado, pasa a `isActive = false` conservando intactas sus ventas fiadas y sus `debt_payments` históricos en SQLite.
- [ ] **CA-07** — Dado el código completo del corte, `check_layers.py`, `check_placement.py`, pruebas unitarias, de integración (incluyendo rechazo de sobrepago dentro de la transacción) y widget tests de `DeudasScreen` con `DebtProgressBar` pasan.
