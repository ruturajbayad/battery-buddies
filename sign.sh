#!/bin/zsh
# Signs the app from the inside out: ./sign.sh "Battery Buddies.app" ["Developer ID Application: …"] [--timestamp]
set -e
APP="$1"; ID="${2:--}"; HERE="${0:a:h}"; F="$APP/Contents/Frameworks/Sparkle.framework"
O=(--force --sign "$ID"); [[ "$ID" = - ]] || O+=(--options runtime ${3:---timestamp=none})
codesign $O "$F/Versions/B/Autoupdate" "$F/Versions/B/Updater.app" 2>/dev/null
codesign $O "$F" 2>/dev/null
if [[ "$ID" = - ]]; then codesign $O "$APP"; else codesign $O --entitlements "$HERE/installer/entitlements.plist" "$APP"; fi
codesign --verify --deep --strict "$APP"
