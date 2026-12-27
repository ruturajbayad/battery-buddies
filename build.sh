#!/bin/zsh
# Builds "Battery Buddies.app" next to this script.
set -e
cd "${0:a:h}"
APP="${OUT:-.}/Battery Buddies.app"
ARCHS=(${=ARCHS:-$(uname -m)}) # ARCHS="arm64 x86_64" builds for every Mac
rm -rf "$APP"; mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$APP/Contents/Frameworks"
# Sparkle does the updates. Its XPC services are only for sandboxed apps, and its headers only for building.
ditto vendor/Sparkle.framework "$APP/Contents/Frameworks/Sparkle.framework"; (cd "$APP/Contents/Frameworks/Sparkle.framework"; rm -rf {.,Versions/B}/{XPCServices,Headers,PrivateHeaders,Modules}); cp vendor/Sparkle-LICENSE.txt "$APP/Contents/Resources/"
# The characters live in the design page, so the page and the app always match.
cp js/canvas.js js/app.js "$APP/Contents/Resources/"
sed -n '/^const W=90/,/^const cards=/p' designs/index.html | sed '$d' > "$APP/Contents/Resources/buddies.js"
# The default SDK can be newer than the command line compiler; use the matching one if present.
SDK=/Library/Developer/CommandLineTools/SDKs/MacOSX.sdk
[[ "$(xcode-select -p)" == */CommandLineTools && -d $SDK ]] || SDK="$(xcrun --show-sdk-path)"
for a in $ARCHS; do swiftc -sdk "$SDK" -O -swift-version 5 -target "$a-apple-macosx13.0" -F vendor -framework Sparkle -Xlinker -rpath -Xlinker @executable_path/../Frameworks Sources/*.swift -o "$APP/Contents/MacOS/BatteryBuddies-$a" & done; wait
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
<key>CFBundleShortVersionString</key><string>${V:=$(cat VERSION)}</string>
<key>CFBundleVersion</key><string>${V:=$(cat VERSION)}</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>LSUIElement</key><true/>
<key>SUFeedURL</key><string>https://raw.githubusercontent.com/ruturajbayad/battery-buddies/main/appcast.xml</string>
<key>SUPublicEDKey</key><string>inrOJl2N7xUmXYLgzyhve+NErwxt5sLzrLNUuGIwiJA=</string>
<key>SUEnableAutomaticChecks</key><true/>
<key>SUAutomaticallyUpdate</key><true/>
<key>SUVerifyUpdateBeforeExtraction</key><true/>
${EXTRA_PLIST}<key>NSHighResolutionCapable</key><true/>
<key>NSAppleEventsUsageDescription</key><string>Lets the buttons in the notch play, pause and skip your music. Nothing else is touched.</string>
<key>NSCalendarsFullAccessUsageDescription</key><string>Shows your next meeting in the notch, and whether your battery will last through it. Your calendar never leaves this Mac.</string>
<key>NSCalendarsUsageDescription</key><string>Shows your next meeting in the notch, and whether your battery will last through it. Your calendar never leaves this Mac.</string>
</dict></plist>
P
./sign.sh "$APP" "${SIGN_ID:--}"
echo "Built $APP"
