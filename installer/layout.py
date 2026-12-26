#!/usr/bin/env python3
"""Writes the .DS_Store of a mounted disk: window size, picture behind the icons, icon size and places.
Finder on recent macOS ignores most of these when a script sets them, so the file is written directly.
Usage: layout.py /Volumes/Name"""
import os, plistlib, struct, sys
vol = sys.argv[1]; pic = os.path.join(vol, '.background', 'background.tiff')
W, H, TITLE, ICON = 660, 420, 32, 128
PLACES = {'Battery Buddies.app': (150, 205), 'Applications': (510, 205)}

def alias(path):
    """A classic alias record pointing at `path` on the disk."""
    v, p, f = os.stat(vol), os.stat(os.path.dirname(path)), os.stat(path)
    name, volname, folder = os.path.basename(path), os.path.basename(vol), os.path.basename(os.path.dirname(path))
    hfs = lambda s: int(s.st_birthtime) + 2082844800
    pas = lambda s, n: (bytes([len(s)]) + s.encode())[:n].ljust(n, b'\0')
    uni = lambda s: struct.pack('>H', len(s)) + s.encode('utf-16-be')
    body = struct.pack('>H28sI2sHI64sII4s4shhI2s10s', 0, pas(volname, 28), hfs(v), b'H+', 0, p.st_ino, pas(name, 64), f.st_ino, hfs(f), b'\0'*4, b'\0'*4, -1, -1, 0, b'\0'*2, b'\0'*10)
    tags = [(0, folder.encode()), (1, struct.pack('>I', p.st_ino)), (2, f'{volname}:{folder}:{name}'.encode()), (14, uni(name)), (15, uni(volname)),
            (16, struct.pack('>Q', hfs(v) << 16)), (17, struct.pack('>Q', hfs(f) << 16)), (18, f'/{folder}/{name}'.encode()), (19, vol.encode())]
    for t, d in tags: body += struct.pack('>hH', t, len(d)) + d + b'\0'*(len(d) % 2)
    body += struct.pack('>hH', -1, 0)
    return b'\0'*4 + struct.pack('>HH', len(body) + 8, 2) + body

def record(name, code, kind, data): return struct.pack('>I', len(name)) + name.encode('utf-16-be') + code + kind + data
blob = lambda d: struct.pack('>I', len(d)) + d
plist = lambda d: blob(plistlib.dumps(d, fmt=plistlib.FMT_BINARY))
window = dict(ShowStatusBar=False, ShowToolbar=False, ShowTabView=False, ShowPathbar=False, ShowSidebar=False, ContainerShowSidebar=False, PreviewPaneVisibility=False, SidebarWidth=0, WindowBounds='{{240, 240}, {%d, %d}}' % (W, H + TITLE))
icons = dict(viewOptionsVersion=1, backgroundType=2, backgroundImageAlias=alias(pic), backgroundColorRed=1.0, backgroundColorGreen=1.0, backgroundColorBlue=1.0,
             iconSize=float(ICON), textSize=13.0, gridSpacing=100.0, gridOffsetX=0.0, gridOffsetY=0.0, scrollPositionX=0.0, scrollPositionY=0.0, arrangeBy='none', labelOnBottom=True, showIconPreview=False, showItemInfo=False)
recs = [record('.', b'bwsp', b'blob', plist(window)), record('.', b'icvp', b'blob', plist(icons)), record('.', b'vSrn', b'long', struct.pack('>I', 1))]
recs += [record(n, b'Iloc', b'blob', blob(struct.pack('>IIIHH', x, y, 0xffffffff, 0xffff, 0))) for n, (x, y) in sorted(PLACES.items(), key=lambda i: i[0].lower())]

# The container: one tree with a single leaf, inside a "buddy allocator" file. Block address = place | log2(size).
leaf = struct.pack('>II', 0, len(recs)) + b''.join(recs); assert len(leaf) <= 4096
tree = struct.pack('>IIIII', 2, 0, len(recs), 1, 4096)
blocks = [0x800 | 11, 0x20 | 5, 0x1000 | 12]                    # allocator, tree header, leaf
root = struct.pack('>II', len(blocks), 0) + struct.pack('>256I', *blocks, *[0]*(256 - len(blocks))) + struct.pack('>IB4sI', 1, 4, b'DSDB', 1)
for i in range(32): root += struct.pack('>II', 1, 1 << i) if 6 <= i <= 10 or 13 <= i <= 30 else struct.pack('>I', 0)  # free space
out = bytearray(0x2000)
out[0:32] = struct.pack('>4sIII16s', b'Bud1', 0x800, 0x800, 0x800, bytes.fromhex('0000100c0000008700000020 0b000000'.replace(' ', ''))[:16])
out[0x20:0x20+len(tree)] = tree; out[0x800:0x800+len(root)] = root; out[0x1000:0x1000+len(leaf)] = leaf
open(os.path.join(vol, '.DS_Store'), 'wb').write(b'\0\0\0\1' + out)
