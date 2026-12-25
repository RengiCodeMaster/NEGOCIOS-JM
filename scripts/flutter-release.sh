#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."

flutter test test/integration
if [[ -d integration_test ]]; then
  flutter test integration_test
fi
