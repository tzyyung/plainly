#!/bin/bash
set -e

APP_NAME="Plainly"
INSTALL_DIR="/Applications"

killall "$APP_NAME" 2>/dev/null || true
sleep 0.3

if [ -d "$INSTALL_DIR/$APP_NAME.app" ]; then
    rm -rf "$INSTALL_DIR/$APP_NAME.app"
    echo "✅ Removed $INSTALL_DIR/$APP_NAME.app"
else
    echo "Nothing to remove."
fi
