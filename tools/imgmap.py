# -*- coding: utf-8 -*-
"""Map of the whole game image by section: Mach-O layout, every function (from LC_FUNCTION_STARTS), the C++
classes with their vtables (RTTI), and a region map of __text built from which class owns each function and
which strings it references.  Writes IMAGE-MAP.md.

    python3 -P tools/imgmap.py [out.md]

Addresses are image offsets (vmaddr - 0x100000000), as everywhere in tools/.
"""
import os
import re
import struct
import sys
from collections import Counter, defaultdict

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
import capstone  # noqa: E402
import ptrs  # noqa: E402
import fixups  # noqa: E402

BIN = fixups.BIN
D = open(BIN, 'rb').read()
BASE = 0x100000000


def u32(o): return struct.unpack_from('<I', D, o)[0]
def u64(o): return struct.unpack_from('<Q', D, o)[0]


# ---------- Mach-O ----------
segs, sects, lc = [], [], {}
off = 32
for _ in range(u32(16)):
    c, s = struct.unpack_from('<II', D, off)
    if c == 0x19:
        n = D[off + 8:off + 24].rstrip(b'\0').decode()
        va, vs, fo, fs = struct.unpack_from('<QQQQ', D, off + 24)
        ns = u32(off + 64)
        segs.append((n, va - BASE, vs, fo, fs))
        so = off + 72
        for _j in range(ns):
            sn = D[so:so + 16].rstrip(b'\0').decode()
            sa, ss, sfo = struct.unpack_from('<QQI', D, so + 32)
            sects.append((n, sn, sa - BASE, ss, sfo))
            so += 80
    else:
        lc[c] = off
    off += s


def file_off(a):
    """file offset of an image address, or None (bss)"""
    for n, va, vs, fo, fs in segs:
        if va <= a < va + fs and fs:
            return fo + a - va
    return None


def rd(a, n):
    f = file_off(a)
    return D[f:f + n] if f is not None else b''


def cstr(a):
    b = rd(a, 200)
    e = b.find(b'\0')
    return b[:e].decode('latin1') if e >= 0 else None


# ---------- functions ----------
def function_starts():
    o, n = struct.unpack_from('<II', D, lc[0x26] + 8)
    pos, end, a, out = o, o + n, 0, []
    text = next(s for s in sects if s[1] == '__text')
    a = segs[1][1]  # __TEXT vmaddr: the deltas start from the image's first segment
    while pos < end:
        v = sh = 0
        while True:
            b = D[pos]; pos += 1
            v |= (b & 0x7f) << sh; sh += 7
            if not b & 0x80: break
        if v == 0: break
        a += v
        out.append(a)
    return out


FUNCS = function_starts()
TEXT = next(s for s in sects if s[1] == '__text')
T0, T1 = TEXT[2], TEXT[2] + TEXT[3]
FUNCS = [f for f in FUNCS if T0 <= f < T1]
FIDX = {f: i for i, f in enumerate(FUNCS)}


def func_end(i): return FUNCS[i + 1] if i + 1 < len(FUNCS) else T1


# ---------- RTTI ----------
R = ptrs.rebases()
RINV = defaultdict(list)
for loc, t in R.items():
    RINV[t].append(loc)

cs = next(s for s in sects if s[1] == '__cstring')
CS0 = next(s for s in sects if s[1] == '__const' and s[0] == '__TEXT')
blob_lo, blob_hi = CS0[2], cs[2] + cs[3]
blob = D[blob_lo:blob_hi]


def demangle(s):
    parts = re.findall(r'(\d+)', s)
    out, i = [], 0
    if s.startswith('N'): i = 1
    while i < len(s) and s[i].isdigit():
        j = i
        while s[j].isdigit(): j += 1
        n = int(s[i:j]); out.append(s[j:j + n]); i = j + n
    return '::'.join(out)


