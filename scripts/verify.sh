#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."

fail() {
  printf 'Error: %s\n' "$1" >&2
  exit 1
}

# Opcional. Usa listas de argumentos, por ejemplo project_verify=(make check).
project_verify=(bash scripts/flutter-verify.sh)
project_release=(bash scripts/flutter-release.sh)
project_setup=(bash scripts/flutter-setup.sh)
project_build=(bash scripts/flutter-build.sh)

# En cada proyecto, tras aprobar su arquitectura, configura ambos comandos.
project_layers=(python3 scripts/check_layers.py)
project_placement=(python3 scripts/check_placement.py)

mode=${1:-}
if (( $# > 1 )) || [[ -n $mode && $mode != --release && $mode != --ci ]]; then
  fail 'Uso: bash scripts/verify.sh [--release | --ci]'
fi

# También se comprueba la plantilla antes de que exista una app.
for file in scripts/verify.sh scripts/security-scan.sh scripts/project-files.sh .githooks/pre-commit; do
  bash -n "$file"
done
[[ -s AGENTS.md && $(awk 'END {print NR}' AGENTS.md) -le 80 ]] || fail 'AGENTS.md debe tener de 1 a 80 líneas.'
while IFS='()' read -r _ path _; do
  [[ $path == *://* || -f ${path%%#*} ]] || fail "Enlace roto en AGENTS.md: $path"
done < <(grep -oE '\]\([^)]+\)' AGENTS.md)

# El consentimiento se comprueba en el chat. Aquí se validan plantillas, cortes y QA.
python3 scripts/verify_cuts.py "$mode"

# Ante archivos desconocidos exige controles, sin asumir rutas ni lenguajes de la app.
source scripts/project-files.sh
source_file=$(first_source)
if [[ -n $source_file ]] || (( ${#project_layers[@]} + ${#project_placement[@]} )); then
  (( ${#project_layers[@]} )) || fail 'Falta project_layers para comprobar dependencias entre capas.'
  (( ${#project_placement[@]} )) || fail 'Falta project_placement para comprobar ubicación y responsabilidades.'
fi

check_architecture() {
  if (( ${#project_layers[@]} )); then
    "${project_layers[@]}" || fail 'Falló el control de dependencias entre capas.'
    "${project_placement[@]}" || fail 'Falló el control de ubicación y responsabilidades.'
  fi
}

# El hook, la CI y la versión comparten la verificación del proyecto.
if (( ${#project_verify[@]} )); then
  # En Actions la entrega parte del checkout limpio ya verificado arriba.
  if [[ $mode == --ci || ($mode == --release && ${GITHUB_ACTIONS:-} == true) ]] && (( ${#project_setup[@]} )); then
    "${project_setup[@]}"
  fi
  check_architecture
  "${project_verify[@]}"
  if [[ -n $mode ]] && (( ${#project_build[@]} )); then
    "${project_build[@]}"
  fi
  if [[ $mode == --release ]]; then
    (( ${#project_release[@]} )) || fail 'Configura project_release en scripts/verify.sh.'
    "${project_release[@]}"
  fi
  exit 0
fi

if (( ${#project_release[@]} + ${#project_setup[@]} + ${#project_build[@]} )); then
  fail 'Falta project_verify para activar los comandos personalizados.'
fi

if [[ ! -f package.json && ! -f pyproject.toml && ! -f requirements.txt ]]; then
  if [[ $mode == --release || -n $source_file ]]; then
    fail 'Falta configurar la verificación de la app. Adapta scripts/verify.sh al stack.'
  fi
  check_architecture
  printf 'Plantilla validada. No se ejecutaron pruebas de aplicación.\n'
  exit 0
fi

if [[ $mode == --ci ]]; then
  if [[ -f package.json ]]; then
    npm ci
  fi
  if [[ -f pyproject.toml || -f requirements.txt ]]; then
    python3 -m venv "${RUNNER_TEMP:?Falta RUNNER_TEMP}/verify"
    source "$RUNNER_TEMP/verify/bin/activate"
    if [[ -f requirements.txt ]]; then
      python -m pip install -r requirements.txt
    else
      python -m pip install .
    fi
    python -m pip install mypy ruff pytest
  fi
fi

check_architecture
if [[ -f package.json ]]; then
  tasks=(typecheck lint test:unit)
  if [[ -n $mode ]]; then
    tasks+=(build)
  fi
  if [[ $mode == --release ]]; then
    tasks+=(test:e2e)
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
  if [[ $mode == --release ]]; then
    npm run test:integration --if-present
  fi
fi

if [[ -f pyproject.toml || -f requirements.txt ]]; then
  python -m mypy .
  python -m ruff check .
  python -m pytest -q tests/unit
  if [[ $mode == --release ]]; then
    if [[ -d tests/integration ]]; then
      python -m pytest -q tests/integration
    fi
    python -m pytest -q tests/e2e
  fi
fi
