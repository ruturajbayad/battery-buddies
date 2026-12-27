#!/bin/zsh
# Copies the newest characters into the website (docs/). Run it after changing designs/index.html.
cd "${0:a:h}"; sed -n '/^const W=90/,/^const cards=/p' designs/index.html | sed '$d' > docs/buddies.js; echo "docs/buddies.js is up to date"

# keep the character names, the facts for search engines, the sitemap and the summary for AI in step with the page
node facts.mjs

# tag the style and script links with their contents, so browsers never mix an old file with a new page
python3 - <<'PY'
import hashlib,re
p='docs/index.html';t=open(p).read()
for f in('style.css','buddies.js','notch.js','site.js'):
    t=re.sub(r'"%s(\?v=\w+)?"'%re.escape(f),'"%s?v=%s"'%(f,hashlib.sha256(open('docs/'+f,'rb').read()).hexdigest()[:8]),t)
open(p,'w').write(t)
PY
