# AGENTS.md

## Comandos base

| Comando | Ejecución desde la raíz |
| --- | --- |
| `dev` | [Inicio local](docs/runbook.md#inicio-local) |
| [`verify`](scripts/verify.sh) | `bash scripts/verify.sh` |
| [`security-scan`](scripts/security-scan.sh) | `bash scripts/security-scan.sh` |

## Reglas permanentes

- Antes de editar código, lee las secciones relevantes de [producto](docs/PRODUCT.md) y [arquitectura](docs/ARCHITECTURE.md). Reutiliza lo ya leído si sigue vigente.
- Avanza una tarea a la vez.
- No inventes requisitos. Resuelve el caso actual con el cambio más simple que cumpla los criterios.
- Reutiliza lo existente. Justifica dependencias y abstracciones nuevas. Evita refactorizaciones ajenas.
- Busca primero por ruta o símbolo. Carga solo la skill y los fragmentos necesarios. Resume resultados y muestra el detalle al fallar.
- Ante un error repetido, añade una prueba o regla breve donde se pueda prevenir.

## Cómo elegir el flujo

Usa el riesgo más alto que aplique. Si cambia el alcance, vuelve a evaluarlo.

| Flujo | Cuándo | Qué hacer |
| --- | --- | --- |
| Rápido | Ajuste local y reversible sin cambiar reglas ni datos | Corrige y comprueba el resultado directamente. |
| Estándar | Funcionalidad habitual o cambio de comportamiento | Escribe una [spec breve](docs/templates/spec.md), implementa y prueba el caso esperado y el de error. |
| Crítico | Accesos, pagos, datos sensibles, migraciones destructivas o cambios difíciles de revertir | Añade [plan](docs/templates/plan.md), aprobación antes de implementar, pruebas negativas y QA independiente. |

Al cerrar, indica qué cambió, qué probaste y qué quedó pendiente. Antes de publicar aplica la [lista de producción](docs/produccion.md) en los tres flujos.

## Operación y cortes

- [Runbook](docs/runbook.md) para iniciar el proyecto, acceder con cuentas de prueba y desplegar.
- [Índice de cortes](docs/specs/index.md) para consultar el orden, las dependencias y el estado.

## Índice de skills

- [planear-corte](.agents/skills/planear-corte/SKILL.md) — Para preparar un corte estándar o crítico.
- [qa-corte](.agents/skills/qa-corte/SKILL.md) — Para QA independiente en cambios críticos o por solicitud.
- [pentest](.agents/skills/pentest/SKILL.md) — Cárgala para revisar los controles de seguridad dentro del alcance autorizado.
