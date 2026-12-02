"""Embeds the Lua layer's scripts into the port library: writes lua_embedded.h.
Usage: python3 embed.py <scripts-dir> <out.h>
The scripts run in file-name order (10_native.lua first), each as its own chunk.
"""
import sys, os
src, out = sys.argv[1], sys.argv[2]
names = sorted(n for n in os.listdir(src) if n.endswith('.lua'))
lines = ['/* written by lua/tools/embed.py from lua/scripts - do not edit */',
         'static const struct { const char *name; const char *src; unsigned len; } LUA_EMBEDDED[] = {']
for n in names:
    data = open(os.path.join(src, n), 'rb').read()
    # octal escapes (never greedy, unlike \\x) for quotes, backslashes, '?' (trigraphs) and non-ASCII
    body = ''.join('\\n' if b == 10 else ('\\%03o' % b if (b < 32 or b > 126 or b in (34, 92, 63)) else chr(b)) for b in data)
    # split long literals at newlines: compilers cap a single literal's length
    parts = body.split('\\n')
    lit = '\n'.join('    "%s\\n"' % p for p in parts[:-1]) + ('\n    "%s"' % parts[-1] if parts[-1] else '')
    lines.append('  { "@port/%s",\n%s,\n    %d },' % (n, lit, len(data)))
lines.append('};')
lines.append('#define LUA_EMBEDDED_N ((int) (sizeof(LUA_EMBEDDED) / sizeof(LUA_EMBEDDED[0])))')
open(out, 'w').write('\n'.join(lines) + '\n')
print('embedded %d scripts into %s' % (len(names), out))
