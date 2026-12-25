#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."

if [[ ! -d android ]]; then
  scaffold_dir="$(mktemp -d)"
  trap 'rm -rf "$scaffold_dir"' EXIT
  flutter create --platforms=android --org=com.jmsolutions --project-name=negocios_jm "$scaffold_dir" >/dev/null
  cp -r "$scaffold_dir/android" ./android
fi

flutter pub get
dart run build_runner build --delete-conflicting-outputs
