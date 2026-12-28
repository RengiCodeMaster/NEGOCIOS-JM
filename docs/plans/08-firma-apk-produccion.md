# Plan del corte 08 — Firma digital y APK final

- **Spec** — [Firma digital y generación del APK de producción](../specs/08-firma-apk-produccion.md)

## Tareas

- [ ] Generar en la nube una clave privada permanente y su certificado. Rechazar sobrescritura y contraseña incorrecta (CA-01, CA-05).
  - **Archivos estimados** — `scripts/create-signing-key.sh`.
  - **Comando de verificación** — `keytool -list -v -keystore negocios-jm.p12`
- [ ] Configurar ANDROID_KEYSTORE_BASE64, ANDROID_KEYSTORE_PASSWORD, ANDROID_KEY_ALIAS y ANDROID_KEY_PASSWORD en GitHub Secrets. Entregar al dueño la copia cifrada y comprobar que recupera el mismo certificado. Rechazar copias alteradas y limpiar temporales (CA-01, CA-02, CA-05).
  - **Archivos estimados** — `scripts/verify-signing.sh`, `docs/runbook.md`.
  - **Comando de verificación** — `bash scripts/verify-signing.sh`
- [ ] Configurar Gradle y la versión 1.0.0+2. Mantener nombre, icono e identificador. Impedir la firma de depuración en producción y rechazar una identidad distinta (CA-03, CA-04, CA-05).
  - **Archivos estimados** — `pubspec.yaml`, `scripts/flutter-setup.sh`, configuración de Gradle generada.
  - **Comando de verificación** — `flutter build apk --release`
- [ ] Conservar la CI actual. Crear el flujo manual Generar APK oficial con acceso restringido, controles previos, firma, validación y descarga de Negocios-JM-v1.0.0.apk con SHA-256. Probar secretos ausentes, certificado distinto, versión incorrecta y bloqueos de entrega (CA-03, CA-04, CA-05, CA-06).
  - **Archivos estimados** — `.github/workflows/release.yml`, `scripts/verify-signing.sh`.
  - **Comando de verificación** — `apksigner verify --verbose --print-certs Negocios-JM-v1.0.0.apk`
- [ ] Regularizar QA independiente, ejecutar las pruebas negativas de firma y la revisión de seguridad autorizada. Verificar instalación, actualización y recuperación en Android antes de la entrega (CA-01, CA-02, CA-03, CA-04, CA-05, CA-06).
  - **Archivos estimados** — `docs/specs/`, `docs/security/reports/`, [lista de producción](../produccion.md).
  - **Comando de verificación** — `bash scripts/verify.sh --release && bash scripts/security-scan.sh`
  - **Reversión** — Detener la entrega si falla una comprobación. Conservar la última versión válida, recuperar la misma clave desde la copia cifrada ante pérdida de acceso y no sustituirla automáticamente. Si la versión ya se instaló, corregir con código de versión superior y el mismo certificado.

## Log de decisiones y bloqueos

| Fecha | Decisión o bloqueo | Motivo o siguiente acción |
| --- | --- | --- |
| 2026-12-27 | Sin instalaciones locales | Utilizar herramientas en la nube |
| 2026-12-27 | GitHub sin secretos configurados | Crear las credenciales permanentes |
| 2026-12-27 | QA anterior pendiente | Completar las verificaciones obligatorias |
| 2026-12-27 | Versión definitiva 1.0.0 | Generar APK firmado tras superar los controles |
