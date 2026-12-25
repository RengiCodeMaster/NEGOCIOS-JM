# Arquitectura

## Estilo arquitectónico

- **Estilo** — [Estilo elegido y motivo de la elección.]
- **Componentes** — [Componentes principales y responsabilidad de cada uno.]

## Mapa de carpetas

| Ruta | Responsabilidad |
| --- | --- |
| [Ruta principal] | [Qué contiene y qué responsabilidad tiene.] |

## Dependencias e importaciones

- **Dirección permitida** — `[carpeta que importa] → [carpeta que puede importar]`.
- **Importaciones prohibidas** — `[carpeta que importa] → [carpeta que queda fuera de su frontera]`.

## Fronteras de seguridad

- **Autenticación** — [Dónde se verifica la identidad y en qué puntos de entrada.]
- **Autorización** — [Dónde se comprueban los permisos sobre cada acción y recurso protegido.]
- **Secretos** — [Dónde se almacenan, cómo se inyectan y qué componentes pueden leerlos.]

## Comandos de verificación

Ejecuta desde la raíz. Documenta la preparación del entorno y las integraciones en el [runbook](runbook.md).

| Verificación | Cuándo | Comando |
| --- | --- | --- |
| Estructura, tipos, lint y pruebas unitarias | Local y pre-commit | `bash scripts/verify.sh` |
| Preparación, verificación y compilación aplicable | CI | `bash scripts/verify.sh --ci` |
| Secretos, SAST y dependencias | Local o CI | `bash scripts/security-scan.sh` |
| Verificación y pruebas de la versión | Entorno de pruebas | `bash scripts/verify.sh --release` |

### Valores predeterminados

- **npm** — Con `package.json` exige `typecheck`, `lint` y `test:unit`. CI usa `npm ci` con lockfile. CI y versión exigen `build`. La versión añade `test:e2e` y, si existe, `test:integration`.
- **Python** — Con `pyproject.toml` o `requirements.txt` ejecuta mypy, Ruff y pytest sobre `tests/unit`. La versión añade `tests/e2e` e integración si existe `tests/integration`.
- **Seguridad** — El escaneo requiere Gitleaks, Semgrep y los auditores aplicables (npm con lockfile o pip-audit). El hook comprueba secretos preparados si dispone de Gitleaks.

Los comandos predeterminados detectan npm y Python por sus manifiestos en la raíz. Ambos scripts usan el [detector de archivos](../scripts/project-files.sh) en todo el árbol. Excluye el harness, metadatos, documentación, formatos habituales de configuración, entornos y cachés. Las carpetas vacías y `.gitkeep` no activan controles. Sin manifiesto compatible, encontrar código exige configurar la verificación y la auditoría del proyecto. La plantilla vacía bloquea la salida a producción.

### Adaptación del proyecto

Para otro stack o monorepo, configura las listas de argumentos en [verify.sh](../scripts/verify.sh). Por ejemplo, `project_verify=(make check)` sustituye la detección para todos los módulos. Define también `project_release=(make test-release)` para las pruebas adicionales. Son opcionales `project_setup` (preparación en CI) y `project_build` (compilación en CI y versión).

En [security-scan.sh](../scripts/security-scan.sh), `project_audit=(make audit)` sustituye la auditoría de dependencias predeterminada y debe cubrir todos los módulos, incluidos npm y Python cuando existan. Los manifiestos de otros gestores reconocidos por el script exigen esa configuración incluso en proyectos mixtos. Revisa las exclusiones y los gestores al aprobar el stack. Gitleaks y Semgrep se mantienen. La [CI](../.github/workflows/ci.yml) se activa en PR y en cada push de cualquier rama o etiqueta.
