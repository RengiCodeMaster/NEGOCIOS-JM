# QA del corte 01 — Base Flutter, SQLite, tema cálido y ajustes del negocio

- **Spec** — [01-base-tema-ajustes.md](01-base-tema-ajustes.md)
- **Entorno** — Commit `6211113` (con cambios sin preparar en `docs/specs/index.md` y `scripts/flutter-build.sh`) · subagente QA independiente en sesión limpia (Windows PowerShell, sin Flutter/Android SDK local ni red en sandbox) · `python scripts/verify_cuts.py 01` → `Error: Hay cambios sin preparar fuera de los informes y cortes. Verifica la versión exacta en Git.` (huella no emitida ni al inicio ni al final por `scripts/flutter-build.sh` sucio).

## Criterios de aceptación

| Criterio | Resultado | Evidencia observada |
| --- | --- | --- |
| CA-01 | FAIL (Bloqueado en runtime) | Revisión estática OK: `AppDatabase.migration.onCreate` en `lib/core/database/app_database.dart` inserta `id = 1`, `'Mi Negocio'`, `'S/'`, umbral `5`; `AppColors` en `lib/app/theme/app_tokens.dart` define `#FAF6F0`, `#C84B31`, `#2D6A4F`; `AppShell` muestra `DashboardPlaceholderScreen` en índice `0`. Sin embargo, no se pudo ejecutar la app ni verificar visualmente en dispositivo/emulador ni obtener la huella de `verify_cuts.py 01`. |
| CA-02 | FAIL (Bloqueado en runtime) | Revisión estática OK: `lib/app/navigation/app_shell.dart` cambia entre `NavigationBar` (`< 600 dp`) y `NavigationRail` (`>= 600 dp`) usando `AppBreakpoints.wideLayout = 600`, con 4 pestañas (`Inicio`, `Stock`, `Deudas`, `Finanzas`) en `IndexedStack` e `IconButton` de `Ajustes` en `AppBar`. No existe widget test para ambos anchos ni se ejecutó revisión visual en dispositivo/emulador. |
| CA-03 | FAIL (Bloqueado en runtime) | Revisión estática OK: `SettingsScreen` invoca `SaveBusinessSettingsUseCase`, que persiste con `insertOnConflictUpdate` sobre `id = 1`; `AppShell` escucha `businessSettingsStreamProvider` y `SettingsScreen` previsualiza el monto con `currencyFormatterProvider`. Falta evidencia propia de ejecución en app/SQLite real (sin Flutter local y `test/integration` no se ejecuta en `scripts/flutter-verify.sh`). |
| CA-04 | FAIL (Bloqueado en runtime) | Revisión estática OK: `BusinessSettings.validated(...)` en `lib/features/settings/domain/business_settings.dart` rechaza nombre vacío/`> 60`, moneda vacía/`> 5` y umbral `< 0` lanzando `DomainException` con `field` y mensaje en español; `SettingsScreen._save()` rechaza umbrales no numéricos antes de invocar el caso de uso. No se pudieron ejecutar las pruebas locales ni verificar el flujo UI real; además faltan pruebas unitarias para límites `> 60` y `> 5` caracteres. |
| CA-05 | PASS | Evidencia propia ejecutada localmente: `python scripts/check_layers.py` → `check_layers: OK (lib).` (`exit 0`); `python scripts/check_placement.py` → `check_placement: OK (lib).` (`exit 0`). Ambos sensores fueron probados además en aislamiento (directorio temporal) aceptando casos válidos y rechazando infracciones prohibidas (ver tabla de sensores en Bloqueos/Hallazgos). |
| CA-06 | FAIL | No hay Flutter SDK local para ejecutar `flutter test`. Además, `scripts/flutter-verify.sh` solo ejecuta `flutter test test/unit` y **no** ejecuta `test/integration/settings_repository_test.dart` (solo `scripts/flutter-release.sh` lo corre en modo `--release`). Aunque el implementador reporta éxito del Run #5 de GitHub Actions (`51844626149`), no fue posible consultar `api.github.com` desde este entorno sandboxed ni confirmar la ejecución de la prueba de integración en CI. |

## Pruebas en navegador

| Flujo probado | Resultado | Errores de consola | Errores de red |
| --- | --- | --- | --- |
| No aplica — app Android nativa offline (Flutter, sin cliente web en v1) | No aplica — app móvil sin versión web | No aplica | No aplica |

## Pruebas negativas de permisos

Indica qué comprobaciones quedaron bloqueadas o fuera de alcance y por qué.

