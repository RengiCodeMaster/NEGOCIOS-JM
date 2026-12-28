# QA del corte 01 — Base Flutter, SQLite, tema cálido y ajustes del negocio

- **Spec** — [01-base-tema-ajustes.md](01-base-tema-ajustes.md)
- **Entorno** — Windows con Git Bash en clon local limpio y GitHub Actions a1622ecbe5eac66fe458144e3e75fdf8bdf0699c · subagente independiente qa_base · 2af6b4e35af031695ffa3694490c8962bc084a9d5b79b5b06ce526d677753a52 · 7c122bba00f3033102bb86bdabbb015ebc93b940e8d7de564b31b5bed4dd6db1

## Criterios de aceptación

| Criterio | Resultado | Evidencia observada |
| --- | --- | --- |
| CA-01 | FAIL | SQLite en memoria devolvió Mi Negocio, S/ y 5. AppDatabase inserta el registro 1 y los tokens coinciden con #FAF6F0, #C84B31 y #2D6A4F. Falta la fuente aprobada y comprobar el arranque Android con el tema aplicado. |
| CA-02 | PASS | app_shell_settings_test.dart comprobó NavigationBar a 400 × 800 y NavigationRail a 800 × 600. AppShell usa el límite inclusivo de 600 dp, las cuatro etiquetas y Ajustes del negocio en AppBar. |
| CA-03 | FAIL | settings_repository_test.dart leyó Chupetes María, $ y 4 en la misma conexión en memoria. El widget usa un repositorio simulado. Falta verificar encabezado y moneda tras cerrar y reabrir la app con el archivo SQLite. |
| CA-04 | FAIL | settings_domain_test.dart rechazó nombre y moneda vacíos, umbral −1 y longitudes 61 y 6. El widget comprueba el error de nombre con repositorio simulado. Falta observar errores de moneda y umbral, incluida entrada no numérica, y comprobar el registro SQLite intacto. |
| CA-05 | PASS | check_layers.py y check_placement.py devolvieron 0 directamente y en verify.sh. Dominio valida, presentación delega al caso de uso y datos escribe mediante Drift parametrizado. |
| CA-06 | PASS | [Registro de pruebas](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52226973866/job/161505750607) con 47 pruebas unitarias y de integración aprobadas, incluidas siete de ajustes, dos de moneda y dos de SQLite. También pasaron nueve de widgets. |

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

- Las huellas de python3 scripts/verify_cuts.py 01 coincidieron antes y después. bash scripts/verify.sh terminó con 0 y avisó que omitía Flutter. Flutter y adb no están disponibles localmente y se excluyeron instalaciones. La ejecución remota no acredita revisión visual en móvil y tablet, textos largos, estados de carga y error, contraste, teclado, foco, movimiento reducido ni áreas táctiles. Quedan pendientes las comprobaciones de CA-01, CA-03 y CA-04 señaladas como FAIL por evidencia insuficiente.
- La base se abre en getApplicationDocumentsDirectory(). Falta verificar los permisos efectivos del APK. [Seguridad](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52226973866/job/161505750296) terminó correctamente con cero fugas de Gitleaks y cero hallazgos de Semgrep en 133 archivos. Sesiones, CORS, CSRF y cabeceras HTTP no aplican por ausencia de backend. El corte estándar no requiere plan ni seed.

## Hallazgos

- [Evidencia histórica H-01 a H-05](https://github.com/RengiCodeMaster/NEGOCIOS-JM/blob/a1622ecbe5eac66fe458144e3e75fdf8bdf0699c/docs/specs/01-base-tema-ajustes.qa.md). En el clon limpio se resolvió H-01 sobre el encabezado de flutter-build.sh y las huellas. La CI ya ejecuta integración, límites, es_PE y widgets (H-02 y H-04). H-03 persiste. Para H-05, check_layers.py ahora prohíbe explícitamente importar core/database desde dominio según revisión estática.

- **Tipografía de Inicio y Ajustes, CA-01**
  1. Usar el checkout limpio de a1622ec.
  2. Ejecutar git ls-files assets/fonts y revisar pubspec.yaml y lib/app/theme/app_theme.dart.
  - **Esperado** — Plus Jakarta Sans empaquetada y aplicada sin red según DESIGN.md.
  - **Observado** — Ninguna fuente versionada, declarada o seleccionada en el tema.

- **Alcance de la versión, CA-01**
  1. Comparar la spec 01 con AppDatabase, AppShell y SettingsScreen.
  2. Revisar schemaVersion, destinos y tarjeta de respaldo.
  - **Esperado** — Esquema inicial 1 y secciones provisionales.
  - **Observado** — Esquema 5 y funciones de cortes posteriores aún pendientes en el índice. Esta revisión no acredita esos cortes.

- **Fallo de verificación de la versión tras las pruebas de CA-06**
  1. Abrir el registro de verify enlazado en CA-06.
  2. Consultar el ensayo de firma con identidad efímera.
  - **Esperado** — Finalización correcta de la verificación.
  - **Observado** — Tras compilar el APK y mostrar el certificado de ensayo, el proceso terminó con código 1 a las 04:56:32 UTC del 28 de diciembre de 2026. El registro no identifica la instrucción fallida. Este fallo es posterior a las pruebas Flutter.

## Veredicto

**DEVUELTO** — Faltan comprobaciones en Android y la fuente aprobada. La versión excede el alcance de la spec y su verificación remota falló.
