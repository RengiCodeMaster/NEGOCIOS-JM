# Checklist de seguridad de aplicación

- [ ] **Autenticación** — Comprueba el rechazo de credenciales ausentes o caducadas en rutas privadas (401 cuando corresponda).
- [ ] **Sesiones** — El cierre de sesión invalida la sesión según el diseño. Las cookies de sesión usan los atributos pertinentes de seguridad.
- [ ] **Roles** — Comprueba que el servidor deniega la acción a una cuenta autenticada sin permiso (403 cuando corresponda).
- [ ] **Aislamiento de datos (IDOR)** — Verifica con dos cuentas de prueba que el acceso cruzado no revela ni modifica datos ajenos.
- [ ] **Validación de entradas** — El servidor valida tipos, formatos y tamaños. Las consultas a persistencia están parametrizadas.
- [ ] **Secretos** — Las credenciales se inyectan desde el entorno o un gestor de secretos. Revisa que repositorio, logs y artefactos estén libres de secretos.
- [ ] **Headers y CORS** — Revisa las cabeceras de seguridad aplicables y confirma que CORS permite únicamente los orígenes necesarios.
- [ ] **Datos del frontend** — Las respuestas y artefactos del cliente contienen solo los datos necesarios y autorizados. Revisa campos, errores y mapas de código publicados.
- [ ] **Protección CSRF** — Las operaciones que cambian estado y usan credenciales enviadas automáticamente tienen protección acorde al diseño.
- [ ] **Dependencias** — Audita las versiones resueltas y registra la remediación o la excepción aprobada de cada hallazgo aplicable.

Referencia [OWASP ASVS](https://asvs.owasp.org/).
