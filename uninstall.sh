#!/bin/bash
set -e

APP_NAME="Plainly"
BUNDLE_ID="com.anson.Plainly"
INSTALL_DIR="/Applications"

killall "$APP_NAME" 2>/dev/null || true
sleep 0.3

if [ -d "$INSTALL_DIR/$APP_NAME.app" ]; then
    rm -rf "$INSTALL_DIR/$APP_NAME.app"
    echo "✅ Removed $INSTALL_DIR/$APP_NAME.app"
else
    echo "Nothing to remove from $INSTALL_DIR."
fi

tccutil reset Accessibility "$BUNDLE_ID" 2>/dev/null || true
tccutil reset AppleEvents    "$BUNDLE_ID" 2>/dev/null || true
echo "✅ Reset TCC permissions for $BUNDLE_ID"
