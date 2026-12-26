#!/bin/zsh
# Builds "Battery Buddies.app" next to this script.
set -e
cd "${0:a:h}"
APP="${OUT:-.}/Battery Buddies.app"
ARCHS=(${=ARCHS:-$(uname -m)}) # ARCHS="arm64 x86_64" builds for every Mac
rm -rf "$APP"; mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
# The characters live in the design page, so the page and the app always match.
cp js/canvas.js js/app.js "$APP/Contents/Resources/"
sed -n '/^const W=90/,/^const cards=/p' designs/index.html | sed '$d' > "$APP/Contents/Resources/buddies.js"
# The default SDK can be newer than the command line compiler; use the matching one if present.
SDK=/Library/Developer/CommandLineTools/SDKs/MacOSX.sdk
[[ "$(xcode-select -p)" == */CommandLineTools && -d $SDK ]] || SDK="$(xcrun --show-sdk-path)"
for a in $ARCHS; do swiftc -sdk "$SDK" -O -swift-version 5 -target "$a-apple-macosx13.0" Sources/*.swift -o "$APP/Contents/MacOS/BatteryBuddies-$a" & done; wait
lipo -create "$APP"/Contents/MacOS/BatteryBuddies-* -output "$APP/Contents/MacOS/BatteryBuddies"; rm "$APP"/Contents/MacOS/BatteryBuddies-*
cp installer/AppIcon.icns "$APP/Contents/Resources/"
cat > "$APP/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>Battery Buddies</string>
<key>CFBundleIdentifier</key><string>${BUNDLE_ID:-local.batterybuddies.app}</string>
<key>CFBundleExecutable</key><string>BatteryBuddies</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>LSApplicationCategoryType</key><string>public.app-category.utilities</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>$(cat VERSION)</string>
<key>CFBundleVersion</key><string>$(cat VERSION)</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>LSUIElement</key><true/>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
P
codesign --force --sign - "$APP"
echo "Built $APP"
