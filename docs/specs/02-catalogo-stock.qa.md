# QA del corte 02 — Catálogo de productos y control de stock

- **Spec** — [02-catalogo-stock.md](02-catalogo-stock.md)
- **Entorno** — Windows con Python 3, GitHub Actions y emulador Android del commit `d4fbc32fa03ccd3be5f18ec1c58d1d08f49e6d72` · subagente independiente qa_catalogo · 31a76f522a5a4de4ce5ed3d8b1188d2eec7a6c0c9bda0947a59d5b87eddd7431 · 53e0a084dd963fb0c35be5463bc7bab907b73435c7d8f8b046231c125c946f61

## Criterios de aceptación

| Criterio | Resultado | Evidencia observada |
| --- | --- | --- |
| CA-01 | PASS | La prueba configuró una SQLite v1 con `PRAGMA user_version = 1` y «Negocio histórico», USD y umbral 7. Al abrirla con Drift comprobó los tres valores intactos y las consultas a `categories`, `products` y `stock_movements`. La base quedó en la versión acumulada 5, que incluye el paso 1 → 2. [Prueba](../../test/integration/catalog_repository_test.dart#L22), [registro](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52683842290/job/163044125024). |
| CA-02 | PASS | En Android se creó «Chupete de fresa» desde Stock con costo 0.50, precio 1.50 y stock 20. La lectura SQLite confirmó el producto activo y el movimiento `entrada` de +20. Abrí `catalogo-alta.png` del mismo trabajo. La tarjeta muestra «Ganas USD 1,00 / u.» con la moneda configurada y el medidor verde. [Registro Android](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52683842290/job/163047568621), [captura](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52683842290/artifacts/18214072650). |
| CA-03 | FAIL | Pasaron los rechazos de costo negativo, precio cero, stock negativo y categoría vacía o duplicada por mayúsculas en dominio. El código valida también nombre vacío y presenta mensajes en español. Las pruebas del catálogo no ejercen esos rechazos desde Stock ni comparan SQLite antes y después. Las comprobaciones negativas de Android corresponden a Ajustes del negocio. [Pruebas de dominio](../../test/unit/catalog_domain_test.dart), [flujo Android](../../tests/android/settings_smoke.py). |
| CA-04 | PASS | La prueba de dominio confirmó 10 → 25 → 20 y rechazo de −25. La prueba SQLite comprobó el saldo 20 y tres movimientos antes y después del rechazo. Cambiar la cantidad por edición a 18 generó un cuarto movimiento, `ajuste` de −2, dentro de la transacción que actualiza el producto. [Prueba SQLite](../../test/integration/catalog_repository_test.dart), [resultado en CI](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52683842290/job/163044125024). |
| CA-05 | FAIL | El widget confirma que «Stock bajo (1)» conserva el producto con 3 unidades y excluye el de 20 con umbral 5. El código ahora pinta toda la pista vino con cantidad 0 y usa ámbar para cantidad positiva ≤ al umbral. Falta evidencia en ejecución con producto exactamente en el umbral y producto agotado, ambos incluidos en «Stock bajo», y confirmación de sus dos colores. [Prueba de widget](../../test/widget/stock_screen_test.dart), [medidor](../../lib/core/widgets/stock_level_meter.dart). |
| CA-06 | PASS | En Android se abrió el menú, se confirmó «Archivar» y apareció «Aún no tienes productos registrados.» SQLite mantuvo la fila con 20 unidades, `is_active = 0` y la entrada de +20. La prueba SQLite también volvió a leer los cuatro movimientos de su caso después de archivar. [Registro Android](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52683842290/job/163047568621). |
| CA-07 | PASS | Ambos controles Python devolvieron 0 localmente y en `bash scripts/verify.sh --ci`. Pasaron las cuatro pruebas unitarias, las tres de integración SQLite y la de widget de catálogo. El paso adicional finalizó con 20 pruebas de integración aprobadas del proyecto. [Registro de CI](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52683842290/job/163044125024). |

## Pruebas en navegador

| Flujo probado | Resultado | Errores de consola | Errores de red |
| --- | --- | --- | --- |
| Stock, formularios y diálogos | No aplica — aplicación Android sin versión web | Sin consola web | Sin flujo HTTP |

## Pruebas negativas de permisos

La app usa SQLite privado del dispositivo y carece de servidor, sesiones y cuentas remotas.

| Caso | Resultado esperado | Resultado observado | PASS / FAIL |
| --- | --- | --- | --- |
| Solicitud sin autenticar | 401 | No hay ruta privada HTTP | No aplica — sin servidor |
| Cuenta autenticada sin permiso | 403 | No hay roles remotos | No aplica — acceso local único |
| Acceso a datos ajenos | Acceso denegado según la spec, sin revelar ni modificar datos | No hay cuentas separadas | No aplica — un propietario por dispositivo |

## Bloqueos y comprobaciones que no aplican

- La huella de `python3 scripts/verify_cuts.py 02` coincidió antes y después. Git Bash local falló al crear el canal de señales con `Win32 error 5`. Los controles Python se ejecutaron localmente y la CI verificó el mismo SHA con Bash. Drift emitió una advertencia por dos instancias de `AppDatabase` en la prueba de migración. Sus ejecutores SQLite en memoria son distintos y la prueba pasó.
- La captura de Stock a 900 dp muestra menú lateral, tipografía del tema, margen y contraste legibles, sin recortes ni solapamientos en el alta revisada. El script recién entra a Stock después de cambiar el tamaño de Android de 800 × 1800 a 1800 × 1600 con densidad 320. Falta revisar Stock en móvil de 360–412 dp, incluidos textos largos, estados relevantes, foco, teclado y controles táctiles. Flutter y ADB siguen ausentes localmente. [Script Android](../../tests/android/settings_smoke.py), [capturas de CI](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52683842290/artifacts/18214072650).
- Las escrituras revisadas usan parámetros de Drift. La comprobación negativa de cantidades contra SQLite pasó y los negativos de formulario quedan en CA-03. El trabajo de seguridad reportó cero fugas y cero hallazgos de Semgrep y ejecutó el control Pub del proyecto. Sesiones, cabeceras HTTP, CORS, CSRF y mapas web no aplican al flujo Android local. Este corte estándar no requiere plan ni seed externo. [Registro de seguridad](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52683842290/job/163044125418).

## Hallazgos

- **Validaciones pendientes desde Stock, CA-03**
  1. Partir de un producto válido y una categoría existente «Chupetes». Leer las filas de catálogo.
  2. Probar nombre de producto vacío, costo negativo, precio cero y stock negativo al guardar. Intentar también guardar una categoría vacía o «chupetes».
  - **Esperado** — El formulario muestra el error en español junto al campo y las lecturas SQLite mantienen los mismos productos, categorías y movimientos.
  - **Observado** — Las pruebas ejecutadas cubren parte de los rechazos antes de escribir, mediante dominio y un repositorio simulado. El flujo de catálogo en el emulador no incluye estos intentos. [Pruebas de dominio](../../test/unit/catalog_domain_test.dart), [flujo Android](../../tests/android/settings_smoke.py).

- **Estados límite del filtro y del medidor pendientes, CA-05**
  1. Partir de tres productos activos con umbral 5 y cantidades 0, 5 y 6.
  2. Seleccionar «Stock bajo» y revisar qué tarjetas aparecen y sus medidores.
  - **Esperado** — Las cantidades 0 y 5 aparecen con vino y ámbar, respectivamente. La cantidad 6 queda fuera.
  - **Observado** — La compilación aplica los colores previstos en código. El widget utiliza cantidades 3 y 20 y comprueba el filtro y la presencia del medidor. La captura de Android incluye solo stock suficiente en verde. [Prueba de widget](../../test/widget/stock_screen_test.dart), [captura Android](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52683842290/artifacts/18214072650).

- **Casos del informe anterior verificados**
  1. Revisé la migración desde v1, el cambio de stock por edición y el flujo de categorías.
  2. Contrasté las pruebas ejecutadas y el registro Android del nuevo commit.
  - **Esperado** — Se conservan los ajustes históricos, la edición genera un movimiento y la dueña puede crear una categoría desde el formulario y renombrarla desde Stock.
  - **Observado** — SQLite verificó la migración y el ajuste de edición. Android creó «Dulces» desde el formulario y la renombró a «Chupetes». El filtro actualizado apareció en pantalla y se comprobó el nombre nuevo en SQLite. [Registro Android](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52683842290/job/163047568621).

## Veredicto

**DEVUELTO** — CA-03 y CA-05 requieren evidencia adicional. También queda pendiente la revisión visual de Stock en móvil.
