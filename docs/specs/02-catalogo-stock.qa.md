# QA del corte 02 — Catálogo de productos y control de stock

- **Spec** — [02-catalogo-stock.md](02-catalogo-stock.md)
- **Entorno** — Windows con Git Bash y Python 3, GitHub Actions y emulador Android del commit `622a15277e9c2b30b8004a48ea053cb4c9ba61c2` · subagente independiente qa_catalogo · a805a84c32c1ad8523a94e17b8165500268d578c5f75dec757d25acc76e98dbf · 53e0a084dd963fb0c35be5463bc7bab907b73435c7d8f8b046231c125c946f61

## Criterios de aceptación

| Criterio | Resultado | Evidencia observada |
| --- | --- | --- |
| CA-01 | PASS | La prueba abrió en Drift una SQLite v1 con «Negocio histórico», USD y umbral 7. Las consultas comprobaron los tres valores intactos y la existencia de `categories`, `products` y `stock_movements`. La versión acumulada 5 incluye la migración del catálogo. [Prueba](../../test/integration/catalog_repository_test.dart#L22), [registro](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52686310212/job/163052154363). |
| CA-02 | PASS | Android guardó «Chupete de fresa» con costo 0.50, precio 1.50 y stock 20. SQLite confirmó el producto activo y la entrada de +20. Revisé las dos capturas. Su tarjeta muestra «Ganas USD 1,00 / u.» con la moneda configurada y el medidor verde. [Registro Android](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52686310212/job/163055064020), [capturas](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52686310212/artifacts/18215056113). |
| CA-03 | PASS | Android encontró los mensajes en español para nombre vacío, costo −0.50, precio 0 y stock −1. Tras cada rechazo, productos y movimientos seguían vacíos. El diálogo rechazó una categoría vacía y después el duplicado «dulces». SQLite conservó la única categoría válida «Dulces». La edición y el alta de producto comparten formulario y validación de dominio. [Prueba Android](../../tests/android/settings_smoke.py#L93), [registro](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52686310212/job/163055064020). |
| CA-04 | PASS | Dominio confirmó 10 → 25 → 20 y rechazo de −25. SQLite mantuvo 20 unidades y tres movimientos tras el rechazo. Editar el producto para dejar 18 unidades añadió un cuarto movimiento, `ajuste` de −2, dentro de la transacción que actualiza el producto. [Prueba SQLite](../../test/integration/catalog_repository_test.dart), [registro](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52686310212/job/163052154363). |
| CA-05 | PASS | A 400 dp, el widget comprobó verde `#2D6A4F` para 20, ámbar `#B76E00` para 5 con umbral 5 y vino `#9B2C2C` para 0. «Stock bajo (2)» conservó los productos de 5 y 0 y ocultó el de 20. Para 0, el vino está en la pista visible. [Prueba de widget](../../test/widget/stock_screen_test.dart), [registro](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52686310212/job/163052154363). |
| CA-06 | PASS | En Android se confirmó «Archivar» y apareció «Aún no tienes productos registrados.» SQLite mantuvo la fila con 20 unidades, `is_active = 0` y la entrada de +20. La prueba SQLite consultó los cuatro movimientos de su caso después de archivar. [Registro Android](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52686310212/job/163055064020). |
| CA-07 | PASS | Los dos controles de arquitectura y `bash scripts/verify.sh` devolvieron 0 localmente. La CI pasó ambos controles, cuatro pruebas unitarias, tres de SQLite y una de widget del catálogo. En el proyecto pasaron 48 pruebas unitarias y de integración, nueve de widgets y 20 en el paso adicional de integración. [Registro de CI](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52686310212/job/163052154363). |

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

- `python3 scripts/verify_cuts.py 02` devolvió las mismas huellas antes y después. Git Bash requirió salir del aislamiento para crear su canal de señales. `verify.sh` local pasó con aviso de Flutter ausente. La CI ejecutó Flutter en el mismo SHA. Drift avisó de dos instancias de `AppDatabase` en la prueba de migración. Usan ejecutores SQLite en memoria distintos y la prueba pasó.
- Revisé las capturas de Stock a 400 y 900 dp contra el diseño. Se ven la barra inferior en móvil, el menú lateral en tablet, la tipografía, los espacios y los colores aprobados. La tarjeta, los montos y el medidor se leen sin recortes ni solapamientos. En móvil, la fila de filtros desplaza el chip de categoría dentro de su propia zona de scroll. El texto de cantidad acompaña al medidor y el código distingue stock suficiente, bajo y agotado mediante etiquetas semánticas. El flujo Android ejerció edición de campos, mensajes de error, acciones táctiles y estado vacío posterior al archivo. Revisé la etiqueta del menú, el borde de foco del tema y el ajuste de líneas con `Expanded` y `Wrap` en la tarjeta. La revisión del teclado físico y de textos de longitud máxima fue estática. [Capturas de CI](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52686310212/artifacts/18215056113).
- Las escrituras revisadas usan parámetros de Drift. El escaneo reportó cero fugas y cero hallazgos de Semgrep y ejecutó el control Pub configurado. Sesiones, cabeceras HTTP, CORS, CSRF y mapas web no aplican al flujo Android local. Este corte estándar no requiere plan ni seed externo. [Registro de seguridad](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52686310212/job/163052153967).

## Hallazgos

- **Resueltas las comprobaciones de CA-03, CA-05 y Stock en móvil**
  1. En el emulador, abrir Stock, probar los valores inválidos del alta y consultar las filas de catálogo. Crear «Dulces» desde el formulario, guardar el producto y renombrar la categoría desde la lista.
  2. Comprobar los tres medidores y aplicar «Stock bajo» en el widget. Revisar Stock a 400 y 900 dp.
  - **Esperado** — Se rechazan los valores inválidos con el mensaje del campo, SQLite conserva los datos, el filtro incluye el límite y el agotado y la tarjeta conserva su legibilidad en ambos tamaños.
  - **Observado** — Coincidieron los mensajes, los estados SQLite y los colores. El filtro retuvo los dos niveles esperados. La categoría creada se renombró a «Chupetes» en pantalla y en SQLite. Las dos capturas muestran la tarjeta completa. [Registro Android](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52686310212/job/163055064020), [capturas](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52686310212/artifacts/18215056113), [registro de widgets](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52686310212/job/163052154363).

## Veredicto

**APROBADO** — Los siete criterios y los controles aplicables pasaron en `622a152`. La revisión visual de Stock cubrió móvil y tablet.
