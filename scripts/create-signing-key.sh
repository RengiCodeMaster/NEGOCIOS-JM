#!/usr/bin/env bash
set +x
set -euo pipefail
umask 077

# En producción se ejecuta una sola vez desde una terminal privada en la nube.
# En pruebas se genera una identidad efímera sin acceso a GitHub Secrets.
mode=${1:-enroll}
repo=RengiCodeMaster/NEGOCIOS-JM
alias=negocios-jm
case "$mode" in
  enroll|manual)
    [[ -t 0 && ${CODESPACES:-} == true ]] || { echo 'Usa una terminal privada de Codespaces.' >&2; exit 1; }
    directory="$HOME/negocios-jm-firma"
    if [[ "$mode" == enroll ]]; then
      names=$(gh secret list --repo "$repo" --env produccion --json name --jq '.[].name')
      variables=$(gh variable list --repo "$repo" --env produccion --json name --jq '.[].name')
      if grep -q '^ANDROID_' <<<"$names" || grep -q '^ANDROID_CERT_SHA256$' <<<"$variables"; then
        echo 'Ya hay configuración de firma. No se sustituirá.' >&2
        exit 1
      fi
    else
      echo 'Solo para la primera firma. Comprueba que no hay firma anterior ni secretos de Android.'
      read -rp 'Escribe CREAR para confirmar: ' answer
      [[ "$answer" == CREAR ]] || exit 1
    fi
    read -rsp 'Contraseña única del respaldo (mínimo 24 caracteres aleatorios): ' ANDROID_KEYSTORE_PASSWORD
    echo
    read -rsp 'Repite la contraseña: ' repeat
    echo
    [[ "$repeat" == "$ANDROID_KEYSTORE_PASSWORD" && ${#repeat} -ge 24 ]] || exit 1
    unset repeat
    export ANDROID_KEYSTORE_PASSWORD
    ;;
  test)
    directory="${RUNNER_TEMP:?}/jm-test-signing"
    : "${ANDROID_KEYSTORE_PASSWORD:?}"
    alias=jm-test
    ;;
  *) exit 2 ;;
esac

# mkdir sin -p evita sobrescribir incluso una inicialización incompleta.
mkdir -m 700 "$directory"
store="$directory/negocios-jm.p12"
keytool -genkeypair -storetype PKCS12 -keystore "$store" -alias "$alias" \
  -storepass:env ANDROID_KEYSTORE_PASSWORD -keypass:env ANDROID_KEYSTORE_PASSWORD \
  -keyalg RSA -keysize 3072 -validity 10950 -dname "CN=$alias, O=JM Solutions" -noprompt
fingerprint() {
  keytool -exportcert -keystore "$1" -alias "$alias" -storetype PKCS12 \
    -storepass:env ANDROID_KEYSTORE_PASSWORD | sha256sum | cut -d' ' -f1
}
cert=$(fingerprint "$store")
echo "Certificado SHA-256: $cert"
[[ "$mode" != test ]] || exit 0
if [[ "$mode" == manual ]]; then
  # Este archivo codifica el PKCS12 cifrado y se guarda fuera del repositorio.
  base64 -w0 "$store" > "$directory/ANDROID_KEYSTORE_BASE64.txt"
  printf '%s\n' "$cert" > "$directory/ANDROID_CERT_SHA256.txt"
  echo "En Archivo → Abrir carpeta, elige $directory en otra ventana."
fi
echo "Descarga el archivo cifrado $store desde Codespaces."
echo "Guarda la contraseña por separado. Vuelve a cargar la copia en $directory/copia.p12."
read -rp 'Pulsa Intro para verificar la copia y registrar la firma. ' _
cmp -s "$store" "$directory/copia.p12" && [[ $(fingerprint "$directory/copia.p12") == "$cert" ]] || {
  echo 'La copia no coincide. No se registraron secretos.' >&2
  exit 1
}
if [[ "$mode" == manual ]]; then
  unset ANDROID_KEYSTORE_PASSWORD
  echo 'Copia verificada. Registra los cuatro secretos y la huella en el entorno produccion según docs/runbook.md.'
  exit 0
fi
# No escribir contraseñas en argumentos de procesos, archivos de texto ni registros.
target=(--repo "$repo" --env produccion)
names=$(gh secret list "${target[@]}" --json name --jq '.[].name')
variables=$(gh variable list "${target[@]}" --json name --jq '.[].name')
if grep -q '^ANDROID_' <<<"$names" || grep -q '^ANDROID_CERT_SHA256$' <<<"$variables"; then
  echo 'La configuración cambió. Registro cancelado.' >&2
  exit 1
fi
gh variable set ANDROID_CERT_SHA256 "${target[@]}" --body "$cert"
base64 -w0 "$store" | gh secret set ANDROID_KEYSTORE_BASE64 "${target[@]}"
printf %s "$alias" | gh secret set ANDROID_KEY_ALIAS "${target[@]}"
for name in ANDROID_KEYSTORE_PASSWORD ANDROID_KEY_PASSWORD; do
  printf %s "$ANDROID_KEYSTORE_PASSWORD" | gh secret set "$name" "${target[@]}"
done
unset ANDROID_KEYSTORE_PASSWORD
echo 'Firma registrada. Conserva la copia cifrada y elimina el Codespace temporal.'
