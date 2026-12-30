# QA del corte 03 — Ventas al contado y fiadas con descuento atómico de stock

- **Spec** — [03-ventas-contado-fiado.md](03-ventas-contado-fiado.md)
- **Entorno** — Windows con Python 3 y Git Bash, copia de fuentes de `622a15277e9c2b30b8004a48ea053cb4c9ba61c2` y registros de GitHub Actions del mismo SHA · subagente independiente qa_ventas · a805a84c32c1ad8523a94e17b8165500268d578c5f75dec757d25acc76e98dbf · 673340184f819e1b886d1a7749e1493d6abaeaa1618819396cbcbe07d43dda72

## Criterios de aceptación

| Criterio | Resultado | Evidencia observada |
| --- | --- | --- |
| CA-01 | FAIL | La migración acumulada a v5 contiene el paso aditivo `from < 3`. La CI partió de una base v1 con ajustes y comprobó el catálogo vacío. Falta ejecutar Drift sobre una base v2 con registros previos en las cuatro tablas e inspeccionarlos tras la migración. [Migración](../../lib/core/database/app_database.dart#L162), [pruebas de CI](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52686310212/job/163052154363). |
| CA-02 | PASS | Dominio comprobó total y pago de 5.00 y deuda de 0. SQLite ejecutó la venta de 4.50, la deuda quedó en 0, el stock bajó de 10 a 7 y se encontró el movimiento −3. Inspeccioné las escrituras de cabecera, detalle, producto y movimiento dentro de `_db.transaction`. [Pruebas de CI](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52686310212/job/163052154363), [transacción](../../lib/features/sales/data/sales_repository_impl.dart#L32). |
| CA-03 | FAIL | Dominio comprobó 10.00 − 4.00 = 6.00 con un repositorio simulado y SQLite comprobó un cliente nuevo y una deuda de 4.00 sobre una venta de 6.00. Falta comprobar en SQLite los dos casos de 10.00, con pago inicial de 4.00 y de 0. El cálculo actual permite un fiado con deuda redondeada a 0.00. [Pruebas de CI](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52686310212/job/163052154363), [validación](../../lib/features/sales/domain/sale.dart#L179). |
| CA-04 | PASS | SQLite releyó el detalle de una venta después de editar el producto. El precio histórico conservó 1.50 y el costo 0.50. [Prueba SQLite](../../test/integration/sales_repository_test.dart#L62), [registro](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52686310212/job/163052154363). |
| CA-05 | PASS | El widget mostró «Stock insuficiente» y «Cancelar» dejó vacío el repositorio simulado. Dominio verificó el resultado de confirmación y SQLite confirmó que pedir 5 con 2 disponibles deja el stock en 0. La revisión visual y la ejecución del flujo en Android siguen pendientes. [Pruebas de CI](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52686310212/job/163052154363). |
| CA-06 | FAIL | Pasaron las pruebas de carrito vacío, cantidad ≤ 0, cliente ausente y pagos negativos y en exceso en los valores probados. El umbral permite `10.00005` para un total de `10.00` y abre la transacción. Faltó evidencia de SQLite intacto después de cada rechazo. [Registro](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52686310212/job/163052154363), [comparación](../../lib/features/sales/domain/sale.dart#L184). |
| CA-07 | FAIL | El fallo al procesar la segunda línea dejó vacía la consulta de ventas y devolvió el stock de la primera a 10. La prueba termina ahí y ninguna aserción consulta directamente `sale_items` ni `stock_movements` después del fallo. [Prueba SQLite](../../test/integration/sales_repository_test.dart#L147), [registro](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52686310212/job/163052154363). |
| CA-08 | PASS | Ambos controles pasaron sobre el código archivado del SHA. `bash scripts/verify.sh` pasó en Windows con el aviso esperado por Flutter ausente. En el mismo SHA la CI pasó ambos sensores, 48 pruebas unitarias y de integración, 9 de widgets y una ejecución adicional de integración. La revisión de responsabilidades situó el cálculo en dominio, las escrituras y claves foráneas en datos y el flujo en presentación. [Registro](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52686310212/job/163052154363). |

## Pruebas en navegador

| Flujo probado | Resultado | Errores de consola | Errores de red |
| --- | --- | --- | --- |
| Nueva venta | No aplica — aplicación Android sin versión web | No aplica — sin consola web | No aplica — flujo local |

## Pruebas negativas de permisos

El flujo utiliza la base privada de la instalación Android y un propietario por dispositivo.

| Caso | Resultado esperado | Resultado observado | PASS / FAIL |
| --- | --- | --- | --- |
| Solicitud sin autenticar | 401 | Sin rutas privadas HTTP | No aplica — app local |
| Cuenta autenticada sin permiso | 403 | Sin roles remotos | No aplica — acceso local único |
| Acceso a datos ajenos | Acceso denegado según la spec, sin revelar ni modificar datos | Sin cuentas separadas | No aplica — un propietario por dispositivo |

## Bloqueos y comprobaciones que no aplican

- Windows no tenía Flutter, Dart, `adb` ni Android SDK en las ubicaciones comprobadas. El job Android del SHA ejecutó `tests/android/settings_smoke.py` para ajustes y catálogo. La prueba de ventas existente usa un repositorio simulado a 800 dp y no abre la app con su tema y navegación. Quedaron pendientes la revisión visual móvil y tablet, el teclado y foco, los estados de carga y error, los textos largos, las acciones táctiles y el flujo real con datos locales. El seed externo es inaplicable y los datos de ejemplo se preparan en la instalación de prueba. [Registro Android](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52686310212/job/163055064020), [prueba de widget](../../test/widget/new_sale_screen_test.dart#L117), [runbook](../runbook.md#seed-y-acceso-de-prueba).
- La revisión estática constató el color terracota del FAB, etiquetas de cantidad, el tema de la app y el contraste con la referencia en el acceso desde Stock, donde falta `Vender`. Faltó una ejecución para comprobar tamaños y legibilidad contra la ficha en ambos anchos. [Ficha de diseño](../DESIGN.md), [navegación](../../lib/app/navigation/app_shell.dart#L146).
- AppSec. El flujo guarda datos mediante parámetros de Drift y activa `PRAGMA foreign_keys = ON`. La validez de importes falla en los límites indicados. La CI reportó cero fugas y cero hallazgos de Semgrep. El paso Pub revisó versiones directas con `dart pub outdated --no-transitive`; el registro no acredita la revisión de las versiones transitivas resueltas. Sesiones, cookies, cabeceras, CORS, CSRF y mapas web son inaplicables al flujo local. El plan describe una migración aditiva y reversión de código; quedó pendiente la prueba de preservación de v2. [Registro de seguridad](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52686310212/job/163052153967), [control Pub](../../scripts/audit_pub.sh), [plan](../plans/03-ventas-contado-fiado.md).
- `python scripts/verify_cuts.py 03` devolvió las mismas huellas antes y después. Para el verificador completo se usó el checkout con el código exacto, ya que el ZIP del commit carece del metadato Git que exige `verify_cuts.py`. Las únicas diferencias del checkout al verificar eran documentación del cierre anterior. Git Bash necesitó ejecutar fuera del aislamiento para crear su canal de señales de Windows.

## Hallazgos

- **El redondeo puede registrar un fiado sin deuda y admitir un pago inicial en exceso (CA-03 y CA-06).**
  1. Prepare una venta de 10.00 con un cliente válido y elija `Fiado`. Ingrese un pago inicial de `9.999`.
  2. Repita con `10.00005` para comprobar el límite superior.
  - **Esperado** — Los montos guardados respetan la deuda positiva de un fiado. El pago inicial en exceso recibe un error de dominio antes de escribir.
  - **Observado** — El campo acepta decimales sin límite de precisión. La revisión del código y la reproducción aritmética de sus comparaciones dieron `fiado`, pago `10.00` y deuda `0.00` para el primer valor. El segundo valor pasa la comparación `initialPayment > total + 0.0001` y toma la rama `contado`. La ejecución Dart de estos valores quedó pendiente. [Formulario](../../lib/features/sales/presentation/widgets/sale_checkout_card.dart), [validación](../../lib/features/sales/domain/sale.dart#L179).

- **El acceso a Nueva venta falta en Stock.**
  1. Abra la pestaña `Stock` desde la barra móvil o el menú lateral.
  2. Busque el acceso `Vender`.
  - **Esperado** — La acción de venta se encuentra también en Stock, según el objetivo de la spec.
  - **Observado** — La condición `_selectedIndex == 1` suprime el FAB de venta y Stock ofrece su FAB de producto. Hallazgo de revisión de código. [AppShell](../../lib/app/navigation/app_shell.dart#L146), [Stock](../../lib/features/catalog/presentation/stock_screen.dart#L212).

## Veredicto

**DEVUELTO** — Los límites de pago incumplen el contrato y falta el acceso de venta en Stock. Quedaron pendientes la evidencia de migración v2, persistencia y rollback completos, y la revisión visual en Android para `622a152`.
