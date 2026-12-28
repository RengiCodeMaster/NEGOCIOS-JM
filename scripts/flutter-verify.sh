#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."

if ! command -v flutter >/dev/null 2>&1; then
  if [[ ${CI:-false} == true ]]; then
    printf 'Error: Flutter es obligatorio en CI.\n' >&2
    exit 1
  fi
  printf 'AVISO: Flutter no instalado en local; analyze/test se ejecutarán en GitHub Actions.\n' >&2
  exit 0
fi

flutter analyze --no-fatal-infos
flutter test --reporter expanded test/unit test/integration
if [[ -d test/widget ]]; then
  flutter test --reporter expanded test/widget
fi
