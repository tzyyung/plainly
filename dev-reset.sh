#!/bin/bash
#
# Developer convenience: rebuild Plainly, reset TCC grants so macOS will
# re-prompt for Accessibility + Automation (ad-hoc code signing changes
# the cdhash on every build, so old grants no longer match), kick
# SystemUIServer to force the menu bar to surface the freshly-registered
# status item, and relaunch from build/.
#
# Not for end users.

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_NAME="Plainly"
BUNDLE_ID="com.anson.Plainly"
APP_BUNDLE="$SCRIPT_DIR/build/$APP_NAME.app"

"$SCRIPT_DIR/build.sh"

killall "$APP_NAME" 2>/dev/null || true
sleep 0.3

tccutil reset Accessibility "$BUNDLE_ID" 2>/dev/null || true
tccutil reset AppleEvents    "$BUNDLE_ID" 2>/dev/null || true
echo "✅ Reset TCC permissions for $BUNDLE_ID"

killall SystemUIServer 2>/dev/null || true
echo "✅ Bounced SystemUIServer"

sleep 0.5
open "$APP_BUNDLE"
echo "✅ Launched $APP_BUNDLE"
echo ""
echo "Next: grant Accessibility in System Settings, then press ⇧⌘V"
echo "      to trigger the one-time Automation permission prompt."
