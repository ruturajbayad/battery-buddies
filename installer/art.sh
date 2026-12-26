#!/bin/zsh
# Redraws AppIcon.icns and background.tiff from icon.html and background.html. Needs Google Chrome and a built app next door.
set -e; cd "${0:a:h}"; T=$(mktemp -d); C="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
shot() { "$C" --headless=new --disable-gpu --hide-scrollbars --allow-file-access-from-files --no-first-run --default-background-color=00000000 --user-data-dir="$T/$2" --force-device-scale-factor=$5 --window-size=$3,$4 --virtual-time-budget=3000 --screenshot="$T/$2.png" "file://${PWD// /%20}/$1.html" >/dev/null 2>&1 & local p=$!
  for i in {1..60}; do [[ -s "$T/$2.png" ]] && break; sleep .3; done; sleep .5; kill $p 2>/dev/null || true; }
shot icon icon 1024 1024 1; shot background bg1 660 420 1; shot background bg2 660 420 2
I="$T/AppIcon.iconset"; mkdir "$I"
for z in 16 32 128 256 512; do sips -z $z $z "$T/icon.png" --out "$I/icon_${z}x$z.png" >/dev/null; sips -z $((z*2)) $((z*2)) "$T/icon.png" --out "$I/icon_${z}x$z@2x.png" >/dev/null; done
iconutil -c icns "$I" -o AppIcon.icns
sips -s dpiWidth 144 -s dpiHeight 144 "$T/bg2.png" >/dev/null; tiffutil -cathidpicheck "$T/bg1.png" "$T/bg2.png" -out background.tiff