classes = {}                                   # typeinfo addr -> dict
for m in re.finditer(rb'(?<=\x00)(N?\d+[A-Za-z_][A-Za-z0-9_]*)\x00', blob):
    s = m.group(1).decode()
    nm = blob_lo + m.start()
    for tloc in RINV.get(nm, []):
        ti = tloc - 8                          # typeinfo: [type_info vtable, name, (base typeinfo)]
        classes[ti] = {'name': demangle(s), 'raw': s, 'ti': ti, 'base_ti': None}
# base class pointer only exists for __si_class_type_info: accept it when it is another typeinfo we found
for ti, c in classes.items():
    b = R.get(ti + 16)
    c['base_ti'] = b if b in classes else None
vt_of = {}
for ti, c in classes.items():
    for loc in RINV.get(ti, []):
        v = loc + 8
        if u64(file_off(loc - 8) or 0) == 0 or True:
            c.setdefault('vt', v)
            vt_of[v] = ti
for ti, c in classes.items():
    c['slots'] = []
    if 'vt' in c:
        k = 0
        while True:
            t = R.get(c['vt'] + 8 * k)
            if t is None or not (T0 <= t < T1): break
            c['slots'].append(t); k += 1
            if c['vt'] + 8 * k in RINV.get(c['vt'] + 8 * k, []): break
            if (c['vt'] + 8 * k) in classes and False: break
# own slots: differ from the base class's slot (or beyond it)
for ti, c in classes.items():
    b = classes.get(c['base_ti']) if c['base_ti'] else None
    bs = b['slots'] if b else []
    c['own'] = [t for i, t in enumerate(c['slots']) if i >= len(bs) or bs[i] != t]


def fullname(c): return c['name']


# ---------- owner of every function ----------
# a function that sits in exactly one vtable belongs to that class; shared ones (base implementations, stubs) do not
use = Counter(t for c in classes.values() for t in set(c['slots']))
owner = {}
for c in classes.values():
    for t in c['own']:
        if use[t] == 1:
            owner[t] = c['name']

# ---------- strings and calls per function ----------
md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_ARM)
md.detail = False
code = D[T0:T1 + 0]  # image offset == file offset for __text only when fo == va; assert
assert file_off(T0) == T0
cstr_lo, cstr_hi = cs[2], cs[2] + cs[3]
fstr = defaultdict(list)
DREF = Counter()
DATA0 = min(sx[2] for sx in sects if sx[0] in ('__DATA', '__DATA_CONST'))
DATA1 = max(sx[2] + sx[3] for sx in sects if sx[0] == '__DATA')
fcalls = defaultdict(set)
page = {}
pure = set()
cur = -1
for x in md.disasm(D[T0:T1], T0):
    a = x.address
    if cur + 1 < len(FUNCS) and a >= FUNCS[cur + 1]:
        while cur + 1 < len(FUNCS) and a >= FUNCS[cur + 1]: cur += 1
        page = {}
        pure = set()
    if cur < 0: continue
    m, o = x.mnemonic, x.op_str
    if m == 'adrp':
        r, v = o.split(', ')
        page[r] = int(v.lstrip("#"), 16)
        pure.add(r)
    elif m == 'add' and o.count('#') == 1 and o.split(',')[0] in page and o.split(',')[1].strip() == o.split(',')[0]:
        r = o.split(',')[0]
        ad = page[r] + int(o.split('#')[1], 16)
        page[r] = ad
        pure.discard(r)
        if DATA0 <= ad < DATA1: DREF[ad] += 1
        if cstr_lo <= ad < cstr_hi:
            fstr[cur].append(ad)
    elif m[:3] in ('ldr', 'str') and '[x' in o:
        mm = re.search(r'\[(x\d+)(?:, #(0x[0-9a-f]+))?\]', o)
        if mm and mm.group(1) in page and (mm.group(1) not in pure or mm.group(2)):
            ad = page[mm.group(1)] + (int(mm.group(2), 16) if mm.group(2) else 0)
            if DATA0 <= ad < DATA1 and (mm.group(1) in pure): DREF[ad] += 1
    elif m == 'bl':
        fcalls[cur].add(int(o.lstrip("#"), 16))

STUB = next(s for s in sects if s[1] == '__stubs')


