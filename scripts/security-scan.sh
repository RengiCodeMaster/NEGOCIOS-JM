#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."

# Opcional. Sustituye solo la auditoría de dependencias, por ejemplo (make audit).
project_audit=(bash scripts/audit_pub.sh)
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
fi
# El historial no incluye cambios locales ni archivos nuevos.
run_scan gitleaks dir --redact .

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

source scripts/project-files.sh
# También en proyectos mixtos, npm y pip-audit no cubren otros gestores.
uncovered=$(first_project_file \( -name go.mod -o -name Cargo.toml -o -name composer.json \
  -o -name Gemfile -o -name pom.xml -o -name 'build.gradle*' -o -name build.sbt -o -name '*.csproj' \))
if [[ -z $uncovered ]]; then
  if [[ ! -f package.json && ! -f pyproject.toml && ! -f requirements.txt ]]; then
    uncovered=$(first_source)
    [[ -n $uncovered ]] || printf 'Plantilla sin código de aplicación ni manifiestos detectados.\n'
  else
    # Un manifiesto de raíz no acredita cobertura de fuentes de otro stack.
    sources=(-name '*.zig' -o -name '*.scala' -o -name '*.go' -o -name '*.rs' -o -name '*.java'
             -o -name '*.kt' -o -name '*.cs' -o -name '*.php' -o -name '*.rb' -o -name '*.swift'
             -o -name '*.dart' -o -name '*.c' -o -name '*.cpp')
    if [[ ! -f package.json ]]; then
      sources+=(-o -name '*.[jt]s' -o -name '*.[jt]sx' -o -name '*.[cm][jt]s' -o -name '*.vue' -o -name '*.svelte')
    fi
    if [[ ! -f pyproject.toml && ! -f requirements.txt ]]; then
      sources+=(-o -name '*.py')
    fi
    uncovered=$(first_source \( "${sources[@]}" \))
  fi
fi
if [[ -n $uncovered ]]; then
  printf 'Error: %s sin auditor de dependencias. Configura project_audit en scripts/security-scan.sh para todo el proyecto.\n' "$uncovered" >&2
  failed=1
fi

exit "$failed"
