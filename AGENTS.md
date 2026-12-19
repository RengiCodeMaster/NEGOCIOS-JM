# AGENTS.md

## Comandos base

| Comando | Ejecución desde la raíz |
| --- | --- |
| `dev` | `<comando para iniciar el entorno de desarrollo>` |
| [`verify`](scripts/verify.sh) | `bash scripts/verify.sh` |
| [`security-scan`](scripts/security-scan.sh) | `bash scripts/security-scan.sh` |

## Reglas permanentes

- Lee [PRODUCT.md](docs/PRODUCT.md) y [ARCHITECTURE.md](docs/ARCHITECTURE.md) antes de editar código.
- Avanza una tarea a la vez.
- No inventes requisitos.
- Registra los errores repetidos en el harness.

## Operación y cortes

- [Runbook](docs/runbook.md) para iniciar el proyecto, acceder con cuentas de prueba y desplegar.
- [Índice de cortes](docs/specs/index.md) para consultar el orden, las dependencias y el estado.

## Índice de skills

- [planear-corte](.agents/skills/planear-corte.md) — Cárgala para definir la spec y el plan del siguiente corte.
- [qa-corte](.agents/skills/qa-corte.md) — Cárgala para verificar un corte terminado.
- [pentest](.agents/skills/pentest.md) — Cárgala para revisar los controles de seguridad dentro del alcance autorizado.