def interesting(s):
    if s is None or len(s) < 4: return False
    return bool(re.search(r'[A-Za-z]{3}', s))


def fstrings(i):
    out = []
    for a in fstr.get(i, []):
        s = cstr(a)
        if interesting(s) and s not in out: out.append(s)
    return out


# ---------- editions: the image holds four copies of the game, in this order ----------
def namespace(n): return n.split('::')[0] if '::' in n else '(global)'


ED_RANGE = {}
for f, o in owner.items():
    ns = namespace(o)
    lo, hi = ED_RANGE.get(ns, (f, f))
    ED_RANGE[ns] = (min(lo, f), max(hi, f))


# ---------- what the port already knows: addresses quoted in its own sources ----------
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
NOTES = []                                      # (address, file)
for sub in ('port/app/src/main/cpp', 'lua/scripts', 'lua/src', 'ff', 'eid-mod'):
    for dp, dn, fn in os.walk(os.path.join(ROOT, sub)):
        for f in fn:
            if not f.endswith(('.c', '.h', '.lua', '.inc', '.S')): continue
            try:
                txt = open(os.path.join(dp, f), errors='replace').read()
            except OSError:
                continue
            for m in re.finditer(r'\b0x([0-9a-fA-F]{5,6})\b', txt):
                a = int(m.group(1), 16)
                if T0 <= a < T1: NOTES.append((a, f))
NOTES.sort()


# ---------- features: which part of the game a function belongs to ----------
FEATURES = [
    ('Touch controls', r'touch|TouchOverlay|Analog|iOS_Buttons'),
    ('Minimap', r'minimap|Minimap'),
    ('Menus and UI screens', r'main menu|BackSelect|gfx/ui/(?!ui_|minimap)|Menu|menu'),
    ('HUD (hearts, items, charges)', r'HUD|gfx/ui/ui_|Hearts|hearts|Charge|charge bar'),
    ('Save data, options, achievements', r'PersistentGameData|Checksum|options|achievement|Achievement|save|Save'),
    ('Level generation and rooms', r'LevelGenerator|RoomConfig|Room type|GetRandomRoom|Seeds|StageID|invalid room|Level::|stage|rooms\.xml|special room'),
    ('Grid entities (doors, rocks, spikes)', r'GridEntity|gfx/grid|pressureplate|PressurePlate|Door|door'),
    ('Players, characters, costumes', r'Entity_Player|[Cc]ostume|Player|player|gfx/characters|Baby Skin'),
    ('Items, pickups, pools, pills, cards', r'Pickup|ollectible|rinket|[Pp]ill|[Cc]ard|ItemPool|Pool %s|Shop|shop|Slot|slot machine'),
    ('Enemies and bosses', r'gfx/monsters|[Bb]oss|NPC|[Cc]hampion|Delirium|Entity_NPC|Mother|Mega Satan'),
    ('Tears, lasers, bombs, knives, projectiles', r'Tear|Projectile|Laser|Bomb|Knife|rimstone|Weapon'),
    ('Familiars', r'Familiar|Familiars|familiar'),
    ('Effects and particles', r'Effect|Particle|gfx/Effects|gfx/effects|Entity_Effect'),
    ('Animation / sprite system (ANM2)', r'ANM2|Animation|AnmCache|anm2|Spritesheet|Layer IDs|interpolation'),
    ('Audio and music', r'Music|Sound|SFX|audio|Audio|Crossfade'),
    ('Input and controllers', r'Controller|Action |Input|joystick|Joystick|keyboard|Keyboard|bindings'),
    ('Cutscenes and video', r'Cutscene|theora|Video|video|ending|Ending|credits|Credits'),
    ('Store / purchases (cut out of the port)', r'Purchase|Product|AppStore|Restore'),
    ('Challenges, daily run, seeds', r'hallenge|Daily|daily|seed|Seed'),
    ('Co-op and multiplayer slots', r'Co-player|co-op|Join|join'),
    ('Debug console and logging', r'[Dd]ebug|[Cc]onsole|Assertion|assert|\[warn\]'),
    ('Rendering, shaders, textures', r'[Ss]hader|Surface|Render|render|[Tt]exture|RenderTarget|GL|opengl|framebuffer'),
    ('File / system / memory', r'could not open|fopen|Out of memory|filesystem|path'),
]
FEAT_RE = [(n, re.compile(r)) for n, r in FEATURES]


