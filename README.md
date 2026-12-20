# Plantilla de harness de ingeniería

Plantilla para construir aplicaciones por cortes y comprobar cada versión antes de publicarla.

## Dónde poner el contexto

1. Describe usuarios, reglas y condiciones de entrega en [PRODUCT.md](docs/PRODUCT.md). Acuerda el stack y los límites en [ARCHITECTURE.md](docs/ARCHITECTURE.md).
2. Ordena las funcionalidades en el [índice de cortes](docs/specs/index.md). Copia la [plantilla de spec](docs/templates/spec.md) en `docs/specs/XX-nombre.md` o pide al agente que prepare el siguiente corte.
3. Sigue el [flujo según el riesgo](AGENTS.md#cómo-elegir-el-flujo). Para publicar, usa la [lista de producción](docs/produccion.md).

## Iniciar un proyecto

Sustituye los nombres de ejemplo por los de tu plantilla y tu proyecto.

Si el repositorio de origen está marcado como plantilla en GitHub, crea y clona un repositorio privado con GitHub CLI.

```sh
gh repo create TU_ORG/NUEVO_PROYECTO --template ORG/REPO_PLANTILLA --private --clone
```

Para copiar la plantilla a una carpeta local sin su historial, usa degit e inicializa Git.

```sh
npx degit ORG/REPO_PLANTILLA NUEVO_PROYECTO
cd NUEVO_PROYECTO
git init
```

Desde la raíz del nuevo proyecto, activa los hooks en Bash.

```sh
chmod +x scripts/verify.sh scripts/security-scan.sh .githooks/pre-commit
git config core.hooksPath .githooks
```

Si Git no detecta los permisos de ejecución, regístralos al preparar el primer commit con `git add --chmod=+x scripts/verify.sh scripts/security-scan.sh .githooks/pre-commit`.

Documenta el arranque, despliegue y reversión en el [runbook](docs/runbook.md).

## Qué comprueba cada comando

| Comando | Cuándo y qué exige |
| --- | --- |
| `bash scripts/verify.sh` | En cada commit comprueba la sintaxis de los scripts, el límite de líneas y los enlaces locales de AGENTS.md. Con una app exige tipos, lint y pruebas unitarias. |
| `bash scripts/verify.sh --release` | En el entorno de pruebas exige una app, repite la verificación y añade las pruebas de la versión. |
| `bash scripts/security-scan.sh` | En CI o en local exige Gitleaks, Semgrep y el auditor de dependencias aplicable. El hook local solo añade Gitleaks si está instalado. |

La detección usa manifiestos en la raíz. Si conviven ambos stacks, se verifican los dos.

- **npm** — Con `package.json`, define `typecheck`, `lint` y `test:unit`. La CI requiere lockfile y `build`. La versión candidata exige `build` y `test:e2e` y ejecuta `test:integration` si existe.
- **Python** — Con `pyproject.toml` o `requirements.txt`, instala las dependencias, mypy, Ruff y pytest. Se ejecuta `tests/unit` y, para la versión, `tests/e2e` y `tests/integration` si esta última carpeta existe. La auditoría usa pip-audit.

Sin manifiesto, la plantilla solo valida su estructura. Si detecta `src/`, `app/` o `apps/`, o si pides `--release`, falla. Para otros stacks o monorepos adapta los dos scripts y la [CI](.github/workflows/ci.yml) al crear el proyecto.
