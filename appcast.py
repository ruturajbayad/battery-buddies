#!/usr/bin/env python3
"""Adds a version to the top of the update feed that Sparkle reads.
usage: appcast.py feed.xml VERSION URL SIGNATURE LENGTH < what's new, one line each"""
import html, os, re, sys
from email.utils import formatdate
feed, v, url, sig, length = sys.argv[1:]
EMPTY = '''<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
  <channel>
    <title>Battery Buddies</title>
  </channel>
</rss>
'''
text = open(feed).read() if os.path.exists(feed) else EMPTY
assert re.fullmatch(r"\d+(\.\d+)*", v) and length.isdigit() and re.fullmatch(r"[A-Za-z0-9+/=]{88}", sig), "odd version, length or signature"
if f"<sparkle:version>{v}</sparkle:version>" in text: sys.exit(f"Version {v} is already in the feed.")
news = "".join(f"<li>{html.escape(l.strip())}</li>" for l in sys.stdin if l.strip())
item = f'''    <item>
      <title>Version {v}</title>
      <pubDate>{formatdate()}</pubDate>
      <sparkle:version>{v}</sparkle:version>
      <sparkle:shortVersionString>{v}</sparkle:shortVersionString>
      <sparkle:minimumSystemVersion>13.0</sparkle:minimumSystemVersion>
      <description><![CDATA[<ul>{news}</ul>]]></description>
      <enclosure url="{html.escape(url)}" sparkle:edSignature="{sig}" length="{length}" type="application/octet-stream"/>
    </item>
'''
mark = "</title>\n"
at = text.index(mark, text.index("<channel>")) + len(mark)
open(feed, "w").write(text[:at] + item + text[at:])
