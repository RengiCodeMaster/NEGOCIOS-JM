# QA del corte 01 — Base Flutter, SQLite, tema cálido y ajustes del negocio

- **Spec** — [01-base-tema-ajustes.md](01-base-tema-ajustes.md)
- **Entorno** — Windows con Git Bash en clon local limpio y GitHub Actions 94f6459ee37b80c6d251dd0c5355158ffd774cb6 · subagente independiente qa_base · 03ac94054543f306bc7cf70e18a6f663bce96fded918b22ed19b7dd679e77384 · 7c122bba00f3033102bb86bdabbb015ebc93b940e8d7de564b31b5bed4dd6db1

## Criterios de aceptación

| Criterio | Resultado | Evidencia observada |
| --- | --- | --- |
| CA-01 | PASS | [Android sin red](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52676581222/job/163023212141) arrancó en Inicio con Mi Negocio, S/ y 5 en business_settings. Se conservan los colores crema, terracota y verde de AppColors. Plus Jakarta Sans está versionada, declarada y probada en cuerpo y cabecera. |
| CA-02 | PASS | app_shell_settings_test.dart comprobó NavigationBar a 400 × 800 y NavigationRail a 800 × 600. AppShell usa el límite inclusivo de 600 dp, las cuatro etiquetas y Ajustes del negocio en AppBar. |
| CA-03 | PASS | Widget y SQLite en memoria comprobaron Chupetes María, $ y 4. En Android se usó la variante Chupetes Maria, USD y 4. La lectura SQLite confirmó los tres datos y tras force-stop la jerarquía de Inicio volvió a mostrar el nombre y USD. |
| CA-04 | PASS | Android encontró los mensajes en español para nombre y moneda vacíos y umbral −1. Cuatro lecturas de SQLite confirman Mi Negocio, S/ y 5 al inicio y tras cada error. El widget también rechazó abc y dominio rechazó longitudes de 61 y 6. |
| CA-05 | PASS | check_layers.py y check_placement.py devolvieron 0 directamente y en verify.sh. Dominio valida, presentación delega al caso de uso y datos escribe mediante Drift parametrizado. |
| CA-06 | PASS | [Registro de pruebas](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52676581222/job/163020247026) con 47 pruebas unitarias y de integración aprobadas, incluidas siete de ajustes, dos de moneda y dos de SQLite. También pasaron nueve de widgets. |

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

- Las huellas de python3 scripts/verify_cuts.py 01 coincidieron antes y después. bash scripts/verify.sh terminó con 0 y avisó de la ausencia local de Flutter. Revisé los registros del mismo SHA en Actions. El ensayo de firma terminó correctamente. [Seguridad](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52676581222/job/163020247300) informó cero fugas y cero hallazgos de Semgrep en 134 archivos. Sesiones, CORS, CSRF y cabeceras HTTP no aplican por ausencia de backend. El corte estándar no requiere plan ni seed.
- Revisé la [captura actual de Ajustes](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52676581222/artifacts/18210422886) y la consulta del texto por UI Automator. Para Inicio se conserva la revisión visual [móvil y tablet](https://github.com/RengiCodeMaster/NEGOCIOS-JM/actions/runs/52228788356/artifacts/18023731736) del mismo código. El único cambio de aplicación desde 5392420 es la ayuda del umbral. El contraste blanco sobre terracota es 4,66 a 1. La corrección es texto estático y mantiene los controles y el foco existentes.

## Hallazgos

- **Resuelto el recorte de la ayuda en Ajustes, CA-04**
  1. Abrir Ajustes del negocio en Android a 400 × 900 dp y densidad 320.
  2. Consultar la ayuda del umbral en la jerarquía de accesibilidad y leer ajustes.png.
  - **Esperado** — La ayuda indica cuándo se activa el aviso sin perder el final.
  - **Observado** — «Avisa con esta cantidad o menos.» aparece completa en una línea con espacio antes del botón. La prueba de Android encontró la frase. [Evidencia del recorte anterior](https://github.com/RengiCodeMaster/NEGOCIOS-JM/blob/94f6459/docs/specs/01-base-tema-ajustes.qa.md).

- Ningún hallazgo pendiente en la corrección. El alcance es la base y Ajustes en la versión acumulada. La revisión no acredita las funciones de cortes posteriores.

## Veredicto

**APROBADO** — Los seis criterios pasaron en 94f6459. La revisión visual confirmó la corrección a 400 dp y los tres trabajos de CI finalizaron correctamente.
