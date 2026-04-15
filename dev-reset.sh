#!/bin/bash
#
# Developer convenience: rebuild, kick SystemUIServer so the menu bar
# surfaces the freshly-registered status item on Sequoia, and relaunch
# from build/. TCC grants persist across rebuilds because we sign with
# a stable self-signed identity (see setup-cert.sh), so no tccutil
# reset is needed.
#
# Not for end users.

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_NAME="Plainly"
APP_BUNDLE="$SCRIPT_DIR/build/$APP_NAME.app"

"$SCRIPT_DIR/build.sh"

killall "$APP_NAME" 2>/dev/null || true
sleep 0.3

killall SystemUIServer 2>/dev/null || true
echo "✅ Bounced SystemUIServer"

sleep 0.5
open "$APP_BUNDLE"
echo "✅ Launched $APP_BUNDLE"
