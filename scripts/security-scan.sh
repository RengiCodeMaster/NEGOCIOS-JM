#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."

# Opcional. Sustituye solo la auditoría de dependencias, por ejemplo (make audit).
project_audit=()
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

# Detección de secretos
printf '\n== Secretos ==\n'
if git rev-parse --verify HEAD >/dev/null 2>&1; then
  run_scan gitleaks git --redact .
else
  run_scan gitleaks dir --redact .
fi

# Análisis estático
printf '\n== SAST ==\n'
run_scan semgrep scan --config "${SEMGREP_CONFIG:-p/default}" --error --metrics=off .

# Auditoría de dependencias
printf '\n== Dependencias ==\n'
if (( ${#project_audit[@]} )); then
  run_scan "${project_audit[@]}"
  exit "$failed"
fi

if [[ -f package.json ]]; then
  if [[ -f package-lock.json || -f npm-shrinkwrap.json ]]; then
    run_scan npm audit --package-lock-only
  else
    printf 'Error: npm audit requiere package-lock.json o npm-shrinkwrap.json. Para otro gestor adapta la auditoría.\n' >&2
    failed=1
  fi
fi

if [[ -f pyproject.toml || -f requirements.txt ]]; then
  if [[ -f pylock.toml && -f pyproject.toml ]]; then
    run_scan pip-audit --locked .
  elif [[ -f requirements.txt ]]; then
    run_scan pip-audit -r requirements.txt
  else
    run_scan pip-audit .
  fi
fi

if [[ ! -f package.json && ! -f pyproject.toml && ! -f requirements.txt ]]; then
  if [[ -d src || -d app || -d apps ]]; then
    printf 'Error: configura project_audit en scripts/security-scan.sh para este stack.\n' >&2
    failed=1
  else
    printf 'Sin manifiesto de Node.js o Python. Para otro stack define project_audit en scripts/security-scan.sh.\n'
  fi
fi

exit "$failed"
