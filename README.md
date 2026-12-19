# Plantilla de harness de ingeniería

Estructura base reutilizable para proyectos de software en cualquier lenguaje o framework.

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

Completa [producto](docs/PRODUCT.md) y [arquitectura](docs/ARCHITECTURE.md). Define `dev` en [AGENTS.md](AGENTS.md) y adapta los sensores al stack.
