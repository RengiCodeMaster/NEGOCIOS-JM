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

### Custodia de la firma

El propietario configura el entorno `produccion` de GitHub Actions, restringido a la rama `main` y con aprobación de despliegue. Verificar la disponibilidad de estas protecciones antes de registrar secretos. Sin protección, detener la configuración. La CI habitual solo usa una clave de ensayo que se descarta.

1. Comprobar que no existe otra identidad de producción, incluso en copias anteriores. Para la primera alta usar una terminal privada de un Codespace temporal de confianza con Java 17 y GitHub CLI autorizado para administrar los secretos y variables del entorno. Revisar el script y ejecutar `bash scripts/create-signing-key.sh enroll` una sola vez. No incluir contraseñas en el chat, comandos, entradas de Actions o Git.
2. Guardar la contraseña aleatoria en el gestor del dueño. El almacén PKCS12 usa la misma contraseña para la clave y el archivo. Descargar `~/negocios-jm-firma/negocios-jm.p12` a una ubicación protegida independiente de GitHub. Volver a cargar esa copia como `~/negocios-jm-firma/copia.p12` para verificar su contenido antes de continuar. Guardar por separado la huella pública SHA-256.
3. Verificar la presencia de los cuatro secretos del plan y la variable `ANDROID_CERT_SHA256` en el entorno. Eliminar el Codespace temporal tras verificar la copia. Si el alta se interrumpe, conservar la misma identidad, revisar lo registrado y completar solo los campos ausentes. No generar otra clave.
4. Para recuperar, abrir la copia en un entorno privado con `keytool -list -v -storetype PKCS12 -keystore negocios-jm.p12 -alias negocios-jm`. Comparar la huella con la guardada y el último APK oficial. Si coinciden, restaurar por entrada estándar del CLI la copia en base64, el alias y las dos contraseñas en el entorno protegido. No enviar archivos privados a Actions como artefactos.

### Alta sin permisos de administración desde Codespaces

Si el CLI responde 403 antes del alta, no amplíes sus permisos. Comprueba en Settings → Environments → produccion que no hay identidad anterior. El propietario ejecuta `bash scripts/create-signing-key.sh manual` en la terminal privada, verifica el respaldo como en el paso 2 y registra estos datos directamente en ese entorno con su sesión de GitHub.

| Tipo | Nombre | Origen |
| --- | --- | --- |
| Secreto | ANDROID_KEYSTORE_BASE64 | Contenido de `ANDROID_KEYSTORE_BASE64.txt` del directorio privado |
| Secreto | ANDROID_KEY_ALIAS | `negocios-jm` |
| Secreto | ANDROID_KEYSTORE_PASSWORD | Contraseña elegida en la terminal privada |
| Secreto | ANDROID_KEY_PASSWORD | Misma contraseña del PKCS12 |
| Variable | ANDROID_CERT_SHA256 | Contenido de `ANDROID_CERT_SHA256.txt` |

El archivo base64 contiene la clave cifrada. No lo compartas en chats ni lo subas a Git. Conserva el PKCS12 verificado y la contraseña por separado, limpia el portapapeles y elimina el Codespace temporal al terminar. Si la copia falla, recupera el archivo original antes de borrar la terminal.

### Entrega 1.0.0+2

1. Confirmar el QA independiente de los ocho cortes y el informe de seguridad autorizado. Verificar la [lista de producción](produccion.md) y la autorización del dueño para esa versión. Un resultado verde de CI por sí solo no habilita la entrega.
2. En Actions → Generar APK oficial → Run workflow elegir `main` e indicar el SHA completo aprobado. Se exige el cierre de los cortes, la CI con `bash scripts/security-scan.sh` y `bash scripts/verify.sh --release`. La preparación de Flutter se ejecuta después de verificar el checkout limpio. Gradle genera el APK sin firmar. Aprobar el entorno solo tras comprobar las evidencias de esa revisión. Otro ejecutor verifica el binario, firma y comprueba certificado, versión, paquete y alineación.
3. Descargar el artefacto `Negocios-JM-v1.0.0` con el APK y su SHA-256. El artefacto intermedio sin firma no es instalable. No se publica en Google Play ni se crea un GitHub Release.
4. En un teléfono de prueba verificar instalación limpia, actualización desde una versión con la misma firma, arranque en modo avión, venta, fiado, abono, gasto y respaldo/restauración. La firma de depuración es distinta. Antes de retirar una instalación de prueba con datos, exportar y validar un respaldo fuera del dispositivo. No distribuir si falla alguna comprobación.

## Operación y reversión

- **Detección** — En v1 (offline sin telemetría remota), los errores se detectan mediante pruebas manuales, reportes de la usuaria y revisión de logs con `flutter logs` / `adb logcat` si se conecta por USB.
- **Reversión** — Como no hay servidor, no distribuir el APK defectuoso y publicar un APK corregido con un `versionCode` superior (Android no permite bajar de versión sin desinstalar y perder datos locales).
- **Datos** — La base de datos SQLite usa `schemaVersion` y migraciones incrementales de Drift que conservan los datos al actualizar el APK. Antes de cualquier migración riesgosa, indicar a la usuaria que exporte un respaldo local desde «Ajustes → Respaldo».

Usa la [lista de producción](produccion.md) para decidir si la versión puede publicarse.
