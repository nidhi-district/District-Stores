"""Sync the editable Rewind shader into the self-contained iOS resource."""
from pathlib import Path
import re
root = Path(__file__).resolve().parent.parent
page = root / 'MyApp/DistrictRewind.html'
s = page.read_text()
shader = (root / 'rewind-visuals/scene.frag').read_text().rstrip()
s, count = re.subn(r'ae=`\nprecision highp float;.*?\n}`', lambda _: 'ae=`\n' + shader + '`', s, count=1, flags=re.S)
assert count == 1, 'Expected exactly one Rewind fragment shader'
page.write_text(s)
layout = (root / 'rewind-visuals/layout.js').read_text()
s = page.read_text()
s, count = re.subn(r'/\* rewind-layout:start \*/\n.*?/\* rewind-layout:end \*/', lambda _: '/* rewind-layout:start */\n' + layout + '/* rewind-layout:end */', s, count=1, flags=re.S)
assert count == 1, 'Expected exactly one Rewind layout block'
page.write_text(s)
