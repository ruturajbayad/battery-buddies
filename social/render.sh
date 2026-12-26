#!/bin/zsh
# Renders both carousels (2160 x 2700 each): blur-1..5.jpg and dither-1..4.png, next to this script.
cd "${0:a:h}"; T=$(mktemp -d); C="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
for v in carousel dither; do for i in 1 2 3 4 5; do [ $v$i = dither5 ] && continue; ( "$C" --headless=new --disable-gpu --hide-scrollbars --allow-file-access-from-files --user-data-dir="$T/$v$i" --no-first-run --force-device-scale-factor=2 --window-size=1080,1350 --virtual-time-budget=4000 --screenshot="$T/$v-$i.png" "file://${PWD// /%20}/$v.html?s=$i" >/dev/null 2>&1 & p=$!
 for q in {1..50}; do kill -0 $p 2>/dev/null || break; sleep .4; done; kill $p 2>/dev/null ) & done; wait; done
for i in 1 2 3 4 5; do sips -s format jpeg -s formatOptions 88 "$T/carousel-$i.png" --out blur-$i.jpg >/dev/null; [ $i = 5 ] || cp "$T/dither-$i.png" dither-$i.png; done
