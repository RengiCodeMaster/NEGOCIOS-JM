# Salida a producción

Evalúa el commit o artefacto que vas a publicar. Registra la evidencia en la entrega o el PR. Reutiliza resultados vigentes del mismo artefacto y justifica lo que no aplique.

## Antes de publicar

- [ ] **Producto** — Todos los flujos acordados en [PRODUCT.md](PRODUCT.md) funcionan de extremo a extremo en un entorno representativo, incluidos errores y recuperación. Ningún flujo depende de datos simulados ni de acciones pendientes.
- [ ] **Versión** — La CI pasó para ese commit. Ejecuta `bash scripts/verify.sh --release` en el entorno de pruebas con sus dependencias e integraciones configuradas. Confirma el artefacto de producción y las pruebas de integración aplicables.
- [ ] **Seguridad** — Confirma los resultados de `bash scripts/security-scan.sh` y los [controles aplicables](security/checklist-appsec.md). Para cambios críticos enlaza el QA aprobado y las pruebas negativas.
- [ ] **Operación** — Comprueba configuración, secretos, alertas y objetivos de servicio. Ensaya el despliegue y la reversión del [runbook](runbook.md). Si hay datos persistentes, valida migraciones y restauración.

Si falta una comprobación obligatoria o falla un criterio, marca la entrega **BLOQUEADA** e indica qué falta. Una versión **LISTA** requiere evidencia de todos los puntos aplicables.

## Después de publicar

- [ ] Confirma la versión activa, la salud del servicio y un flujo esencial con una prueba segura. Revisa errores y latencia. Si se supera el umbral acordado, aplica la reversión y verifica la recuperación.
