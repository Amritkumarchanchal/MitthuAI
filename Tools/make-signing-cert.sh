#!/bin/bash
# Make a code-signing certificate for MitthuAI, once, on this Mac only.
#
# Why: macOS ties Accessibility (and other privacy) permissions to an app's
# signature. An ad-hoc signed build is identified by a hash of its exact bytes,
# so every rebuild looks like a new app and the permission is lost. Signed with
# this certificate every time, the app keeps the same identity and macOS keeps
# the permission. build.sh uses it automatically once it exists.
#
# What it does: creates a self-signed certificate named "MitthuAI Local
# Signing" (valid 10 years, usable only for code signing) and puts it with its
# private key in your login keychain, allowing /usr/bin/codesign to use it.
# Nothing leaves this Mac and no system trust settings are changed.
#
# Undo: Keychain Access → login → My Certificates → delete
# "MitthuAI Local Signing". Builds then go back to ad-hoc signing.
set -euo pipefail

NAME="${MITTHUAI_SIGN_IDENTITY:-MitthuAI Local Signing}"
KEYCHAIN="${MITTHUAI_KEYCHAIN:-${HOME}/Library/Keychains/login.keychain-db}"

if security find-identity -p codesigning "$KEYCHAIN" 2>/dev/null | grep -q "\"${NAME}\""; then
    echo "✓ \"${NAME}\" already exists — nothing to do."
    exit 0
fi

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

cat > "${WORK}/cert.cnf" <<EOF
[req]
distinguished_name = dn
x509_extensions = ext
prompt = no
[dn]
CN = ${NAME}
[ext]
basicConstraints = critical, CA:false
keyUsage = critical, digitalSignature
extendedKeyUsage = critical, codeSigning
EOF

# The system's LibreSSL writes a PKCS#12 that `security import` reads.
/usr/bin/openssl req -x509 -newkey rsa:2048 -nodes -days 3650 \
    -config "${WORK}/cert.cnf" \
    -keyout "${WORK}/key.pem" -out "${WORK}/cert.pem" 2>/dev/null
PASS="$(/usr/bin/openssl rand -hex 16)"
/usr/bin/openssl pkcs12 -export -inkey "${WORK}/key.pem" -in "${WORK}/cert.pem" \
    -name "${NAME}" -passout "pass:${PASS}" -out "${WORK}/id.p12" 2>/dev/null

security import "${WORK}/id.p12" -k "$KEYCHAIN" -P "$PASS" -T /usr/bin/codesign >/dev/null
echo "✓ Created \"${NAME}\" in ${KEYCHAIN##*/}."
echo "  Next: ./build.sh — then allow Accessibility one last time; later rebuilds keep it."
