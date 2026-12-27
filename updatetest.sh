#!/bin/zsh
# A practice update on this Mac: a hidden copy, version 1.0, has to refuse a tampered update and then install the real 1.1.
# Uses the real signing key and certificate, its own name and folder, and a feed only this Mac can see. Nothing is published.
set -e
cd "${0:a:h}"; T=$(mktemp -d); PORT=8967; export BUNDLE_ID=local.batterybuddies.uptest
export SIGN_ID=$(security find-identity -v -p codesigning | sed -n 's/.*"\(Developer ID Application: .*\)"/\1/p' | head -1)
export EXTRA_PLIST="<key>BBTestPort</key><string>$PORT</string>"; NAME="Battery Buddies"
clean() { kill $WEB 2>/dev/null; pkill -f "$T/" 2>/dev/null; sleep 1; defaults delete $BUNDLE_ID 2>/dev/null; rm -rf "$T" ~/Library/Caches/$BUNDLE_ID ~/Library/HTTPStorages/$BUNDLE_ID; true }; trap clean EXIT
mkdir -p "$T"/{old,new,web}; (V=1.0 OUT="$T/old" ./build.sh >/dev/null) & (V=1.1 OUT="$T/new" ./build.sh >/dev/null) & wait
hdiutil create -volname "bb-practice" -srcfolder "$T/new" -fs HFS+ -format ULFO -quiet "$T/web/update.dmg"
S=$(vendor/sign_update -p "$T/web/update.dmg"); L=$(stat -f %z "$T/web/update.dmg")
(cd "$T/web" && exec /usr/bin/python3 -m http.server $PORT --bind 127.0.0.1 >"$T/web.log" 2>&1) & WEB=$!
try() { : > "$T/old/log.txt"; defaults delete $BUNDLE_ID 2>/dev/null || true; open -n -g "$T/old/$NAME.app"; for i in {1..$1}; do sleep 1; grep -q "$2" "$T/old/log.txt" && break; done; sleep 2; pkill -f "$T/" || true; sleep 1; cat "$T/old/log.txt"; plutil -extract CFBundleShortVersionString raw "$T/old/$NAME.app/Contents/Info.plist" }
# one byte changed in the middle of the download
cp "$T/web/update.dmg" "$T/good.dmg"; printf 'X' | dd of="$T/web/update.dmg" bs=1 seek=$((L/2)) conv=notrunc 2>/dev/null
echo "Practice" | ./appcast.py "$T/web/appcast.xml" 1.1 "http://127.0.0.1:$PORT/update.dmg" "$S" "$L"
R=$(try 25 stopped); echo "tampered: $R"; [[ "${R##*$'\n'}" = 1.0 ]] || { echo "FAIL: installed a tampered update"; exit 1 }
grep -q "GET /update.dmg" "$T/web.log" || { echo "FAIL: never downloaded, so nothing was proved"; exit 1 }
cp "$T/good.dmg" "$T/web/update.dmg"; R=$(try 40 "1.1: opened"); echo "real: $R"
[[ "$R" == *"1.1: opened"* && "${R##*$'\n'}" = 1.1 ]] || { echo "FAIL: did not update"; exit 1 }
codesign --verify --deep --strict "$T/old/$NAME.app"; echo "Practice update passed."
