# QA del corte 02 — Catálogo de productos y control de stock

- **Spec** — [02-catalogo-stock.md](02-catalogo-stock.md)
- **Entorno** — Windows con Python 3 y registros de GitHub Actions del commit `94f6459ee37b80c6d251dd0c5355158ffd774cb6` · subagente independiente qa_catalogo · 03ac94054543f306bc7cf70e18a6f663bce96fded918b22ed19b7dd679e77384 · 53e0a084dd963fb0c35be5463bc7bab907b73435c7d8f8b046231c125c946f61

## Criterios de aceptación

| Criterio | Resultado | Evidencia observada |
| --- | --- | --- |
| CA-01 | FAIL | Revisé `AppDatabase.onUpgrade`. La rama `from < 2` crea las tres tablas de catálogo y la versión acumulada declara `schemaVersion = 5`. Las pruebas de catálogo arrancan con SQLite vacío. Falta abrir una base v1 con valores de negocio propios y comprobar las tablas nuevas y la configuración conservada. [Código de migración](../../lib/core/database/app_database.dart#L159). |
| CA-02 | FAIL | En SQLite pasó el alta de «Chupete de fresa» a costo 0.50, precio 1.50 y stock 20, con una entrada de +20. La prueba unitaria comprueba margen 1.00. El widget parte de productos precargados y comprueba la presencia del medidor. Falta ejercer el formulario y comprobar que la tarjeta del producto recién guardado muestra `S/ 1.00` y el medidor verde. [Registro de pruebas](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52676581222/job/163020247026). |
| CA-03 | FAIL | Pasaron los rechazos de costo negativo, precio cero, stock negativo y categoría vacía o duplicada por mayúsculas. Las pruebas usan dominio o un repositorio simulado. El código valida también nombre vacío y enlaza los mensajes en español a los campos. Falta comprobar desde el formulario cada error requerido y comparar las filas SQLite antes y después de los intentos de alta o edición. [Pruebas y registros](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52676581222/job/163020247026). |
| CA-04 | FAIL | Dominio comprobó 10 → 25 → 20 y rechazo de −25, con saldo final 20 en un repositorio simulado. SQLite verificó el saldo final 20 y tres movimientos tras las dos operaciones válidas. Falta comprobar el rechazo en SQLite y comparar stock e historial antes y después. La edición directa de «Stock actual» escribe la cantidad sin insertar movimiento. [Repositorio](../../lib/features/catalog/data/catalog_repository_impl.dart#L115). |
| CA-05 | FAIL | El widget comprobó que «Stock bajo (1)» conserva el producto con 3 unidades y oculta el de 20, con umbral general 5. No ejerció cantidad 0, igualdad con el umbral ni colores. En 0 el medidor asigna ancho cero al relleno vino y deja visible el fondo rosado `#FBE9E9`. Falta verificar el estado visual de agotado. [Medidor](../../lib/core/widgets/stock_level_meter.dart#L16). |
| CA-06 | FAIL | SQLite confirmó que la fila archivada sigue existiendo y tiene `isActive = false`. El repositorio filtra la lista activa por ese campo. Falta ejercer la confirmación, observar la desaparición de la tarjeta y volver a leer los movimientos después de archivar. [Prueba de SQLite](../../test/integration/catalog_repository_test.dart). |
| CA-07 | PASS | `python scripts/check_layers.py` y `python scripts/check_placement.py` devolvieron 0 localmente. `bash scripts/verify.sh --ci` ejecutó los dos controles y pasó las cuatro pruebas unitarias, las dos de SQLite y la de widgets del catálogo. [CI del commit revisado](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52676581222/job/163020247026). |

## Pruebas en navegador

| Flujo probado | Resultado | Errores de consola | Errores de red |
| --- | --- | --- | --- |
| Stock, formularios y diálogos | No aplica — aplicación Android sin versión web | Sin consola web | Sin flujo HTTP |

## Pruebas negativas de permisos

El acceso depende del dispositivo Android. La app usa SQLite local y carece de servidor, sesiones y cuentas remotas.

| Caso | Resultado esperado | Resultado observado | PASS / FAIL |
| --- | --- | --- | --- |
| Solicitud sin autenticar | 401 | No hay ruta privada HTTP | No aplica — sin servidor |
| Cuenta autenticada sin permiso | 403 | No hay roles remotos | No aplica — acceso local único |
| Acceso a datos ajenos | Acceso denegado según la spec, sin revelar ni modificar datos | No hay cuentas separadas | No aplica — un propietario por dispositivo |

## Bloqueos y comprobaciones que no aplican

- `python3 scripts/verify_cuts.py 02` devolvió las mismas huellas antes y después de revisar. El código local coincide con el SHA de los registros; había cambios documentales de otro corte. `bash scripts/verify.sh` en WSL devolvió `E_ACCESSDENIED`. Git Bash y MSYS2 fallaron al crear el canal de señales (`Win32 error 5`). Los controles Python locales y la verificación completa en CI del mismo SHA sí pasaron.
- La revisión estática contrastó los tokens del medidor, el uso del tema, el margen lateral de 16 dp y las etiquetas semánticas con el diseño aprobado. La revisión en ejecución queda pendiente en Android vertical de 360–412 dp y en ancho ≥600 dp, incluidos nombres largos, estados de carga, vacío y error, legibilidad, recortes, desplazamiento, foco, teclado y controles táctiles. El trabajo Android solo ejecutó `tests/android/settings_smoke.py`. Flutter y ADB no estaban disponibles localmente. El corte estándar no requiere plan ni seed externo. [Registro Android del SHA](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52676581222/job/163023212141).
- Las escrituras de catálogo inspeccionadas usan parámetros de Drift. Los casos negativos de validación sobre SQLite y los mensajes de formulario quedan en CA-03 y CA-04. Sesiones, cabeceras HTTP, CORS y CSRF no aplican al flujo local. La comprobación de respuestas y mapas web no aplica a este cliente Android. El escaneo vigente revisó secretos y reportó cero fugas y cero hallazgos de Semgrep. El trabajo ejecutó el control de dependencias configurado por el proyecto. [Registro de seguridad](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52676581222/job/163020247300).

## Hallazgos

- **La edición permite cambiar inventario sin historial, CA-04**
  1. Partir de un producto activo con 10 unidades y consultar sus movimientos.
  2. En Stock abrir «Editar», cambiar «Stock actual» a 25 y guardar. Comparar el producto y los movimientos.
  - **Esperado** — Un cambio de cantidad queda registrado con su delta en la misma transacción que actualiza el saldo.
  - **Observado** — El formulario permite editar «Stock actual». `SaveProductUseCase` llama a `updateProduct` y este escribe `stockQuantity` sin insertar en `stock_movements`. Se verificó el flujo por lectura de código. [Formulario](../../lib/features/catalog/presentation/widgets/product_form_sheet.dart#L215), [escritura](../../lib/features/catalog/data/catalog_repository_impl.dart#L115).

- **Faltan dos acciones de categoría incluidas en la spec**
  1. Partir de la categoría «Chupetes» e intentar renombrarla desde Stock.
  2. Abrir «Nuevo producto» e intentar crear «Gelatinas» desde el formulario.
  - **Esperado** — La interfaz permite editar categorías y crear una desde el formulario de producto.
  - **Observado** — Los chips de categorías existentes solo filtran. El diálogo «Nueva categoría» del listado solo crea. El formulario de producto solo selecciona categorías existentes y oculta el selector cuando la lista está vacía. Se verificaron los puntos de entrada por lectura de código. [Pantalla Stock](../../lib/features/catalog/presentation/stock_screen.dart#L128), [formulario](../../lib/features/catalog/presentation/widgets/product_form_sheet.dart#L169).

- **Falta probar la actualización con una base v1, CA-01**
  1. Preparar una base SQLite v1 con un registro `business_settings` que tenga nombre, moneda y umbral distintos de los valores iniciales.
  2. Abrirla con el `AppDatabase` de la versión revisada y leer el esquema y el registro.
  - **Esperado** — Existen `categories`, `products` y `stock_movements` y se conservan los valores de v1.
  - **Observado** — Las dos pruebas SQLite de catálogo ejecutadas parten de `NativeDatabase.memory()` vacío. No encontré un caso que ejercite `onUpgrade` desde v1. [Pruebas de catálogo](../../test/integration/catalog_repository_test.dart).

## Veredicto

**DEVUELTO** — Pasaron los controles de arquitectura y las pruebas existentes. El cambio de stock directo deja el historial incompleto, faltan las acciones de categoría y quedan sin acreditar la migración desde v1 y el flujo de Stock en Android.
