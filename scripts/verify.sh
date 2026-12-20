#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."

fail() {
  printf 'Error: %s\n' "$1" >&2
  exit 1
}

release=false
if [[ $# == 1 && $1 == --release ]]; then
  release=true
elif [[ $# != 0 ]]; then
  fail 'Uso: bash scripts/verify.sh [--release]'
fi

# También se comprueba la plantilla antes de que exista una app.
for file in scripts/verify.sh scripts/security-scan.sh .githooks/pre-commit; do
  bash -n "$file"
done
[[ -s AGENTS.md && $(awk 'END {print NR}' AGENTS.md) -lt 80 ]] || fail 'AGENTS.md debe tener de 1 a 79 líneas.'
while IFS='()' read -r _ path _; do
  [[ $path == *://* || -f ${path%%#*} ]] || fail "Enlace roto en AGENTS.md: $path"
done < <(grep -oE '\]\([^)]+\)' AGENTS.md)

if [[ ! -f package.json && ! -f pyproject.toml && ! -f requirements.txt ]]; then
  if $release || [[ -d src || -d app || -d apps ]]; then
    fail 'Falta configurar la verificación de la app. Adapta scripts/verify.sh al stack.'
  fi
  printf 'Plantilla validada. No se ejecutaron pruebas de aplicación.\n'
  exit 0
fi

if [[ -f package.json ]]; then
  tasks=(typecheck lint test:unit)
  if $release; then
    tasks+=(build test:e2e)
  fi
  node -e '
    const scripts = require("./package.json").scripts || {};
    const missing = process.argv.slice(1).filter(key =>
      typeof scripts[key] !== "string" || !scripts[key].trim());
    if (missing.length) {
      console.error("Faltan scripts en package.json: " + missing.join(", "));
      process.exit(1);
    }
  ' "${tasks[@]}"
  for task in "${tasks[@]}"; do
    npm run "$task"
  done
  if $release; then
    npm run test:integration --if-present
  fi
fi

if [[ -f pyproject.toml || -f requirements.txt ]]; then
  python -m mypy .
  python -m ruff check .
  python -m pytest -q tests/unit
  if $release; then
    if [[ -d tests/integration ]]; then
      python -m pytest -q tests/integration
    fi
    python -m pytest -q tests/e2e
  fi
fi
