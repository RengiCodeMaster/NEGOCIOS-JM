#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."

npm_tasks=''
if [[ -f package.json ]]; then
  if ! command -v node >/dev/null 2>&1 || ! command -v npm >/dev/null 2>&1; then
    printf 'Error: instala Node.js y npm según docs/ARCHITECTURE.md.\n' >&2
    exit 1
  fi
  npm_tasks=$(node -p '
    const scripts = require("./package.json").scripts || {};
    ["typecheck", "lint", "test:unit"]
      .filter((name) => typeof scripts[name] === "string" && scripts[name].trim())
      .join(" ")
  ')
fi

run_check() {
  local label=$1 npm_task=$2 python_hint=$3
  printf '\n== %s ==\n' "$label"
  if [[ " $npm_tasks " == *" $npm_task "* ]]; then
    npm run "$npm_task"
  else
    printf 'Sin configurar: registra el comando de %s en docs/ARCHITECTURE.md (Comandos de verificación) y conéctalo en este bloque.\n' "$label"
    if [[ -f package.json ]]; then
      printf 'Node.js: puedes definir el script "%s" en package.json.\n' "$npm_task"
    fi
  fi
  if [[ -f pyproject.toml ]]; then
    printf 'Python (sugerencia): %s\n' "$python_hint"
  fi
}

# Typecheck
run_check 'Typecheck' 'typecheck' 'configura mypy y ejecuta mypy sobre los módulos del proyecto.'

# Lint/Arquitectura
run_check 'Lint/Arquitectura' 'lint' 'usa ruff check . e incorpora las reglas de dependencias del proyecto.'

# Tests unitarios rápidos
run_check 'Tests unitarios rápidos' 'test:unit' 'usa pytest -q tests/unit.'
