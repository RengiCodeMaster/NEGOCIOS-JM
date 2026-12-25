# Runbook

## Requisitos previos

- Flutter SDK 3.x (con Dart 3.x) en el `PATH`.
- Android SDK (API 26+ mínimo, API 34/35 compilación) y Java 17 para generar el APK.
- Python 3.x para los controles de arquitectura y scripts del harness.
- Bash (Git Bash / WSL en Windows o terminal estándar en Linux/macOS) para ejecutar `scripts/verify.sh` y `scripts/security-scan.sh`.
- Emulador Android o teléfono físico con depuración USB para pruebas e instalación directa.
- Gitleaks y Semgrep para ejecutar el escaneo de seguridad completo.

## Variables de entorno

| Variable | Entorno | Obligatoria | Valor de ejemplo u origen |
| --- | --- | --- | --- |
| `ANDROID_HOME` | Local y CI | Sí (para compilar APK) | Ruta local al SDK de Android (ej. `C:\Users\<usuario>\AppData\Local\Android\Sdk`) |
| `JAVA_HOME` | Local y CI | Sí (para compilar APK) | Ruta local al JDK 17 |
| `SEMGREP_CONFIG` | Local y CI | No | `p/default` (valor por defecto en `security-scan.sh`) |

## Inicio local

1. Ejecuta `flutter pub get` desde la raíz del proyecto.
2. Genera el código de Drift (si se modifican tablas/DAOs): `dart run build_runner build --delete-conflicting-outputs`.
3. Ejecuta `flutter run` desde la raíz (con un emulador o teléfono Android conectado).
4. Para generar un APK instalable de prueba: `flutter build apk --debug` (artefacto en `build/app/outputs/flutter-apk/app-debug.apk`).

## Seed y acceso de prueba

- **Seed** — No hay backend ni script de seed externo. En desarrollo se puede cargar un catálogo de ejemplo opcional (chupetes, gelatinas y un cliente fiado de prueba) desde una utilidad de pruebas locales o datos de ejemplo en `test/`.
- **URL de inicio de sesión** — No aplica (app Android offline sin inicio de sesión ni servidor).

| Rol | Usuario o correo | Contraseña de prueba local |
| --- | --- | --- |
| Dueño/a del negocio | No aplica (acceso directo local) | No aplica |

## Despliegue

1. Confirmar que el código pasó `bash scripts/verify.sh --release`, `bash scripts/security-scan.sh` y el QA/pentest correspondiente.
2. Incrementar versión y `versionCode` en `pubspec.yaml` y compilar el APK de producción: `flutter build apk --release` (firmado con el keystore del proyecto; nunca subir el keystore al repositorio).
3. Instalar `build/app/outputs/flutter-apk/app-release.apk` en un teléfono de prueba y verificar arranque offline (modo avión), creación de venta, fiado, abono, gasto y respaldo/restauración.

## Operación y reversión

- **Detección** — En v1 (offline sin telemetría remota), los errores se detectan mediante pruebas manuales, reportes de la usuaria y revisión de logs con `flutter logs` / `adb logcat` si se conecta por USB.
- **Reversión** — Como no hay servidor, no distribuir el APK defectuoso y publicar un APK corregido con un `versionCode` superior (Android no permite bajar de versión sin desinstalar y perder datos locales).
- **Datos** — La base de datos SQLite usa `schemaVersion` y migraciones incrementales de Drift que conservan los datos al actualizar el APK. Antes de cualquier migración riesgosa, indicar a la usuaria que exporte un respaldo local desde «Ajustes → Respaldo».

Usa la [lista de producción](produccion.md) para decidir si la versión puede publicarse.
