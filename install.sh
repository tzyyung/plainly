#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_NAME="Plainly"
APP_BUNDLE="$SCRIPT_DIR/build/$APP_NAME.app"
INSTALL_DIR="/Applications"

if [ ! -d "$APP_BUNDLE" ]; then
    echo "ERROR: $APP_BUNDLE not found. Run ./build.sh first."
    exit 1
fi

# Kill running instance
killall "$APP_NAME" 2>/dev/null || true
sleep 0.3

# Remove old install
if [ -d "$INSTALL_DIR/$APP_NAME.app" ]; then
    rm -rf "$INSTALL_DIR/$APP_NAME.app"
fi

# Copy new
cp -R "$APP_BUNDLE" "$INSTALL_DIR/"

echo "✅ Installed to $INSTALL_DIR/$APP_NAME.app"
echo ""
echo "Open with: open \"$INSTALL_DIR/$APP_NAME.app\""
