#!/usr/bin/env bash
set +x
set -euo pipefail
umask 077
scratch=$(mktemp -d "${RUNNER_TEMP:?}/jm-smoke.XXXXXXXX")
trap 'rm -rf -- "$scratch"' EXIT
export RUNNER_TEMP="$scratch"
scripts="$PWD/scripts"
cp unsigned.apk "$scratch/"
cd "$scratch"
ANDROID_KEYSTORE_PASSWORD=$(openssl rand -hex 32)
export ANDROID_KEYSTORE_PASSWORD
export ANDROID_KEY_PASSWORD="$ANDROID_KEYSTORE_PASSWORD" ANDROID_KEY_ALIAS=jm-test
bash "$scripts/create-signing-key.sh" test
store=jm-test-signing/negocios-jm.p12
ANDROID_KEYSTORE_BASE64=$(base64 -w0 "$store")
ANDROID_CERT_SHA256=$(keytool -exportcert -keystore "$store" -alias jm-test \
  -storepass:env ANDROID_KEYSTORE_PASSWORD | sha256sum | cut -d' ' -f1)
export ANDROID_KEYSTORE_BASE64 ANDROID_CERT_SHA256
reject() {
  if "$@" >/dev/null 2>&1 || [[ -e dist ]]; then
    echo 'Una prueba negativa permitió la entrega.' >&2
    exit 1
  fi
  echo "Rechazo esperado comprobado en la línea ${BASH_LINENO[0]}."
}
reject bash "$scripts/create-signing-key.sh" test
reject bash "$scripts/verify-signing.sh"
reject env -u ANDROID_KEYSTORE_BASE64 bash "$scripts/verify-signing.sh" test
ANDROID_KEYSTORE_PASSWORD=invalid ANDROID_KEY_PASSWORD=invalid reject bash "$scripts/verify-signing.sh" test
ANDROID_CERT_SHA256=$(printf '%064d' 0) reject bash "$scripts/verify-signing.sh" test
ANDROID_KEYSTORE_BASE64=invalid reject bash "$scripts/verify-signing.sh" test
# La misma entrada debe fallar si se exige otro código de versión.
sed "s/versionCode='2'/versionCode='999'/" "$scripts/verify-signing.sh" > wrong-version.sh
reject bash wrong-version.sh test
bash "$scripts/verify-signing.sh" test
echo 'Firma de ensayo y comprobaciones negativas correctas. Se descarta el APK.'
