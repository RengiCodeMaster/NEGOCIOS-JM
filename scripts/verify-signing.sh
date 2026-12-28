#!/usr/bin/env bash
set +x
set -euo pipefail
trap 'echo "Error en la comprobación de firma, línea $LINENO." >&2' ERR
umask 077
: "${ANDROID_KEYSTORE_BASE64:?}" "${ANDROID_KEYSTORE_PASSWORD:?}" "${ANDROID_KEY_ALIAS:?}"
: "${ANDROID_KEY_PASSWORD:?}" "${ANDROID_CERT_SHA256:?}" "${ANDROID_HOME:?}" "${RUNNER_TEMP:?}"
[[ "$ANDROID_CERT_SHA256" =~ ^[0-9a-f]{64}$ ]] || exit 1
[[ "$ANDROID_KEY_PASSWORD" == "$ANDROID_KEYSTORE_PASSWORD" ]] || exit 1
case "${1:-production}" in
  production) [[ "$ANDROID_KEY_ALIAS" == negocios-jm ]] || exit 1 ;;
  test) [[ "$ANDROID_KEY_ALIAS" == jm-test ]] || exit 1 ;;
  *) exit 2 ;;
esac

input=unsigned.apk
name=Negocios-JM-v1.0.0.apk
work=$(mktemp -d "$RUNNER_TEMP/sign.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
tools=$(find "$ANDROID_HOME/build-tools" -mindepth 1 -maxdepth 1 -type d | sort -V | tail -1)
signer="$tools/apksigner"
[[ -s "$input" && -x "$signer" && ! -e dist ]] || exit 1
if "$signer" verify "$input" >/dev/null 2>&1; then
  echo 'La entrada ya está firmada.' >&2
  exit 1
fi
check_manifest() {
  "$tools/aapt" dump badging "$1" > "$work/manifest"
  grep -q "^package: name='com\.jmsolutions\.negocios_jm' versionCode='2' versionName='1\.0\.0'" "$work/manifest" || {
    echo 'Paquete o versión incorrectos.' >&2
    exit 1
  }
  if grep -q '^application-debuggable' "$work/manifest"; then exit 1; fi
}
echo 'Comprobando paquete y versión del APK sin firmar'
check_manifest "$input"
printf %s "$ANDROID_KEYSTORE_BASE64" | base64 --decode > "$work/sign.p12"
unset ANDROID_KEYSTORE_BASE64
actual=$(keytool -exportcert -storetype PKCS12 -keystore "$work/sign.p12" \
  -alias "$ANDROID_KEY_ALIAS" -storepass:env ANDROID_KEYSTORE_PASSWORD | sha256sum | cut -d' ' -f1)
[[ "$actual" == "$ANDROID_CERT_SHA256" ]] || { echo 'Certificado inesperado.' >&2; exit 1; }
echo 'Certificado del almacén correcto. Alineando y firmando.'
"$tools/zipalign" -P 16 -f 4 "$input" "$work/aligned.apk"
"$signer" sign --ks "$work/sign.p12" --ks-type PKCS12 --ks-key-alias "$ANDROID_KEY_ALIAS" \
  --ks-pass env:ANDROID_KEYSTORE_PASSWORD --key-pass env:ANDROID_KEY_PASSWORD \
  --out "$work/$name" "$work/aligned.apk"
unset ANDROID_KEYSTORE_PASSWORD ANDROID_KEY_PASSWORD
echo 'Verificando el APK y la identidad de su firmante'
"$signer" verify --verbose --print-certs "$work/$name"
"$signer" verify --print-certs-pem "$work/$name" > "$work/verification"
[[ $(grep -c 'BEGIN CERTIFICATE' "$work/verification") == 1 ]] || {
  echo 'Se requiere exactamente un certificado de firma.' >&2
  exit 1
}
signed=$(openssl x509 -in "$work/verification" -outform DER | sha256sum | cut -d' ' -f1)
[[ "$signed" == "$ANDROID_CERT_SHA256" ]] || { echo 'El firmante no coincide.' >&2; exit 1; }
"$tools/zipalign" -c -P 16 4 "$work/$name"
check_manifest "$work/$name"
mkdir dist
mv "$work/$name" dist/
(cd dist && sha256sum "$name" > "$name.sha256" && sha256sum -c "$name.sha256")
