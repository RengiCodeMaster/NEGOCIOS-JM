#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."

java -version
flutter --version

# Reintenta una vez ante errores transitorios de descarga de Gradle/Maven en CI.
if ! flutter build apk --debug; then
  printf 'AVISO: primer intento de assembleDebug falló; reintentando...\n' >&2
  flutter build apk --debug
fi
