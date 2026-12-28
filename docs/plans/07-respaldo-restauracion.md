# Plan del corte 07 — Respaldo y restauración local

- **Spec** — [Respaldo y restauración local](../specs/07-respaldo-restauracion.md)

## Tareas

- [ ] Generar y verificar una copia consistente de las nueve tablas sin conexión. Simular falta de espacio y comprobar que se conserva el original (CA-01, CA-06).
  - **Archivos estimados** — `lib/core/database/`, `test/integration/backup_test.dart`.
  - **Comando de verificación** — `flutter test test/integration/backup_test.dart`
- [ ] Elegir destino, generar nombres como `NegociosJM_2026-12-27_1530.sqlite` e integrar el selector de compartir de Android. Probar cancelaciones y permisos denegados (CA-02, CA-06).
  - **Archivos estimados** — `pubspec.yaml`, `lib/features/settings/data/`, `test/integration/backup_export_test.dart`.
  - **Comando de verificación** — `flutter test test/integration/backup_export_test.dart`
- [ ] Validar formato, estructura, integridad, relaciones y versión. Rechazar archivos corruptos, vacíos, ajenos o incompatibles antes del reemplazo (CA-03, CA-04).
  - **Archivos estimados** — `lib/core/database/`, `test/integration/backup_validation_test.dart`.
  - **Comando de verificación** — `flutter test test/integration/backup_validation_test.dart`
- [ ] Exigir confirmación, suspender escrituras, crear copia de recuperación y cerrar conexiones antes del reemplazo. Verificar la base restaurada y actualizar pantallas. Probar cancelación, errores e interrupciones (CA-03, CA-05, CA-06, CA-07).
  - **Reversión** — Ante rechazo, cancelación o espacio insuficiente, conservar el original. Si falla el reemplazo recuperar automáticamente la copia anterior. Tras un cierre inesperado completar la recuperación al iniciar, antes de permitir operaciones. Comprobar datos y totales tras éxito y reversión.
  - **Archivos estimados** — `lib/core/database/`, `lib/app/di/app_providers.dart`, `lib/main.dart`, `test/integration/backup_restore_test.dart`.
  - **Comando de verificación** — `flutter test test/integration/backup_restore_test.dart`
- [ ] En Ajustes ofrecer crear, compartir y restaurar, advertir sobre privacidad y mostrar progreso, confirmaciones y resultados. Probar pulsaciones duplicadas, errores y accesibilidad (CA-02, CA-05, CA-08).
  - **Archivos estimados** — `lib/features/settings/presentation/`, `test/widget/backup_screen_test.dart`.
  - **Comando de verificación** — `flutter test test/widget/backup_screen_test.dart`
- [ ] Simular ventas, gastos, productos, fiados y abonos. Restaurar en una instalación limpia, comparar todos los registros y resultados financieros, probar archivos inválidos e interrupciones en Android sin internet. Ejecutar controles de arquitectura y seguridad, aplicar la [lista AppSec](../security/checklist-appsec.md) y solicitar QA independiente tras superar las pruebas (CA-01, CA-02, CA-03, CA-04, CA-05, CA-06, CA-07, CA-08).
  - **Archivos estimados** — `test/integration/`, `test/widget/`, `integration_test/`.
  - **Comando de verificación** — `bash scripts/verify.sh && bash scripts/verify.sh --ci && bash scripts/security-scan.sh && flutter test integration_test`

## Log de decisiones y bloqueos

| Fecha | Decisión o bloqueo | Motivo o siguiente acción |
| --- | --- | --- |
| 2026-12-27 | Reutilizar SQLite y Drift | Evitar cambios innecesarios de esquema |
| 2026-12-27 | Respaldo local sin cifrado adicional | Advertir sobre la privacidad del archivo |
| 2026-12-27 | Flutter no disponible en la terminal actual | Preparar el entorno de pruebas |
| 2026-12-27 | Índice de módulos anteriores desactualizado | Regularizar las verificaciones independientes pendientes antes de iniciar el corte |
