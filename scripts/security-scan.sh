#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."

failed=0

run_scan() {
  local status
  if "$@"; then
    return 0
  else
    status=$?
    printf 'Error: %s terminó con código %s.\n' "$1" "$status" >&2
    failed=1
  fi
}

available() {
  if command -v "$1" >/dev/null 2>&1; then
    return 0
  fi
  printf 'Aviso: %s no está instalado. Se omite %s.\n' "$1" "$2" >&2
  return 1
}

# Detección de secretos
printf '\n== Secretos ==\n'
if available gitleaks 'la detección de secretos'; then
  if git rev-parse --verify HEAD >/dev/null 2>&1; then
    run_scan gitleaks git --redact .
  else
    run_scan gitleaks dir --redact .
  fi
fi

# Análisis estático
printf '\n== SAST ==\n'
if available semgrep 'el análisis estático'; then
  run_scan semgrep scan --config "${SEMGREP_CONFIG:-p/default}" --error --metrics=off .
fi

# Auditoría de dependencias
printf '\n== Dependencias ==\n'
if [[ -f package.json ]] && available npm 'la auditoría de Node.js'; then
  if [[ -f package-lock.json || -f npm-shrinkwrap.json ]]; then
    run_scan npm audit --package-lock-only
  else
    printf 'Aviso: npm audit requiere package-lock.json o npm-shrinkwrap.json. Configura el auditor de tu gestor de paquetes en docs/ARCHITECTURE.md.\n' >&2
  fi
fi

if [[ -f pyproject.toml || -f requirements.txt ]] && available pip-audit 'la auditoría de Python'; then
  if [[ -f pylock.toml && -f pyproject.toml ]]; then
    run_scan pip-audit --locked .
  elif [[ -f requirements.txt ]]; then
    run_scan pip-audit -r requirements.txt
  else
    run_scan pip-audit .
  fi
fi

if [[ ! -f package.json && ! -f pyproject.toml && ! -f requirements.txt ]]; then
  printf 'Sin manifiesto de Node.js o Python. Registra el auditor del stack en docs/ARCHITECTURE.md y conéctalo en este bloque.\n'
fi

exit "$failed"
