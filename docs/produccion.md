# Salida a producción

Identifica el artefacto, enlaza la evidencia vigente en la entrega o el PR y justifica lo que no aplique.

## Antes de publicar

- [ ] **Autorización** — Confirma el permiso del usuario para publicar esta versión y el informe del subagente de seguridad dentro del [alcance autorizado](security/scope-pentest.md).

- [ ] **Producto** — Verifica las [condiciones de entrega](PRODUCT.md#condiciones-de-entrega) con integraciones reales, incluidos errores y recuperación.
- [ ] **Versión** — Confirma la CI del commit y el resultado de [verificación de la versión](ARCHITECTURE.md#comandos-de-verificación) en el entorno de pruebas. Ejecuta las verificaciones pendientes.
- [ ] **Cortes** — Comprueba que cada cambio del artefacto pertenece a un corte listo o a un ajuste rápido verificado. Enlaza el QA independiente vigente de cada corte incluido. Ejecuta `bash scripts/verify.sh --release` sobre la versión candidata, sin cortes en curso ni en QA. Los pendientes futuros quedan fuera de la entrega.
- [ ] **Seguridad** — Confirma los resultados de `bash scripts/security-scan.sh` y los [controles aplicables](security/checklist-appsec.md). Para cambios críticos enlaza también las pruebas negativas del plan. Una comprobación obligatoria pendiente en el informe de seguridad bloquea la publicación.
- [ ] **Operación** — Comprueba configuración, secretos, alertas y objetivos de servicio. Ensaya el despliegue y la reversión del [runbook](runbook.md). Si hay datos persistentes, valida migraciones y restauración.

Si falta una comprobación obligatoria o falla un criterio, marca la entrega **BLOQUEADA** e indica qué falta. Una versión **LISTA** requiere evidencia de todos los puntos aplicables.

## Después de publicar

- [ ] Confirma la versión activa, la salud del servicio y un flujo esencial con una prueba segura. Revisa errores y latencia. Si se supera el umbral acordado, aplica la reversión y verifica la recuperación.
