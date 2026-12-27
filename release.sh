#!/bin/zsh
# Makes "dist/Battery Buddies.dmg", ready to share: works on Apple and Intel Macs, signed with your Developer ID.
# Apple checks the app first, so it opens with no block. Uses the account Xcode is signed in with (Xcode > Settings > Accounts).
# Or, with a login saved by "xcrun notarytool store-credentials NAME": NOTARY_PROFILE=NAME ./release.sh
# To send an update to everyone: raise the number in VERSION, say what is new in WHATSNEW (first line: the version), commit, then run ./release.sh publish
set -e
cd "${0:a:h}"
NAME="Battery Buddies"; DMG="dist/$NAME.dmg"; T=$(mktemp -d)
trap 'hdiutil detach "/Volumes/$NAME" -quiet 2>/dev/null; rm -rf "$T"' EXIT
[[ -e "/Volumes/$NAME" ]] && { echo "Eject the \"$NAME\" disk first."; exit 1 }
V=$(cat VERSION)
if [[ "$1" = publish ]]; then
  [[ -z "$(git status --porcelain)" ]] || { echo "Commit your changes first."; exit 1 }
  gh release view "v$V" >/dev/null 2>&1 && { echo "Version $V is already published. Raise the number in VERSION."; exit 1 }
  [[ "$(head -1 WHATSNEW)" = "$V" ]] || { echo "Say what is new in $V in WHATSNEW first."; exit 1 }
  [[ "$(git branch --show-current)" = main ]] || { echo "Publish from main: the app reads its updates there."; exit 1 }
fi
ID=$(security find-identity -v -p codesigning | sed -n 's/.*"\(Developer ID Application: .*\)"/\1/p' | head -1)
[[ -n "$ID" ]] || { echo "No Developer ID certificate found."; exit 1 }

mkdir -p dist "$T/disk/.background"
OUT="$T/disk" ARCHS="arm64 x86_64" ./build.sh
./sign.sh "$T/disk/$NAME.app" "$ID" --timestamp

echo "Sending the app to Apple to be checked…"
if [[ -n "$NOTARY_PROFILE" ]]; then
  ditto -c -k --keepParent "$T/disk/$NAME.app" "$T/app.zip"
  xcrun notarytool submit "$T/app.zip" --keychain-profile "$NOTARY_PROFILE" --wait --timeout 30m 2>&1 | tee "$T/log.txt"
  grep -q "status: Accepted" "$T/log.txt" || { echo "Apple has not approved it."; exit 1 }
  xcrun stapler staple -q "$T/disk/$NAME.app"
else
A="$T/app.xcarchive"; TEAM=$(echo "$ID" | sed 's/.*(\(.*\))$/\1/'); X="$T/disk/$NAME.app/Contents/Info.plist"; pb() { /usr/libexec/PlistBuddy "$@" >/dev/null }
v() { /usr/libexec/PlistBuddy -c "Print :$1" "$X" }
mkdir -p "$A/Products/Applications"; mv "$T/disk/$NAME.app" "$A/Products/Applications/"; X="$A/Products/Applications/$NAME.app/Contents/Info.plist"
pb -c "Add :ArchiveVersion integer 2" -c "Add :Name string $NAME" -c "Add :SchemeName string $NAME" -c "Add :CreationDate date $(LC_ALL=C date)" -c "Add :ApplicationProperties dict" \
  -c "Add :ApplicationProperties:ApplicationPath string Applications/$NAME.app" -c "Add :ApplicationProperties:CFBundleIdentifier string $(v CFBundleIdentifier)" \
  -c "Add :ApplicationProperties:CFBundleShortVersionString string $(v CFBundleShortVersionString)" -c "Add :ApplicationProperties:CFBundleVersion string $(v CFBundleVersion)" \
  -c "Add :ApplicationProperties:Team string $TEAM" -c "Add :ApplicationProperties:SigningIdentity string Developer ID Application" "$A/Info.plist"
pb -c "Add :method string developer-id" -c "Add :destination string upload" -c "Add :teamID string $TEAM" -c "Add :signingStyle string manual" -c "Add :signingCertificate string Developer ID Application" "$T/options.plist"
xc() { DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild "$@" > "$T/log.txt" 2>&1 }
xc -exportArchive -archivePath "$A" -exportOptionsPlist "$T/options.plist" -exportPath "$T/up" || { tail -20 "$T/log.txt"; exit 1 }
OK=; for i in {1..40}; do xc -exportNotarizedApp -archivePath "$A" -exportPath "$T/ok" && { OK=1; break }; sleep 15; done
[[ -n "$OK" ]] || { echo "Apple has not approved it:"; tail -20 "$T/log.txt"; exit 1 }
mv "$T/ok/$NAME.app" "$T/disk/"
fi
xcrun stapler validate -q "$T/disk/$NAME.app"

ln -s /Applications "$T/disk/Applications"
cp installer/background.tiff "$T/disk/.background/"
hdiutil create -volname "$NAME" -srcfolder "$T/disk" -fs HFS+ -size 24m -format UDRW -ov -quiet "$T/rw.dmg"
hdiutil attach "$T/rw.dmg" -readwrite -noverify -noautoopen -nobrowse -quiet
/usr/bin/python3 installer/layout.py "/Volumes/$NAME"
cp installer/AppIcon.icns "/Volumes/$NAME/.VolumeIcon.icns"
xcrun SetFile -a C "/Volumes/$NAME" 2>/dev/null || true
rm -rf "/Volumes/$NAME/.fseventsd" "/Volumes/$NAME/.Trashes"; sync; sleep 1
hdiutil detach "/Volumes/$NAME" -quiet
hdiutil convert "$T/rw.dmg" -format ULFO -ov -quiet -o "$DMG"
codesign --force --timestamp --sign "$ID" "$DMG"

echo "Done: $DMG is ready to share. Apple approved the app inside."
if [[ "$1" = publish ]]; then
  git push -q origin HEAD
  cp "$DMG" "$T/update.dmg" # the app updates itself from this copy, so "Battery.Buddies.dmg" only counts people. Version 2.1 and older look for it by name.
  SIG=$(vendor/sign_update -p "$T/update.dmg"); vendor/sign_update --verify "$T/update.dmg" "$SIG"
  gh release create "v$V" "$T/update.dmg" "$DMG" --target "$(git rev-parse HEAD)" --title "Battery Buddies $V" --generate-notes
  # only now that the file is there, tell the app about it
  URL="https://github.com/ruturajbayad/battery-buddies/releases/download/v$V/update.dmg"
  [[ "$(curl -sIL -o /dev/null -w '%{http_code}' "$URL")" = 200 ]] || { echo "The release is up but its file can't be reached yet, so the app was not told. Add it to appcast.xml with appcast.py when it can."; exit 1 }
  tail -n +2 WHATSNEW | ./appcast.py appcast.xml "$V" "$URL" "$SIG" "$(stat -f %z "$T/update.dmg")"; xmllint --noout appcast.xml
  git add appcast.xml; git commit -qm "Tell the app about $V"; git push -q origin HEAD
  echo "Published $V. Copies of the app will update themselves within a day."
fi
