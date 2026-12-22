# AGENTS.md

## Comandos base

| Comando | Ejecución desde la raíz |
| --- | --- |
| `dev` | [Inicio local](docs/runbook.md#inicio-local) |
| [`verify`](scripts/verify.sh) | `bash scripts/verify.sh` |
| [`security-scan`](scripts/security-scan.sh) | `bash scripts/security-scan.sh` |

## Reglas permanentes

- Avanza una tarea a la vez. No inventes requisitos. Reutiliza lo existente y justifica nuevas dependencias o abstracciones.
- Busca por ruta o símbolo. Lee solo los fragmentos y skills aplicables. Reutiliza el contexto vigente.
- Reutiliza evidencia vigente del mismo código, entorno y alcance. Repite lo afectado, respeta los controles automáticos y conserva la independencia del QA.
- Ante un error recurrente, prioriza una prueba, luego un sensor existente y después la skill correspondiente. Reserva este archivo para reglas universales.

## Cómo elegir el flujo

Usa el riesgo más alto aplicable y reevalúalo si cambia el alcance.

| Flujo | Cuándo | Contexto y acción |
| --- | --- | --- |
| Rápido | Ajuste local reversible sin cambiar reglas ni datos | Revisa el archivo y las pruebas afectadas. Corrige y comprueba directamente. |
| Estándar | Funcionalidad o cambio de comportamiento | Consulta lo relevante de [producto](docs/PRODUCT.md) y [arquitectura](docs/ARCHITECTURE.md). Escribe una [spec breve](docs/templates/spec.md), implementa y prueba éxito y error. |
| Crítico | Accesos, pagos, datos sensibles, migraciones destructivas o cambios difíciles de revertir | Al estándar añade [plan](docs/templates/plan.md), [controles aplicables](docs/security/checklist-appsec.md), aprobación previa, pruebas negativas y QA independiente. |

Consulta el [índice de cortes](docs/specs/index.md) para el orden y las dependencias. Antes de publicar aplica la [lista de producción](docs/produccion.md).
Al cerrar, resume cambios, pruebas y pendientes. Detalla los fallos.

## Índice de skills

- [planear-corte](.agents/skills/planear-corte/SKILL.md) — Preparar un corte estándar o crítico.
- [ui-ux](.agents/skills/ui-ux/SKILL.md) — Crear o modificar interfaces.
- [qa-corte](.agents/skills/qa-corte/SKILL.md) — QA independiente en cambios críticos o por solicitud.
- [pentest](.agents/skills/pentest/SKILL.md) — Revisión de seguridad autorizada.
