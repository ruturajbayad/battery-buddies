#!/bin/zsh
# Copies the newest characters into the website (docs/). Run it after changing designs/index.html.
cd "${0:a:h}"; sed -n '/^const W=90/,/^const cards=/p' designs/index.html | sed '$d' > docs/buddies.js; echo "docs/buddies.js is up to date"
