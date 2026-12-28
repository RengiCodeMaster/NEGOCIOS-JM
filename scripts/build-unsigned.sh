#!/usr/bin/env bash
set -euo pipefail
grep -Fx 'version: 1.0.0+2' pubspec.yaml
grep -F 'signingConfig = null' android/app/build.gradle.kts
flutter build apk --release
cp build/app/outputs/flutter-apk/app-release.apk unsigned.apk
sha256sum unsigned.apk
