# Plantilla de harness de ingeniería

## Iniciar un proyecto

Sustituye los nombres de ejemplo. Elige una de las dos opciones.

**Desde una plantilla de GitHub** con GitHub CLI

```sh
gh repo create TU_ORG/NUEVO_PROYECTO --template ORG/REPO_PLANTILLA --private --clone
cd NUEVO_PROYECTO
```

**Copia local con degit**

```sh
npx degit ORG/REPO_PLANTILLA NUEVO_PROYECTO
cd NUEVO_PROYECTO
git init
```

## Activar los hooks desde Bash

```sh
chmod +x scripts/verify.sh scripts/security-scan.sh .githooks/pre-commit
git config core.hooksPath .githooks
```

Si Git ignora los permisos, prepara esos archivos con `git add --chmod=+x scripts/verify.sh scripts/security-scan.sh .githooks/pre-commit`.

## Configurar el proyecto

1. Completa [producto](docs/PRODUCT.md), [arquitectura y comandos](docs/ARCHITECTURE.md) y el [runbook](docs/runbook.md).
2. Ordena los [cortes](docs/specs/index.md) y elige el [flujo según el riesgo](AGENTS.md#cómo-elegir-el-flujo).
3. Consulta la [lista de producción](docs/produccion.md) al publicar.