def func_features(i):
    sc = Counter()
    text = ' | '.join(fstrings(i))
    o = owner.get(FUNCS[i])
    if o: text += ' | ' + o.split('::')[-1]
    for n, rx in FEAT_RE:
        k = len(rx.findall(text))
        if k: sc[n] += k
    return sc


# ---------- tokens: what a function talks about ----------
def tokens(i):
    out = set()
    for s in fstrings(i):
        m = re.match(r'^\[?\w*\]?\s*(?:\w+ )?(\w{3,}(?:::\w+)+)', s)
        if m:
            out.add(m.group(1).split('::')[0] + '::')
            continue
        if s.startswith('gfx/'):
            parts = s.split('/')
            out.add('/'.join(parts[:3]) if len(parts) > 3 else s.rsplit('.', 1)[0])
            continue
        if re.match(r'^[A-Za-z][\w .:%/-]{5,}$', s) and ' ' in s:
            out.add(' '.join(s.split()[:3]))
    return out


def block_rows(lo, hi, step):
    rows = []
    i = 0
    while i < len(FUNCS) and FUNCS[i] < lo: i += 1
    start = lo
    while start < hi:
        end = min(start + step, hi)
        j = i
        tok, own, n, feat = Counter(), Counter(), 0, Counter()
        while j < len(FUNCS) and FUNCS[j] < end:
            n += 1
            for t in tokens(j): tok[t] += 1
            feat.update(func_features(j))
            if FUNCS[j] in owner: own[owner[FUNCS[j]].split('::')[-1] if '::' in owner[FUNCS[j]] else owner[FUNCS[j]]] += 1
            j += 1
        import bisect
        lo_i, hi_i = bisect.bisect_left(NOTES, (start, '')), bisect.bisect_left(NOTES, (end, ''))
        nf = Counter(f for _, f in NOTES[lo_i:hi_i])
        rows.append((start, end, n, tok.most_common(5), own.most_common(3), nf.most_common(3), feat))
        i, start = j, end
    return rows


LANDMARKS = [
    ('0x88fcbc', 'Game::Spawn(game, type, variant, pos*, vel*, spawner, subtype, seed): creates every entity'),
    ('0x82bc6c', 'Entity base constructor / init (sets position, velocity, collision class defaults)'),
    ('0x82b424', 'Entity base object constructor'),
    ('0x8494b8', 'Tear Update (vtable 0xa90a40 slot 4); ctor 0x848740; Tear flags at +0x418, Height +0x400'),
    ('0x677fd0', 'Projectile Update (vtable 0xa8dc68); init 0x677c00; flags u64 at +0x428'),
    ('0x624140', 'Bomb Update (vtable 0xa8d330); ctor/init 0x623e00; fuse +0x400, damage +0x408'),
    ('0x7e3e00', 'Laser Update (vtable 0xa90178); init 0x7dbf84; angle setter 0x7dad38; timeout +0x5b0'),
    ('0x727704', 'Knife Update (vtable 0xa8ea70); init 0x726be8'),
    ('0x63c1fc', 'Effect Update (vtable 0xa8d4c0), 112 KB: the biggest function; one case per effect variant'),
    ('0x68bd3c', 'NPC Update (vtable 0xa8dd60)'),
    ('0x6825bc', 'NPC MakeChampion(npc, seed, colour, again)'),
    ('0x689070', 'NPC Morph(npc, type, variant, subtype, champion)'),
    ('0x4ff060', 'Player AddCostume(player, item, 0); RemoveCostume 0x4ff5c4'),
    ('0x515178', 'Player AddPill; ForceAddPillEffect 0x87b440 (pool at Game+0x242c0)'),
    ('0x4f08d0', 'Player AddSoulCharge; AddBloodCharge 0x4f04c4'),
    ('0x6daa44', 'Level SetStage(game, stage, type)'),
    ('0x6d03a4', 'Level GetPlanetariumChance'),
    ('0x59de50', 'Room FindFreePickupSpawnPosition(room, pos*, step, avoidActive, allowPits)'),
    ('0x5c6148', 'Room ScreenWrapPosition'),
    ('0x59a070', 'Room PlayMusic'),
    ('0x5390f8', 'Player SwapActiveItems'),
    ('0x88d310', 'Game End(game, int)'),
    ('0x6ed3b0', 'HUD: player draw, called unconditionally from the Game render near 0x88ea90'),
    ('0x89ec38', 'Sprite PlayOverlay; SetOverlayFrame 0x89ee7c; core set main 0x89e8b4 / overlay 0x89ecc0'),
    ('0x77e028', 'Challenges menu draw; confirm 0x77dcdc'),
    ('0x8bee5c', 'Vector assign (dst, src)'),
    ('0x7f1c24', 'RNG-style float in [0,1) helper used by the entity constructors'),
    ('0xabec34', 'edition word (Repentance when set)'),
    ('0xac3b90', 'global holding the Game object pointer (4278 code refs; Game+0x25c40 player manager, Game+0x242c0 pill pool)'),
    ('0xac2428', 'Repentance manager (global); Game+0x1cf400 GameStateFlags, Game+0x215f0 level state flags'),
    ('0x8dab18', 'dead body of the purchase check: the port\'s trampolines live in 0x8dab18..0x8dab9f (all taken)'),
]