| Caso | Resultado esperado | Resultado observado | PASS / FAIL |
| --- | --- | --- | --- |
| Solicitud sin autenticar | 401 | No aplica — app 100 % offline de un solo dueño/a sin servidor, cuentas ni login según `ARCHITECTURE.md` | No aplica — sin autenticación remota |
| Cuenta autenticada sin permiso | 403 | No aplica — un solo rol local (dueño/a del negocio) sin backend ni RBAC | No aplica — sin roles ni servidor |
| Acceso a datos ajenos | Acceso denegado según la spec, sin revelar ni modificar datos | No aplica — base SQLite única en directorio privado (`getApplicationDocumentsDirectory()`) sin acceso remoto ni multiusuario | No aplica — sin multiusuario |

## Verificación aislada de sensores

| Sensor | Caso probado | Esperado | Observado |
| --- | --- | --- | --- |
| `scripts/check_layers.py` | Estructura válida (`domain`, `data`, `presentation`, `app`, `core`, `main.dart`) | `exit 0` | `exit 0` (`check_layers: OK`) |
| `scripts/check_layers.py` | `domain` importa `package:flutter/material.dart` | `exit 1` | `exit 1` (`domain no puede importar Flutter/Riverpod`) |
| `scripts/check_layers.py` | `domain` importa `package:flutter_riverpod/flutter_riverpod.dart` | `exit 1` | `exit 1` (`domain no puede importar Flutter/Riverpod`) |
| `scripts/check_layers.py` | `domain` importa `package:drift/drift.dart` y `package:drift/native.dart` | `exit 1` | `exit 1` (`domain no puede importar Drift`) |
| `scripts/check_layers.py` | `presentation` importa `../data/y.dart` | `exit 1` | `exit 1` (`presentation no puede importar data directamente`) |
| `scripts/check_layers.py` | `data` importa `../presentation/y.dart` | `exit 1` | `exit 1` (`data no puede importar presentation`) |
| `scripts/check_layers.py` | `core` importa `../features/a/domain/y.dart` y `../app/app.dart` | `exit 1` | `exit 1` (`core no puede importar feature` / `app`) |
| `scripts/check_layers.py` | `domain` importa `package:negocios_jm/features/a/data/y.dart` | `exit 1` | `exit 1` (`domain no puede importar data`) |
| `scripts/check_layers.py` | `domain` importa `package:negocios_jm/features/a/presentation/y.dart` | `exit 1` | `exit 1` (`domain no puede importar presentation`) |
| `scripts/check_layers.py` | Borde: `domain` importa `package:negocios_jm/core/database/app_database.dart` | Debería bloquearse idealmente | `exit 0` (gap menor registrado en Hallazgos; `domain/` actual no la importa) |
| `scripts/check_placement.py` | Estructura válida | `exit 0` | `exit 0` (`check_placement: OK`) |
| `scripts/check_placement.py` | Carpeta extra `utils/` en raíz de `lib/` | `exit 1` | `exit 1` (`entrada no permitida en la raíz de lib/`) |
| `scripts/check_placement.py` | `SaveFooUseCase` en `data/` | `exit 1` | `exit 1` (`caso de uso ... debe ubicarse en domain/`) |
| `scripts/check_placement.py` | `FooRepositoryImpl` en `domain/` | `exit 1` | `exit 1` (`clase de persistencia ... debe ubicarse en data/`) |
| `scripts/check_placement.py` | `foo_test.dart` en `core/` | `exit 1` | `exit 1` (`los archivos de prueba (*_test.dart) deben vivir en test/`) |
| `scripts/check_placement.py` | Subcarpeta `utils/` en `lib/features/a/` | `exit 1` | `exit 1` (`solo se permiten domain/, data/ y presentation/`) |
| `scripts/check_placement.py` | `HomeScreen` en `domain/` | `exit 1` | `exit 1` (`clase de interfaz ... debe ubicarse en presentation/`) |

## Bloqueos y comprobaciones que no aplican

- **Bloqueo de huella de corte (`verify_cuts.py 01`)** — Falla por cambios sin preparar en `scripts/flutter-build.sh`. Impide validar la versión exacta en Git y comparar huellas antes/después.
- **Bloqueo de entorno Flutter/Android** — Flutter y Android SDK no están instalados localmente en esta PC; no es posible ejecutar `flutter analyze`, `flutter test` ni inspección visual en emulador o teléfono físico desde el subagente.
- **Bloqueo de red en sandbox** — La consulta a `https://api.github.com/repos/RengiCodeMaster/NEGOCIOS-JM/actions/runs/51844626149` falló por resolución de DNS (`No se puede resolver el nombre remoto: 'api.github.com'`). No se pudo verificar de forma independiente el estado, `head_sha`, jobs ni artefacto del Run #5.
- **No aplica** — Pruebas de navegador web y pruebas negativas 401/403/acceso cruzado (app Android 100 % offline sin autenticación ni servidor).

