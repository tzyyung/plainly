#!/bin/bash
#
# Create a self-signed code-signing certificate and import it into the login
# keychain so build.sh can produce a stably-signed .app. A stable identity
# matters because TCC permission grants (Accessibility, Automation, etc.)
# are bound to the signing identity — with ad-hoc signing, TCC falls back
# to cdhash and loses your grants on every rebuild.
#
# Run this ONCE. After that, build.sh picks up the cert automatically.

set -e

CERT_NAME="Plainly Self-Signed"
KEYCHAIN="$HOME/Library/Keychains/login.keychain-db"

echo "=== Setting up self-signed code-signing cert: $CERT_NAME ==="

# Self-signed certs are not "valid for codesigning" per the PKI policy, so
# `find-identity -p codesigning` won't list them. Check for the cert by
# name + do a trial signature instead.
if security find-certificate -c "$CERT_NAME" "$KEYCHAIN" >/dev/null 2>&1; then
    probe="$(mktemp)"
    if codesign -s "$CERT_NAME" "$probe" >/dev/null 2>&1; then
        echo "✅ Identity already exists and codesign can use it."
        rm -f "$probe"
        exit 0
    fi
    rm -f "$probe"
    echo "⚠️  Cert present but codesign cannot use it. Re-importing."
fi

WORK_DIR="$(mktemp -d)"
trap "rm -rf $WORK_DIR" EXIT
cd "$WORK_DIR"

# 1. Generate a 2048-bit RSA key + self-signed X.509 cert with the
#    codeSigning extended key usage (required for codesign to pick it up).
openssl req -new -x509 -newkey rsa:2048 -nodes \
    -keyout key.pem -out cert.pem -days 3650 \
    -subj "/CN=$CERT_NAME" \
    -addext "keyUsage=critical,digitalSignature" \
    -addext "extendedKeyUsage=critical,codeSigning" \
    -addext "basicConstraints=critical,CA:false" \
    2>/dev/null

# 2. Wrap into a PKCS#12 bundle (keychain import format).
#    -legacy + -macalg sha1 are REQUIRED on OpenSSL 3.x so Apple's
#    Security framework can still verify the MAC; without them the
#    import fails with "MAC verification failed".
#    An empty password also fails on OpenSSL 3.6+, so we use a throw-away.
P12_PASS="plainly-transient"
openssl pkcs12 -export -out cert.p12 \
    -inkey key.pem -in cert.pem \
    -name "$CERT_NAME" \
    -passout "pass:$P12_PASS" \
    -legacy -macalg sha1

# 3. Import into the login keychain, whitelisting /usr/bin/codesign so it
#    can use the private key without a password prompt on every build.
security import cert.p12 -k "$KEYCHAIN" \
    -T /usr/bin/codesign -P "$P12_PASS"

# 4. Allow codesign to use the newly-imported key without UI.
security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "" "$KEYCHAIN" \
    >/dev/null 2>&1 || true

# 5. Sanity-check that codesign can actually use the identity.
probe="$(mktemp)"
if codesign -s "$CERT_NAME" "$probe" 2>&1; then
    echo ""
    echo "✅ Identity imported and codesign verified."
    codesign -dvv "$probe" 2>&1 | grep -E "Authority|Identifier" || true
    rm -f "$probe"
else
    rm -f "$probe"
    echo "⚠️  codesign could not use the identity. Open Keychain Access,"
    echo "   find '$CERT_NAME' under 'My Certificates', and ensure its"
    echo "   private key trust is set to Always Allow for codesign."
    exit 1
fi

echo ""
echo "Next: run ./build.sh — it will detect and use this identity."