def hexs(a): return '0x%x' % a


def main():
    out = []
    w = out.append
    w('# Image map: where everything is in the game binary\n')
    w('Generated by `tools/imgmap.py` from the iOS Repentance image (the Mach-O arm64 binary, 11.8 MB, with all four engines in it). Addresses are image offsets '
      '(vmaddr - 0x100000000), the numbers every tool in `tools/` uses. Do not edit by hand: re-run the tool.\n')
    w('## 1. Mach-O layout\n')
    w('| segment / section | start | size | what it holds |')
    w('|---|---|---|---|')
    what = {
        '__text': 'all code: game, engine, libs linked in (%d functions)' % len(FUNCS),
        '__stubs': 'import stubs (libc, libc++, ObjC runtime, frameworks)', '__objc_stubs': 'objc_msgSend stubs',
        '__init_offsets': 'static initialiser offsets', '__objc_methlist': 'ObjC method lists',
        '__gcc_except_tab': 'C++ exception tables (LSDA), one per function that has cleanups',
        '__objc_classname': 'ObjC class names', '__objc_methname': 'ObjC selector names', '__objc_methtype': 'ObjC type encodings',
        '__const': 'read-only data: vtables, typeinfo, float/double constants, tables', '__cstring': 'C strings (anm2 paths, animation names, texts, formats)',
        '__ustring': 'UTF-16 strings', '__unwind_info': 'compact unwind', '__eh_frame': 'eh_frame', '__got': 'imports (GOT)',
        '__cfstring': 'CFString constants', '__objc_classlist': 'ObjC classes', '__data': 'writable globals (managers, singletons, option tables)',
        '__common': 'zero-initialised globals', '__bss': 'zero-initialised globals',
    }
    for n, va, vs, fo, fs in segs:
        w('| **%s** | %s | %s | |' % (n, hexs(va), hexs(vs)))
        for sn_, sec, sa, ss, sfo in sects:
            if sn_ == n:
                w('| &nbsp;&nbsp;%s | %s | %s | %s |' % (sec, hexs(sa), hexs(ss), what.get(sec, '')))
    w('')
    # function size stats
    sizes = [func_end(i) - FUNCS[i] for i in range(len(FUNCS))]
    w('## 2. Functions\n')
    w('%d functions in `__text` (from LC_FUNCTION_STARTS). Median %d bytes, %d over 4 KB, largest %s (%d bytes).\n' % (
        len(FUNCS), sorted(sizes)[len(sizes) // 2], sum(1 for s in sizes if s > 4096),
        hexs(FUNCS[sizes.index(max(sizes))]), max(sizes)))
    w('Largest 25:\n')
    w('| function | bytes | owner | first strings |')
    w('|---|---|---|---|')
    for i in sorted(range(len(FUNCS)), key=lambda i: -sizes[i])[:25]:
        w('| %s | %d | %s | %s |' % (hexs(FUNCS[i]), sizes[i], owner.get(FUNCS[i], ''), ', '.join('`%s`' % s for s in fstrings(i)[:3])))
    w('')
    # classes
    w('## 3. C++ classes (RTTI)\n')
    w('%d classes have a typeinfo; %d of them a vtable. "own" = virtual slots the class overrides or adds. '
      'Method span = lowest..highest own virtual function, which for most classes is the translation unit.\n' % (
          len(classes), sum(1 for c in classes.values() if c['slots'])))
    w('| class | base | vtable | slots | own | method span |')
    w('|---|---|---|---|---|---|')
    for c in sorted(classes.values(), key=lambda c: min(c['own']) if c['own'] else 1 << 60):
        if not c['slots']: continue
        b = classes.get(c['base_ti'])
        sp = (hexs(min(c['own'])) + '..' + hexs(max(c['own']))) if c['own'] else ''
        w('| %s | %s | %s | %d | %d | %s |' % (fullname(c), fullname(b) if b else '', hexs(c['vt']), len(c['slots']), len(c['own']), sp))
    w('')
    # editions
    w('## 4. The four editions and the engine\n')
    w('The image is not one game: it holds the Rebirth, Afterbirth, Afterbirth+ and Repentance engines one after the '
      'other, then the shared engine (KAGE) and the video library. The shell/start-up code is first. '
      'Repentance is the one that runs (`CLAUDE.md`: the edition word is at `image+0xabec34`); the older copies are '
      'dead weight but patches must cover them when a function is shared in shape.\n')
    w('| part | from | to | size | note |')
    w('|---|---|---|---|---|')
    order = sorted(ED_RANGE.items(), key=lambda kv: kv[1][0])
    _seq = [(k, v) for k, v in order if k not in ('(global)',)]
    for n_, (k, (lo, hi)) in enumerate(_seq):
        ED_RANGE[k] = (lo, _seq[n_ + 1][1][0] if n_ + 1 < len(_seq) else T1)
    order = sorted(ED_RANGE.items(), key=lambda kv: kv[1][0])
    w('| shell / start-up | %s | %s | %d | KageViewInterface, option loading, first strings |' % (hexs(T0), hexs(min(v[0] for k, v in ED_RANGE.items() if k != '(global)')), min(v[0] for k, v in ED_RANGE.items() if k != '(global)') - T0))
    for k, (lo, hi) in order:
        if k in ('(global)',): continue
        w('| %s | %s | %s | %d | classes owned: %d |' % (k, hexs(lo), hexs(hi), hi - lo, sum(1 for o in owner.values() if namespace(o) == k)))
    w('')
    w('## 5. Block map\n')
    w('Fixed-size blocks; "talks about" lists the strings its functions reference, grouped (`X::` = a logging prefix such as '
      '`[warn] ANM2::`, `gfx/...` = an asset directory, else the first words of a message); "classes" = vtable-owned '
      'functions in the block. Repentance (the live code) is cut in 16 KB blocks, the rest in 64 KB.\n')
    rep = ED_RANGE['IsaacRepentance']
    parts = [('Start-up and shell', T0, order[0][1][0] if order[0][0] != 'KAGE' else T0, 0x10000)]
    pl = []
    ed_sorted = [(k, v) for k, v in order if k in ('IsaacRebirth', 'IsaacAfterbirth', 'IsaacAfterbirthPlus', 'IsaacRepentance', 'KAGE', 'theoraplayer')]
    prev = ed_sorted[0][1][0]
    pl.append(('Shell and start-up', T0, prev, 0x4000))
    for n_, (k, (lo, hi)) in enumerate(ed_sorted):
        hi = ed_sorted[n_ + 1][1][0] if n_ + 1 < len(ed_sorted) else T1     # an edition runs up to the next one's first function
        ED_RANGE[k] = (lo, hi)
        pl.append((k, lo, hi, 0x4000 if k == 'IsaacRepentance' else 0x10000))
    FEAT_RANGES = defaultdict(list)                  # feature -> [(lo, hi, edition)]
    for name, lo, hi, step in pl:
        w('### %s (%s..%s)\n' % (name, hexs(lo), hexs(hi)))
        w('| block | funcs | feature (guess) | talks about | classes | port notes (file: refs) |')
        w('|---|---|---|---|---|---|')
        last = None
        for a_, b_, n, tk, ow, nf, feat in block_rows(lo, hi, step):
            if n == 0: continue
            prim = None
            if feat:
                top = [f for f, _ in feat.most_common(2)]
                ft = top[0] + (' / ' + top[1] if len(top) > 1 and feat[top[1]] * 2 >= feat[top[0]] else '')
                last = prim = top[0]
            else:
                ft = ('~ ' + last) if last else ''
                prim = last
            if prim: FEAT_RANGES[(name, prim)].append((a_, b_))
            w('| %s..%s | %d | %s | %s | %s | %s |' % (hexs(a_), hexs(b_), n, ft, ', '.join('`%s`' % t[:36] for t, _ in tk), ', '.join(o for o, _ in ow), ', '.join('%s: %d' % (f, c) for f, c in nf)))
        w('')
    w('## 5b. Feature index of the live code (Repentance)\n')
    w('Which address ranges implement which feature, from the block map above (consecutive blocks of one feature are merged). '
      'A feature has several ranges because the compiler lays code out by source file, not by feature. Guesses come from the '
      'strings and class names inside each block; a block marked `~` had no strings and takes its neighbour\'s feature.\n')
    w('| feature | total | ranges |')
    w('|---|---|---|')
    byf = defaultdict(list)
    for (ed, f), rs in FEAT_RANGES.items():
        if ed != 'IsaacRepentance': continue
        merged_ = []
        for lo_, hi_ in sorted(rs):
            if merged_ and merged_[-1][1] == lo_: merged_[-1][1] = hi_
            else: merged_.append([lo_, hi_])
        byf[f] = merged_
    for f, rs in sorted(byf.items(), key=lambda kv: -sum(h - l for l, h in kv[1])):
        w('| %s | %d KB | %s |' % (f, sum(h - l for l, h in rs) // 1024, ', '.join('%s-%s' % (hexs(l), hexs(h)) for l, h in rs[:40]) + (' ...' if len(rs) > 40 else '')))
    w('')
    w('## 6. Data: the most used globals\n')
    w('Writable globals (`__data`, `__common`, `__bss`) read or written through adrp+ldr/str, most used first. '
      '`[0xac2428]` is the Repentance manager, `[0xac1768]` the AB+ one (CLAUDE.md).\n')
    w('| address | section | code refs | port notes |')
    w('|---|---|---|---|')
    secn = lambda a: next((x[1] for x in sects if x[2] <= a < x[2] + x[3]), '')
    for a_, n in DREF.most_common(60):
        nf = Counter(f for ad, f in NOTES if ad == a_)
        w('| %s | %s | %d | %s |' % (hexs(a_), secn(a_), n, ', '.join(f for f, _ in nf.most_common(3))))
    w('')
    w('## 7. Landmarks measured in this port\n')
    w('Functions and fields the port or the Lua layer already relies on. Each is from a measurement, not a guess.\n')
    w('| address | what |')
    w('|---|---|')
    for a_, t in LANDMARKS:
        w('| %s | %s |' % (a_, t))
    w('')
    open(sys.argv[1] if len(sys.argv) > 1 else 'IMAGE-MAP.md', 'w').write('\n'.join(out))
    print(len(FUNCS), 'functions', len(classes), 'classes')


main()
