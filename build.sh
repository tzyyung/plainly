#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

APP_NAME="Plainly"
BUILD_DIR="$SCRIPT_DIR/build"
APP_BUNDLE="$BUILD_DIR/$APP_NAME.app"

echo "=== Building $APP_NAME ==="

# 1. SPM release build
swift build -c release

# 2. Recreate .app bundle skeleton
rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS"
mkdir -p "$APP_BUNDLE/Contents/Resources"

# 3. Copy Info.plist
cp "$SCRIPT_DIR/Resources/Info.plist" "$APP_BUNDLE/Contents/Info.plist"

# 4. Copy icon if present
if [ -f "$SCRIPT_DIR/Resources/AppIcon.icns" ]; then
    cp "$SCRIPT_DIR/Resources/AppIcon.icns" "$APP_BUNDLE/Contents/Resources/"
fi

# 5. PkgInfo
echo -n "APPL????" > "$APP_BUNDLE/Contents/PkgInfo"

# 6. Move the binary into the bundle
BIN_PATH="$(swift build -c release --show-bin-path)/$APP_NAME"
if [ ! -f "$BIN_PATH" ]; then
    echo "ERROR: binary not found at $BIN_PATH"
    exit 1
fi
cp "$BIN_PATH" "$APP_BUNDLE/Contents/MacOS/$APP_NAME"

# 7. Codesign with a stable identity if available, so TCC grants
#    (Accessibility / Automation) survive rebuilds. Run ./setup-cert.sh
#    once to create the self-signed identity. Falls back to ad-hoc if
#    the cert isn't present.
SIGN_IDENTITY="Plainly Self-Signed"
if security find-certificate -c "$SIGN_IDENTITY" >/dev/null 2>&1 && \
   codesign -s "$SIGN_IDENTITY" --dryrun "$APP_BUNDLE/Contents/MacOS/$APP_NAME" >/dev/null 2>&1; then
    echo "Signing with stable identity: $SIGN_IDENTITY"
    SIGN_ARG="$SIGN_IDENTITY"
else
    echo "Stable identity not found — falling back to ad-hoc. Run ./setup-cert.sh to fix."
    SIGN_ARG="-"
fi

codesign -s "$SIGN_ARG" \
    --entitlements "$SCRIPT_DIR/Resources/Plainly.entitlements" \
    --force \
    --deep \
    "$APP_BUNDLE"

echo ""
echo "✅ Built: $APP_BUNDLE"
echo ""
echo "Next: open \"$APP_BUNDLE\"  (or ./install.sh to install to /Applications)"
