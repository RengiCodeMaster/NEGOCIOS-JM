# Índice de cortes

Lista los cortes en orden de ejecución. Estados válidos `pendiente`, `en-curso`, `qa` y `listo`.

Usa la [plantilla de spec](../templates/spec.md) completa. Mantén `pendiente` hasta que el usuario apruebe en el chat la spec estándar o, en un corte crítico, la spec y después el plan. Pasa a `en-curso` solo con dependencias listas y a `qa` al entregar la versión al subagente. Solo su informe favorable permite `listo`. Al cerrar puedes proponer la siguiente spec en el chat. La [salida a producción](../produccion.md) requiere autorización aparte.

Usa ID numérico único y nombre con riesgo, por ejemplo `Crítico — Pagos` o `Estándar — Listado`. Indica dependencias anteriores separadas por comas o `—`. Enlaza `[Spec](01-nombre.md)` desde el inicio. El plan usa el mismo nombre en `docs/plans/`, enlaza `[Spec](../specs/01-nombre.md)` e identifica el criterio en cada tarea, por ejemplo `- [ ] Comprobar permisos (CA-01)`. Conserva la tabla al final.

Completa cada sección de la spec. En un plan crítico, cubre todos sus criterios en la sección Tareas. Una tarea puede cubrir varios criterios.

En QA enlaza la spec por nombre. Mantén las tablas y documenta cada criterio con una fila como `| CA-01 | PASS | El listado muestra los tres registros esperados |`. Conserva el 401 esperado sin autenticación y el 403 sin permiso. Escribe primero el código observado y después la evidencia. Marca PASS solo si coincide con el esperado. Usa `No aplica — motivo` en la celda de resultado de las pruebas no pertinentes. Completa bloqueos y hallazgos aunque no haya ninguno. En Veredicto escribe `**APROBADO** — motivo` o `**DEVUELTO** — motivo`.

| ID | Nombre del corte | Depende de | Estado | Enlace a spec |
| --- | --- | --- | --- | --- |
| 01 | Estándar — Base Flutter, SQLite, tema cálido y ajustes del negocio | — | listo | [Spec](01-base-tema-ajustes.md) |
| 02 | Estándar — Catálogo de productos y control de stock | 01 | en-curso | [Spec](02-catalogo-stock.md) |
| 03 | Crítico — Ventas al contado y fiadas con descuento atómico de stock | 02 | pendiente | [Spec](03-ventas-contado-fiado.md) |
| 04 | Crítico — Clientes, cuentas por cobrar (fiados) y abonos | 03 | pendiente | [Spec](04-fiados-abonos.md) |
| 05 | Estándar — Finanzas: ingresos extra, gastos y gráfico de anillo | 01 | pendiente | [Spec](05-finanzas-gastos.md) |
| 06 | Estándar — Resumen de ganancias, gráficos comparativos y alertas | 03, 04, 05 | pendiente | [Spec](06-resumen-graficos.md) |
| 07 | Crítico — Respaldo y restauración local de la base de datos | 06 | pendiente | [Spec](07-respaldo-restauracion.md) |
| 08 | Crítico — Firma digital y generación del APK de producción | 07 | pendiente | [Spec](08-firma-apk-produccion.md) |
