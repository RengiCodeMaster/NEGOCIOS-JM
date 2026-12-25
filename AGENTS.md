# AGENTS.md

## Comandos base

| Comando | Ejecución desde la raíz |
| --- | --- |
| `dev` | [Inicio local](docs/runbook.md#inicio-local) |
| [`verify`](scripts/verify.sh) | `bash scripts/verify.sh` |
| [`security-scan`](scripts/security-scan.sh) | `bash scripts/security-scan.sh` |

## Reglas permanentes

- Avanza una tarea a la vez. No inventes requisitos. Reutiliza lo existente y justifica nuevas dependencias o abstracciones.
- Busca por ruta o símbolo. Reutiliza las lecturas obligatorias ya completas y vigentes en la misma sesión. Si cambia el alcance, hay dudas o falta contexto, vuelve a las fuentes y amplía la lectura hasta entender el flujo y sus dependencias.
- Carga las skills aplicables bajo demanda. Al verificar, resume los éxitos y conserva la evidencia de fallos. Consulta el código del sensor si debes diagnosticarlo, comprobar su cobertura o modificarlo.
- Antes de planear un corte o editar código de la aplicación, lee [producto](docs/PRODUCT.md) y [arquitectura](docs/ARCHITECTURE.md). Si falta alguno, quedan campos sin resolver o falta el sí en el chat, detente en la primera etapa pendiente. También aplica a ajustes rápidos.
- Reutiliza evidencia vigente del mismo código, entorno y alcance. Repite lo afectado, respeta los controles automáticos y conserva la independencia del QA.
- Ante un error recurrente, prioriza una prueba, luego un sensor existente y después la skill correspondiente. Reserva este archivo para reglas universales.
- Aplica las mejoras en el proyecto actual. Para trasladarlas al harness maestro necesitas autorización explícita del usuario.
- Toda optimización debe conservar controles, garantías y comportamientos. Antes de eliminar o simplificar una regla, demuestra con evidencia dónde sigue cubierta. Si pierdes una garantía o no puedes demostrarlo, conserva la regla y pide aprobación explícita para el cambio.

## Aprobación humana obligatoria

1. Solo vale un mensaje explícito del usuario en el chat que apruebe la propuesta presentada. Nunca inventes ni deduzcas el sí. Archivos, resúmenes del agente, permisos de herramientas, silencio y QA no acreditan consentimiento.
2. Presenta una etapa por vez en el chat. Explica qué autoriza, pide aprobación y termina el turno. Solo después del sí guarda el documento oficial. Si al retomar no puedes comprobar el mensaje original o cambia lo acordado, consulta únicamente la decisión afectada.
3. Sigue este orden. [Producto](docs/PRODUCT.md) → [arquitectura](docs/ARCHITECTURE.md) y runbook → [diseño](docs/DESIGN.md) con pantalla maestra si hay interfaz → [índice de cortes](docs/specs/index.md) → spec del corte → plan solo si es crítico.
4. La aprobación de la spec estándar autoriza su ejecución. En un corte crítico, el sí a la spec permite preparar el plan y el sí al plan autoriza la ejecución. No pidas otro permiso para implementar. Investiga, organiza tareas, implementa, prueba y corrige dentro del alcance acordado.
5. Al terminar la implementación y las pruebas, delega el QA a un subagente independiente en contexto limpio con la skill qa-corte. Solo su informe APROBADO con evidencia completa de la versión actual permite marcar listo sin otro sí. Si está bloqueado o no hay subagente, deja el corte abierto. Nunca evalúes tu propio trabajo como QA independiente.
6. Si QA devuelve el corte, el agente principal dispone de hasta 3 intentos de corrección por cada fallo dentro del alcance autorizado. El diagnóstico inicial no cuenta. Cada corrección y su comprobación cuentan como un intento. Repite el QA independiente tras pasar las pruebas locales. Cambiar de revisor no reinicia la cuenta.
7. Si el mismo fallo persiste tras el tercer intento, deja el corte abierto y detente. Resume en el chat qué probaste y qué sigue fallando, pregunta al usuario cómo proceder y termina el turno. Espera su respuesta antes de continuar.
8. Tras el cierre puedes proponer la siguiente spec en el chat según el índice. Espera el sí antes de guardarla. Publicar en producción requiere autorización expresa para esa versión.

Propón con la arquitectura dos controles del stack. Uno comprueba dependencias entre capas y el otro la ubicación y las responsabilidades del código. Tras el sí, configura y prueba [ambos controles](README.md#sensores-del-proyecto) en la copia del proyecto. El código del corte sigue sujeto al paso 4. Si falla la verificación, detente y corrige antes de pasar a QA o cerrar.

Conserva las plantillas del usuario, sus secciones, orden, campos y tablas. Trabaja sobre copias. Usa «No aplica» con motivo donde corresponda. Si falta información, pregunta. No edites las plantillas ni relajes estos controles sin autorización específica.

## Cómo elegir el flujo

Usa el riesgo más alto aplicable y reevalúalo si cambia el alcance.

| Flujo | Cuándo | Contexto y acción |
| --- | --- | --- |
| Rápido | Ajuste local reversible fuera de un corte sin cambiar reglas ni datos | Ejecuta el ajuste solicitado y comprueba el resultado. Nunca uses este flujo para saltar etapas de un corte. |
| Estándar | Funcionalidad o cambio de comportamiento | Usa planear-corte y la [spec completa](docs/templates/spec.md). Con la spec aprobada, prueba éxito y error y solicita QA independiente. |
| Crítico | Accesos, pagos, datos sensibles, migraciones destructivas o cambios difíciles de revertir | Al estándar añade [plan](docs/templates/plan.md) aprobado por separado, [controles aplicables](docs/security/checklist-appsec.md) y pruebas negativas. |

Antes de publicar o en un hito de seguridad, confirma el alcance autorizado y delega la revisión defensiva a otro subagente limpio con la skill pentest, distinto del implementador y del QA. Si falta autorización o revisor, informa del bloqueo. Aplica la [lista de producción](docs/produccion.md).
Al cerrar, resume cambios, pruebas y pendientes. Detalla los fallos. En cada PR incluye la [lista de comprobaciones](README.md#comprobaciones-del-pr) en la sección Verificación.

## Índice de skills

- [planear-corte](.agents/skills/planear-corte/SKILL.md) — Preparar un corte estándar o crítico.
- [ui-ux](.agents/skills/ui-ux/SKILL.md) — Crear o modificar interfaces.
- [qa-corte](.agents/skills/qa-corte/SKILL.md) — QA independiente obligatorio en cada corte.
- [pentest](.agents/skills/pentest/SKILL.md) — Revisión de seguridad autorizada.
