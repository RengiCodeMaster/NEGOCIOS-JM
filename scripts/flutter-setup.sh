#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."

if [[ ! -d android ]]; then
  scaffold_dir="$(mktemp -d)"
  trap 'rm -rf "$scaffold_dir"' EXIT
  flutter create --platforms=android --org=com.jmsolutions --project-name=negocios_jm "$scaffold_dir" >/dev/null
  cp -r "$scaffold_dir/android" ./android
  # Flutter crea release con la clave de debug. La firma se aplica en
  # un trabajo independiente, después de validar el APK sin firmar.
  python3 - <<'PY'
from pathlib import Path
gradle = Path("android/app/build.gradle.kts")
source = gradle.read_text(encoding="utf-8")
debug = 'signingConfig = signingConfigs.getByName("debug")'
if source.count(debug) != 1:
    raise SystemExit("Revisar plantilla Android: no se pudo aislar la firma de release")
gradle.write_text(source.replace(debug, "signingConfig = null"), encoding="utf-8")
PY
fi

# Instala iconos de lanzador (legacy + adaptive Android 8+) y nombre visible del APK.
if [[ -d assets/icons/android/res && -d android/app/src/main/res ]]; then
  cp -rf assets/icons/android/res/. android/app/src/main/res/
fi

manifest="android/app/src/main/AndroidManifest.xml"
if [[ -f "$manifest" ]]; then
  python3 -c '
from pathlib import Path
p = Path("android/app/src/main/AndroidManifest.xml")
txt = p.read_text(encoding="utf-8")
txt = txt.replace("android:label=\"negocios_jm\"", "android:label=\"Negocios JM\"")
p.write_text(txt, encoding="utf-8")
'
fi

flutter pub get
dart run build_runner build
