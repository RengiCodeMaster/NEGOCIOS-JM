---
name: qa-corte
description: Verifica un corte contra su spec y emite un veredicto con evidencia. Úsala para QA independiente al cerrar cambios críticos o cuando se solicite.
---

# QA de un corte

1. Ejecuta la revisión como subagente QA en una sesión limpia al cerrar el corte. Basa el veredicto en evidencia observada durante la revisión.
2. Lee la spec y las secciones aplicables de `docs/runbook.md` y `docs/security/checklist-appsec.md`. Registra los documentos o insumos faltantes como bloqueos para las comprobaciones que dependan de ellos.
3. Levanta la app en el entorno de pruebas con los comandos de arranque y seed del runbook. Usa las cuentas de prueba cuando el flujo requiera sesión.
4. Prueba los flujos mediante la interfaz documentada. Para flujos web usa el navegador integrado. Comprueba el resultado visible y registra errores de consola y solicitudes fallidas en la red.
5. Con datos de prueba y las interfaces documentadas, verifica las negativas aplicables. Confirma el 401 sin autenticar, el 403 con una cuenta sin permiso y el rechazo del acceso cruzado entre dos usuarios de prueba conforme a la spec. Comprueba que los datos ajenos no se muestran ni se modifican.
6. Guarda el veredicto en `docs/specs/XX-nombre.qa.md` con `docs/templates/qa-report.md`. Registra PASS o FAIL por criterio ejecutado, la evidencia y los pasos para reproducir cada hallazgo funcional. Emite APROBADO solo si se verifican todos los criterios y controles aplicables. Si queda un fallo o una comprobación obligatoria bloqueada, emite DEVUELTO y explica el motivo.

`src/` queda en modo de solo lectura durante QA. Reporta los hallazgos para que el responsable del corte los corrija.
