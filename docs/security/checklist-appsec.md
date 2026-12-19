# Checklist de seguridad de aplicación

- [ ] **Autenticación** — Las rutas privadas requieren una sesión o token válido. Comprueba el rechazo cuando falta o ha expirado.
- [ ] **Sesiones** — El cierre de sesión invalida la sesión según el diseño. Las cookies de sesión usan los atributos pertinentes de seguridad.
- [ ] **Roles** — El servidor verifica el permiso de cada acción. Comprueba que una cuenta sin el rol requerido recibe la denegación esperada.
- [ ] **Aislamiento de datos (IDOR)** — El servidor comprueba propiedad o pertenencia al consultar o modificar cada recurso. Verifica el aislamiento con dos cuentas de prueba.
- [ ] **Validación de entradas** — El servidor valida tipos, formatos y tamaños. Las consultas a persistencia están parametrizadas.
- [ ] **Secretos** — Las credenciales se inyectan desde el entorno o un gestor de secretos. Revisa que repositorio, logs y artefactos estén libres de secretos.
- [ ] **Headers y CORS** — Revisa las cabeceras de seguridad aplicables y confirma que CORS permite únicamente los orígenes necesarios.
- [ ] **Datos del frontend** — Las respuestas y artefactos del cliente contienen solo los datos necesarios y autorizados. Revisa campos, errores y mapas de código publicados.
- [ ] **Protección CSRF** — Las operaciones que cambian estado y usan credenciales enviadas automáticamente tienen protección acorde al diseño.
- [ ] **Dependencias** — Audita las versiones resueltas y registra la remediación o la excepción aprobada de cada hallazgo aplicable.

Referencia [OWASP ASVS](https://asvs.owasp.org/).
