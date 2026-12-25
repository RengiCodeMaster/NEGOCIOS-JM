#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."

if [[ ! -f pubspec.yaml ]]; then
  printf 'Sin pubspec.yaml; omitiendo auditoría pub.\n'
  exit 0
fi

if [[ ! -f pubspec.lock ]]; then
  printf 'Error: falta pubspec.lock para auditar dependencias reproducibles.\n' >&2
  exit 1
fi

dart pub outdated --no-transitive
