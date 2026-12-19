---
name: qa-corte
description: Verifica de forma independiente un corte terminado y emite un veredicto con evidencia.
---

# QA de un corte

1. Ejecuta la revisión como subagente QA en una sesión limpia al cerrar el corte. Basa el veredicto en evidencia observada durante la revisión.
2. Lee la spec del corte, `docs/runbook.md` y `docs/security/checklist-appsec.md`. Registra los documentos o insumos faltantes como bloqueos para las comprobaciones que dependan de ellos.
3. Levanta la app en el entorno de pruebas con los comandos de arranque y seed del runbook. Usa sus cuentas de prueba para iniciar sesión.
4. Recorre los flujos de la spec con el navegador integrado del agente. Comprueba el resultado visible y registra errores de consola y solicitudes fallidas en la red.
5. Con datos de prueba y las interfaces documentadas, verifica las negativas aplicables. Confirma el 401 sin autenticar, el 403 con una cuenta sin permiso y el rechazo del acceso cruzado entre dos usuarios de prueba conforme a la spec. Comprueba que los datos ajenos no se muestran ni se modifican.
6. Guarda el veredicto en `docs/specs/XX-nombre.qa.md` con `docs/templates/qa-report.md`. Registra PASS o FAIL por criterio ejecutado, la evidencia y los pasos para reproducir cada hallazgo funcional. Emite APROBADO solo si se verifican todos los criterios y controles aplicables. Si queda un fallo o una comprobación obligatoria bloqueada, emite DEVUELTO y explica el motivo.

`src/` queda en modo de solo lectura durante QA. Reporta los hallazgos para que el responsable del corte los corrija.