## Hallazgos

- **H-01 (Bloqueante) — Cambio sin preparar y shebang roto en `scripts/flutter-build.sh` (`verify_cuts.py 01`)**
  1. Estado del árbol Git al iniciar QA (`git status` y `git diff scripts/flutter-build.sh`).
  2. Ejecutar `python scripts/verify_cuts.py 01`.
  - **Esperado** — Árbol limpio respecto al código/scripts del commit evaluado y shebang `#!/usr/bin/env bash` en columna 1, permitiendo emitir la huella de QA.
  - **Observado** — `scripts/flutter-build.sh` tiene dos espacios iniciales (`  #!/usr/bin/env bash`) sin commitear y `verify_cuts.py 01` aborta con `Error: Hay cambios sin preparar fuera de los informes y cortes. Verifica la versión exacta en Git.`

- **H-02 (Bloqueante para CA-06 en CI) — `scripts/flutter-verify.sh` omite `test/integration`**
  1. Revisar `scripts/flutter-verify.sh` (línea 16) y `scripts/flutter-release.sh` (línea 6).
  2. En el workflow `--ci` (`bash scripts/verify.sh --ci`), solo se ejecuta `flutter-verify.sh` (`flutter test test/unit`), no `flutter-release.sh`.
  - **Esperado** — La prueba de integración SQLite en memoria (`test/integration/settings_repository_test.dart`) debe ejecutarse en la verificación del corte `01` (`CA-06`).
  - **Observado** — `scripts/flutter-verify.sh` solo corre `flutter test test/unit`, por lo que `test/integration/` queda fuera del job `verify` de CI salvo que se ejecute `--release`.

- **H-03 (Menor) — Tipografía `Plus Jakarta Sans` de `docs/DESIGN.md` no empaquetada**
  1. Revisar `pubspec.yaml`, `lib/app/theme/app_theme.dart` y existencia de `assets/fonts/`.
  - **Esperado** — `docs/DESIGN.md` especifica `Plus Jakarta Sans` empaquetada localmente en `assets/fonts/` (100 % offline).
  - **Observado** — No existe `assets/fonts/`, `pubspec.yaml` no tiene sección `fonts:` y `app_theme.dart` no define `fontFamily` (usa la fuente del sistema Android).

- **H-04 (Menor) — Cobertura de pruebas unitarias/widget y locale por defecto**
  1. Revisar `test/unit/settings_domain_test.dart`, `test/unit/currency_formatter_test.dart` y ausencia de widget tests.
  - **Esperado** — Probar también límites de longitud (`> 60` nombre, `> 5` moneda), el locale por defecto `'es_PE'` en `CurrencyFormatter` y navegación/responsividad de `AppShell` (`< 600 dp` / `>= 600 dp`) y `SettingsScreen`.
  - **Observado** — `currency_formatter_test.dart` solo prueba `locale: 'en_US'`; no hay tests de longitud máxima ni widget tests de `AppShell`/`SettingsScreen`.

- **H-05 (Menor / Mejora de sensor) — `check_layers.py` no bloquea `domain → core/database/*`**
  1. Ejecutado en aislamiento con `import 'package:negocios_jm/core/database/app_database.dart';` dentro de `features/a/domain/x.dart`.
  - **Esperado** — Mantener `domain/` desacoplado de Drift/SQLite también a través de `core/database/`.
  - **Observado** — `check_layers.py` devuelve `exit 0` (no prohibido por la regla actual; hoy `lib/features/settings/domain/` cumple y no la importa).

## Veredicto

**DEVUELTO** — Bloqueos de verificación y brecha en ejecución de pruebas: (1) `python scripts/verify_cuts.py 01` falla por cambio sin preparar y shebang roto en `scripts/flutter-build.sh`; (2) `scripts/flutter-verify.sh` no ejecuta `test/integration` en `--ci` (necesario para `CA-06`); y (3) no fue posible verificar de forma propia ni la ejecución Flutter/UI (`CA-01`..`CA-04`, `CA-06`) ni los metadatos del Run #5 de GitHub Actions desde este entorno. Solo `CA-05` quedó completamente verificado con evidencia propia (incluyendo pruebas aisladas de ambos sensores).
