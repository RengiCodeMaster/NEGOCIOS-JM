# QA del corte 01 — Base Flutter, SQLite, tema cálido y ajustes del negocio

- **Spec** — [01-base-tema-ajustes.md](01-base-tema-ajustes.md)
- **Entorno** — Windows con Git Bash en clon local limpio y GitHub Actions 5392420972e3a78c859894c47d1fa6e2b904dc0f · subagente independiente qa_base · 8303d1c81a9be17f7d80130d50fcfd2f80d1dddde2991e9bacb837e72dc6a663 · 7c122bba00f3033102bb86bdabbb015ebc93b940e8d7de564b31b5bed4dd6db1

## Criterios de aceptación

| Criterio | Resultado | Evidencia observada |
| --- | --- | --- |
| CA-01 | PASS | [Android sin red](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52228788356/job/161514357190) arrancó en Inicio con Mi Negocio, S/ y 5 en business_settings. La captura móvil muestra el tema crema, terracota y verde de AppColors. Plus Jakarta Sans está versionada, declarada y probada en cuerpo y cabecera. |
| CA-02 | PASS | app_shell_settings_test.dart comprobó NavigationBar a 400 × 800 y NavigationRail a 800 × 600. AppShell usa el límite inclusivo de 600 dp, las cuatro etiquetas y Ajustes del negocio en AppBar. |
| CA-03 | PASS | Widget y SQLite en memoria comprobaron Chupetes María, $ y 4. En Android se usó la variante Chupetes Maria, USD y 4. Consulté la salida SQLite OK y reinicio.png tras force-stop, con el nombre y USD 0,00 en Inicio. |
| CA-04 | PASS | Android encontró los mensajes en español para nombre y moneda vacíos y umbral −1. Cuatro lecturas de SQLite confirman Mi Negocio, S/ y 5 al inicio y tras cada error. El widget también rechazó abc y dominio rechazó longitudes de 61 y 6. |
| CA-05 | PASS | check_layers.py y check_placement.py devolvieron 0 directamente y en verify.sh. Dominio valida, presentación delega al caso de uso y datos escribe mediante Drift parametrizado. |
| CA-06 | PASS | [Registro de pruebas](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52228788356/job/161511560068) con 47 pruebas unitarias y de integración aprobadas, incluidas siete de ajustes, dos de moneda y dos de SQLite. También pasaron nueve de widgets. |

## Pruebas en navegador

| Flujo probado | Resultado | Errores de consola | Errores de red |
| --- | --- | --- | --- |
| Inicio y Ajustes | No aplica — aplicación Android sin versión web | Sin consola web | Sin flujo HTTP |

## Pruebas negativas de permisos

La aplicación se usa localmente y carece de cuentas y endpoints.

| Caso | Resultado esperado | Resultado observado | PASS / FAIL |
| --- | --- | --- | --- |
| Solicitud sin autenticar | 401 | Sin rutas privadas | No aplica — sin servidor |
| Cuenta autenticada sin permiso | 403 | Sin roles remotos | No aplica — acceso local único |
| Acceso a datos ajenos | Acceso denegado según la spec, sin revelar ni modificar datos | Sin cuentas separadas | No aplica — un propietario por dispositivo |

## Bloqueos y comprobaciones que no aplican

- Las huellas de python3 scripts/verify_cuts.py 01 coincidieron antes y después. bash scripts/verify.sh terminó con 0 y avisó de la ausencia local de Flutter. Revisé los registros del mismo SHA en Actions. El ensayo de firma terminó correctamente. [Seguridad](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52228788356/job/161511560352) informó cero fugas y cero hallazgos de Semgrep en 134 archivos. Sesiones, CORS, CSRF y cabeceras HTTP no aplican por ausencia de backend. El corte estándar no requiere plan ni seed.
- Revisé las cuatro [capturas Android](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52228788356/artifacts/18023731736). Inicio muestra la barra inferior a 400 dp y el menú lateral a 900 dp, con estado vacío y Ajustes accesible en la cabecera. El contraste blanco sobre terracota es 4,66 a 1. Las capturas no acreditan foco, teclado, movimiento reducido ni Ajustes en tablet.

## Hallazgos

- **Ayuda truncada en Ajustes, revisión visual de CA-04**
  1. Abrir Ajustes del negocio en Android a 400 × 900 dp, densidad 320.
  2. Leer el texto bajo Aviso de stock bajo en ajustes.png.
  - **Esperado** — La ayuda explica que el aviso se produce al llegar a esa cantidad o menos.
  - **Observado** — Se corta en «Te avisaremos cuando un producto tenga e…». El helperText de settings_screen.dart, línea 157, pierde la condición del aviso. Los mensajes de validación sí pasaron.

- **Seguimiento del [informe anterior](https://github.com/RengiCodeMaster/NEGOCIOS-JM/blob/5392420/docs/specs/01-base-tema-ajustes.qa.md)** — Se resolvieron la fuente, el ensayo de firma, las pruebas negativas y el reinicio. La revisión cubre la base y Ajustes sobre una versión acumulada con esquema 5 y funciones de otros cortes, que siguen pendientes de su propia evaluación.

## Veredicto

**DEVUELTO** — Los seis criterios funcionales pasaron. La revisión visual detectó texto de ayuda incompleto en Ajustes a 400 dp.
