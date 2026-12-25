# Arquitectura

## Estilo arquitectónico

- **Estilo** — Arquitectura limpia por capas y organizada por módulos (*feature-first*) dentro de una app Flutter 100 % offline. El propio teléfono aloja la lógica de negocio (capa de dominio) y la base de datos local (SQLite con Drift), manteniendo el código desacoplado, fácil de probar y listo para agregar sincronización remota en el futuro sin reescribir las pantallas.
- **Componentes** —
  - `app`: arranque de la aplicación, tema, navegación y registro de dependencias (Riverpod).
  - `core`: utilidades compartidas, formateadores de moneda/fecha, errores base y acceso a la base de datos SQLite (`drift`).
  - `features/<modulo>/domain`: entidades, reglas de negocio, casos de uso e interfaces de repositorio (Dart puro, sin Flutter ni SQLite).
  - `features/<modulo>/data`: tablas/DAOs de Drift, modelos de mapeo e implementación real de repositorios con transacciones ACID.
  - `features/<modulo>/presentation`: pantallas, widgets reutilizables y controladores/providers de estado (Riverpod).

## Mapa de carpetas

| Ruta | Responsabilidad |
| --- | --- |
| `lib/app/` | Configuración raíz de Flutter (`MaterialApp`), rutas, tema y composición de providers de Riverpod. |
| `lib/core/` | Base de datos Drift (`AppDatabase`, migraciones, respaldo/restauración), errores, formateo de moneda/fechas y utilidades comunes. |
| `lib/features/settings/` | Nombre del negocio, moneda, preferencias y flujo de exportación/importación de respaldo local. |
| `lib/features/catalog/` | Categorías, productos (ej. chupetes, gelatinas u otros), precios, costos y stock. |
| `lib/features/sales/` | Registro de ventas al contado y fiadas, cálculo de subtotales/márgenes y descuento atómico de stock. |
| `lib/features/debts/` | Clientes, cuentas por cobrar (fiados) y registro de abonos totales o parciales. |
| `lib/features/finance/` | Ingresos extra, gastos operativos y movimientos de caja. |
| `lib/features/dashboard/` | Resumen por periodo: ventas, caja, gastos, ganancia neta, total fiado y alertas de stock bajo. |
| `test/unit/` | Pruebas unitarias puras de dominio (reglas de negocio, cálculos de ganancia, deudas y stock). |
| `test/integration/` | Pruebas de integración contra SQLite en memoria (transacciones, migraciones, respaldo/restauración). |
| `test/e2e/` | Pruebas de flujo completo de pantallas clave en Flutter (`integration_test`). |

## Dependencias e importaciones

- **Dirección permitida** —
  - `lib/features/<modulo>/presentation → lib/features/<modulo>/domain, lib/core`
  - `lib/features/<modulo>/data → lib/features/<modulo>/domain, lib/core`
  - `lib/app → lib/features/*, lib/core` (único punto que conecta implementaciones de `data` con interfaces de `domain` vía Riverpod)
  - `lib/features/sales/domain → lib/features/catalog/domain, lib/features/debts/domain` (y contratos compartidos de solo lectura para dashboard/finance)
- **Importaciones prohibidas** —
  - `lib/features/*/domain → data, presentation, package:flutter, package:drift` (el dominio debe ser Dart puro).
  - `lib/features/*/data → presentation` (datos no conoce la interfaz).
  - `lib/features/*/presentation → data` (las pantallas nunca importan DAOs ni tablas directamente).
  - `lib/core → lib/features, lib/app` (el núcleo compartido no depende de módulos concretos).

## Fronteras de seguridad

- **Autenticación** — No aplica en esta versión (uso local de un solo dueño en su propio teléfono; sin cuentas remotas ni login). El acceso queda protegido por el bloqueo del propio dispositivo Android.
- **Autorización** — No aplica en esta versión (un solo rol local: dueño/a del negocio). Toda la información vive en el almacenamiento privado de la aplicación en Android (sandbox del SO).
- **Secretos** — No aplica en esta versión (no hay API keys, tokens de servidor ni credenciales embebidas en el APK). Los archivos de respaldo local exportados solo se generan bajo acción explícita del usuario.

## Comandos de verificación

Ejecuta desde la raíz. Documenta la preparación del entorno y las integraciones en el [runbook](runbook.md).

| Verificación | Cuándo | Comando |
| --- | --- | --- |
| Estructura, tipos, lint y pruebas unitarias | Local y pre-commit | `bash scripts/verify.sh` |
| Preparación, verificación y compilación aplicable | CI | `bash scripts/verify.sh --ci` |
| Secretos, SAST y dependencias | Local o CI | `bash scripts/security-scan.sh` |
| Verificación y pruebas de la versión | Entorno de pruebas | `bash scripts/verify.sh --release` |

### Valores predeterminados

- **npm** — No aplica (el proyecto no usa Node/npm).
- **Python** — No aplica para la app; se usa `python3` solo para los scripts de verificación de arquitectura del harness (`check_layers.py` y `check_placement.py`).
- **Seguridad** — El escaneo requiere Gitleaks, Semgrep y la auditoría de dependencias de Dart/Flutter (`project_audit`). El hook comprueba secretos preparados si dispone de Gitleaks.

### Adaptación del proyecto

En [verify.sh](../scripts/verify.sh) se configuran para Flutter/Dart:
- `project_layers=(python3 scripts/check_layers.py)` — **Control 1 (dependencias entre capas)**: inspecciona todos los `import` de `lib/` y bloquea importaciones prohibidas (`domain` → `data`/`presentation`/`flutter`/`drift`, `data` → `presentation`, `presentation` → `data`, `core` → `features`/`app`).
- `project_placement=(python3 scripts/check_placement.py)` — **Control 2 (ubicación y responsabilidades)**: comprueba que cada módulo en `lib/features/<modulo>/` use solo `domain/`, `data/` y `presentation/`, que las clases de persistencia (`*Dao`, `*Table`, `*RepositoryImpl`) vivan en `data/`, las vistas (`*Screen`, `*Page`, `*Widget`) en `presentation/`, los casos de uso (`*UseCase`) en `domain/`, y que no haya pruebas dentro de `lib/`.
- Cuando se cree el proyecto Flutter (`pubspec.yaml`), se activarán también `project_setup`, `project_verify`, `project_build` y `project_release` en `scripts/verify.sh`, y `project_audit` en `scripts/security-scan.sh`.
