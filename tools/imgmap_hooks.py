# -*- coding: utf-8 -*-
"""Text-side parts of the image map: where the Lua layer hooks the game, which Lua callbacks are raised and from
where, and the measured field layouts of the entity structs. Parsed from the port's own sources, so the map
cannot drift from the code."""
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def _read(rel):
    return open(os.path.join(ROOT, rel), errors='replace').read()


def hooks_section():
    src = _read('lua/src/lua_hooks.c')
    defs = dict((m.group(1), int(m.group(2), 16)) for m in re.finditer(r'#define\s+(\w+)\s+(0x[0-9a-fA-F]+)', src))
    defs = {k: v for k, v in defs.items()}
    # wrapper -> callbacks it can raise
    wr = {}
    for m in re.finditer(r'^static [^\n]*?\b(w_\w+)\(', src, re.M):
        start = m.start()
        nxt = re.search(r'^\}', src[start:], re.M)
        body = src[start:start + nxt.end()] if nxt else ''
        wr[m.group(1)] = sorted(set(re.findall(r'LUACB_(\w+)', body)))
    out = []
    out.append('| game function | address | wrapper | Lua callbacks it can raise |')
    out.append('|---|---|---|---|')
    for m in re.finditer(r'chain_start\("([^"]+)",\s*(\w+(?:\(\))?),\s*\(void \*\) (w_\w+)\)', src):
        name, fn, w = m.groups()
        addr = defs.get(fn)
        out.append('| %s | %s | `%s` | %s |' % (name, ('0x%x' % addr) if addr else '(found at run time: `%s`)' % fn, w,
                                                  ', '.join('MC_' + c for c in wr.get(w, [])) or '-'))
    out.append('')
    out.append('Vtable slot hooks (one wrapper per entity class, installed by `vt_register`):\n')
    out.append('| vtable | class | slots hooked |')
    out.append('|---|---|---|')
    names = {'PLAYER_VTABLE': 'Player', 'FAMILIAR_VTABLE': 'Familiar', 'NPC_VTABLE': 'NPC', 'PICKUP_VTABLE': 'Pickup', 'PROJ_VTABLE': 'Projectile'}
    for k, n in names.items():
        if k in defs:
            out.append('| 0x%x | %s | 4 Update, 6 Render, 9 TakeDamage (NPC), 23 HandleCollision |' % (defs[k], n))
    out.append('| found by `vt_scan` | Tear, Bomb, Laser, Knife, Effect, Slot, ... | same slots (all entity classes share the layout) |')
    return '\n'.join(out), defs


def callbacks_section():
    enums = _read('lua/scripts/37_enums.lua')
    m = re.search(r'ModCallbacks = \{(.*?)\n\}', enums, re.S)
    ids = [(int(v), n) for n, v in re.findall(r'(MC_\w+)\s*=\s*(\d+)', m.group(1))[::1] and [(a, b) for a, b in re.findall(r'(MC_\w+)\s*=\s*(\d+)', m.group(1))]]
    ids = sorted((int(b), a) for a, b in re.findall(r'(MC_\w+)\s*=\s*(\d+)', m.group(1)))
    port_h = _read('lua/src/lua_port.h')
    cbid = {n: int(v) for n, v in re.findall(r'LUACB_(\w+)\s*=\s*(\d+)', port_h)}
    src = _read('lua/src/lua_hooks.c')
    by_id = {}
    funcs = [(m2.start(), m2.group(1)) for m2 in re.finditer(r'^(?:static |)[\w *]+?\b(\w+)\([^;{]*\)\s*\{', src, re.M)]
    for m2 in re.finditer(r'LUACB_(\w+)', src):
        c = m2.group(1)
        if c not in cbid or m2.start() < 0: continue
        enc = [n for st, n in funcs if st <= m2.start()]
        if enc: by_id.setdefault(cbid[c], set()).add(enc[-1])
    lua40 = _read('lua/scripts/40_mods.lua')
    lua_ids = set(int(x) for x in re.findall(r'\brun\((\d+)\b', lua40))
    m3 = re.search(r'INIT_OF\s*=\s*\{(.*?)\}', lua40, re.S)
    init_ids = set(int(v) for v in re.findall(r'=\s*(\d+)', m3.group(1))) if m3 else set()
    never = {'MC_LEVEL_GENERATOR', 'MC_GET_SHADER_PARAMS', 'MC_EXECUTE_CMD', 'MC_PRE_MOD_UNLOAD'}
    out = ['| id | callback | raised from |', '|---|---|---|']
    miss = 0
    for i, n in ids:
        if i in by_id: how = 'C hook (`lua_hooks.c`): ' + ', '.join('`%s`' % w for w in sorted(by_id[i]))
        elif i in init_ids: how = 'Lua layer (`40_mods.lua first_update`: fired on the entity\'s first Update seen by the vtable hook)'
        elif i in lua_ids: how = 'Lua layer (`40_mods.lua`, driven by the frame/update hooks)'
        elif n in never: how = '**never raised** (no game event to hook / not applicable on this port yet)'
        else: how = '**not raised yet**'; miss += 1
        out.append('| %d | %s | %s |' % (i, n, how))
    return '\n'.join(out), miss


def struct_section():
    src = _read('lua/scripts/20_entity.lua')
    out = []
    for m in re.finditer(r'^local ([A-Z_]+)_FIELDS = \{\n(.*?)^\}', src, re.S | re.M):
        rows = re.findall(r'\{\s*"([\w ]+)",\s*"(\w+)",\s*(0x[0-9a-fA-F]+)\s*\}', m.group(2))
        if not rows: continue
        out.append('**%s**\n' % m.group(1).title())
        out.append('| offset | type | field |')
        out.append('|---|---|---|')
        for t, n, o in sorted(rows, key=lambda r: int(r[2], 16)):
            out.append('| %s | %s | %s |' % (o, t, n))
        out.append('')
    return '\n'.join(out)


def hook_names():
    """{address: 'Game::Update'} for every game function the Lua layer hooks (names as the layer gives them)"""
    src = _read('lua/src/lua_hooks.c')
    defs = dict((m.group(1), int(m.group(2), 16)) for m in re.finditer(r'#define\s+(\w+)\s+(0x[0-9a-fA-F]+)', src))
    out = {}
    for m in re.finditer(r'chain_start\("([^"]+)",\s*(\w+)', src):
        if m.group(2) in defs: out[defs[m.group(2)]] = m.group(1)
    return out


def field_names():
    """{'Tear': {0x400: 'Height', ...}, 'Entity': {...}} from the measured tables in 20_entity.lua"""
    src = _read('lua/scripts/20_entity.lua')
    out = {}
    for m in re.finditer(r'^local ([A-Z_]+)_FIELDS = \{\n(.*?)^\}', src, re.S | re.M):
        rows = re.findall(r'\{\s*"([\w ]+)",\s*"(\w+)",\s*(0x[0-9a-fA-F]+)\s*\}', m.group(2))
        out[m.group(1).title()] = {int(o, 16): n for t, n, o in rows}
    return out
