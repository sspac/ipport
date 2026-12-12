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
import imgmap_hooks  # noqa: E402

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
# classes whose RTTI the string scan missed but whose vtables the port has measured (lua_hooks.c, ffoffsets.h, session notes)
MANUAL_VT = {0xa90a40: 'IsaacRepentance::Entity_Tear', 0xa8d330: 'IsaacRepentance::Entity_Bomb', 0xa90178: 'IsaacRepentance::Entity_Laser',
             0xa8ea70: 'IsaacRepentance::Entity_Knife', 0xa8d4c0: 'IsaacRepentance::Entity_Effect', 0xa8dc68: 'IsaacRepentance::Entity_Projectile',
             0xa8dd60: 'IsaacRepentance::Entity_NPC', 0xa8e760: 'IsaacRepentance::Entity_Pickup', 0xa904b0: 'IsaacRepentance::Entity_Familiar',
             0xa8c0b8: 'IsaacRepentance::Entity_Player'}
have = {c.get('vt') for c in classes.values()}
for _vt, _nm in MANUAL_VT.items():
    if _vt in have: continue
    _slots = []
    while True:
        _t = R.get(_vt + 8 * len(_slots))
        if _t is None or not (T0 <= _t < T1): break
        _slots.append(_t)
    classes[-_vt] = {'name': _nm, 'raw': _nm, 'ti': -_vt, 'base_ti': None, 'vt': _vt, 'slots': _slots}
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


# ---------- features: which part of the game a function belongs to ----------
FEATURES = [
    ('Touch controls', r'touch|TouchOverlay|Analog|iOS_Buttons'),
    ('Minimap', r'minimap|Minimap'),
    ('Menus and UI screens', r'main menu|BackSelect|gfx/ui/(?!ui_|minimap)|Menu|menu'),
    ('HUD (hearts, items, charges)', r'HUD|gfx/ui/ui_|hearts bar|charge bar|ChargeBar'),
    ('Save data, options, achievements', r'PersistentGameData|Checksum|options|achievement|Achievement|save|Save'),
    ('Level generation and rooms', r'LevelGenerator|RoomConfig|Room type|GetRandomRoom|Seeds|StageID|invalid room|Level::|stage|rooms\.xml|special room'),
    ('Grid entities (doors, rocks, spikes)', r'GridEntity|gfx/grid|pressureplate|PressurePlate|Door|door'),
    ('Players, characters, costumes', r'Entity_Player|[Cc]ostume|gfx/characters|Baby Skin|Player::|player config|Player Manager'),
    ('Items, pickups, pools, pills, cards', r'Pickup|ollectible|rinket|[Pp]ill|ItemPool|Pool %s|Shop|shop|slot machine|Entity_Slot'),
    ('Enemies and bosses', r'gfx/monsters|[Bb]oss|NPC|[Cc]hampion|Delirium|Entity_NPC|Mother|Mega Satan'),
    ('Tears, lasers, bombs, knives, projectiles', r'Tear|Projectile|Laser|Bomb|Knife|rimstone|Weapon'),
    ('Familiars', r'Familiar|Familiars|familiar'),
    ('Effects and particles', r'Effect|Particle|gfx/Effects|gfx/effects|Entity_Effect'),
    ('Animation / sprite system (ANM2)', r'ANM2|Animation|AnmCache|anm2|Spritesheet|Layer IDs|interpolation'),
    ('Audio and music', r'Music|Sound|SFX|audio|Audio|Crossfade'),
    ('Input and controllers', r'Controller|Action |Input|joystick|Joystick|keyboard|Keyboard|bindings'),
    ('Cutscenes and video', r'Cutscene|theora|Video|video|ending|Ending|credits|Credits'),
    ('Store / purchases (cut out of the port)', r'Purchase|Product|AppStore|Restore'),
    ('Challenges, daily run, seeds', r'hallenge|Daily|daily run|Seeds::|Seed:|seed %'),
    ('Co-op and multiplayer slots', r'Co-player|co-op|Co-op|coop'),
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


# ---------- call graph, final feature per function, names ----------
import bisect  # noqa: E402


def fn_index(addr):
    """index of the function containing addr (None outside __text)"""
    if not (T0 <= addr < T1): return None
    return bisect.bisect_right(FUNCS, addr) - 1


CALLEES = defaultdict(set)
CALLERS = defaultdict(set)
for _i, _t in fcalls.items():
    for _a in _t:
        _j = fn_index(_a)
        if _j is not None and _j != _i and FUNCS[_j] == _a:
            CALLEES[_i].add(_j); CALLERS[_j].add(_i)

GENERIC = {'Debug console and logging', 'File / system / memory', 'Animation / sprite system (ANM2)', 'Rendering, shaders, textures'}
FEAT_OF, FEAT_HOW = {}, {}
for _i in range(len(FUNCS)):
    sc = func_features(_i)
    if sc:
        spec = Counter({k: v for k, v in sc.items() if k not in GENERIC}) or sc
        FEAT_OF[_i] = spec.most_common(1)[0][0]
        FEAT_HOW[_i] = 'class' if FUNCS[_i] in owner and not fstr.get(_i) else 'strings'


def _spread(rounds, nbrs, how):
    for _ in range(rounds):
        add = {}
        for i in range(len(FUNCS)):
            if i in FEAT_OF: continue
            c = Counter(FEAT_OF[j] for j in nbrs.get(i, ()) if j in FEAT_OF and FEAT_OF[j] not in GENERIC)
            if c:
                f, n = c.most_common(1)[0]
                if n * 2 > sum(c.values()) or len(c) == 1: add[i] = f
        for i, f in add.items():
            FEAT_OF[i] = f; FEAT_HOW[i] = how
        if not add: break


# first: the nearest labelled functions on both sides inside the same 4 KB, i.e. the same source file
for i in range(len(FUNCS)):
    if i in FEAT_OF: continue
    near = [FEAT_OF[j] for j in range(max(0, i - 3), min(len(FUNCS), i + 4)) if j in FEAT_OF and abs(FUNCS[j] - FUNCS[i]) < 0x1000]
    if near:
        FEAT_OF[i] = Counter(near).most_common(1)[0][0]; FEAT_HOW[i] = 'neighbours'

_spread(2, CALLEES, 'callees')
_spread(1, CALLERS, 'callers')
CLASS_FEATURE = [('Entity_Player', 'Players, characters, costumes'), ('Entity_NPC', 'Enemies and bosses'), ('Entity_Tear', 'Tears, lasers, bombs, knives, projectiles'),
                 ('Entity_Bomb', 'Tears, lasers, bombs, knives, projectiles'), ('Entity_Laser', 'Tears, lasers, bombs, knives, projectiles'),
                 ('Entity_Knife', 'Tears, lasers, bombs, knives, projectiles'), ('Entity_Projectile', 'Tears, lasers, bombs, knives, projectiles'),
                 ('Entity_Effect', 'Effects and particles'), ('Entity_Pickup', 'Items, pickups, pools, pills, cards'), ('Entity_Slot', 'Items, pickups, pools, pills, cards'),
                 ('Entity_Familiar', 'Familiars'), ('GridEntity_', 'Grid entities (doors, rocks, spikes)')]
NAME_FEATURE = [('Game::', 'Game loop, run state, spawning'), ('Room::', 'Level generation and rooms'), ('Level::', 'Level generation and rooms'),
                ('Player::', 'Players, characters, costumes'), ('Pickup::', 'Items, pickups, pools, pills, cards'), ('ItemPool::', 'Items, pickups, pools, pills, cards'),
                ('Input::', 'Input and controllers')]
ROLE = {0: 'destructor', 1: 'deleting destructor', 2: 'Init', 4: 'Update', 6: 'Render', 9: 'TakeDamage', 23: 'HandleCollision'}
NAME = {}
for _c in classes.values():
    for _k, _t in enumerate(_c['slots']):
        if _t in NAME or use[_t] != 1: continue
        _entity = _c['name'].split('::')[-1].startswith(('Entity_', 'GridEntity_'))
        NAME[_t] = '%s::%s' % (_c['name'], ROLE[_k] if _entity and _k in ROLE else 'vslot%d' % _k)
for _a, _n in imgmap_hooks.hook_names().items():
    NAME[_a] = _n
for _a, _n in NAME.items():
    _i = fn_index(_a)
    if _i is None: continue
    for _k, _f in CLASS_FEATURE + NAME_FEATURE:
        if _k in _n:
            FEAT_OF[_i] = _f; FEAT_HOW[_i] = 'class'
            break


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


def hexs(a): return '0x%x' % a


ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
import imgdeep  # noqa: E402
EXTRA = imgdeep.run(globals())


# ---------- editions: the image holds four copies of the game, in this order ----------
def namespace(n): return n.split('::')[0] if '::' in n else '(global)'


ED_RANGE = {}
for f, o in owner.items():
    ns = namespace(o)
    lo, hi = ED_RANGE.get(ns, (f, f))
    ED_RANGE[ns] = (min(lo, f), max(hi, f))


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
            if j in FEAT_OF and FEAT_HOW[j] in ('strings', 'class'): feat[FEAT_OF[j]] += 1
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
    w('## 5c. How the feature labels were made\n')
    w('Each function gets a feature from (1) the strings it references and (2) the class that owns it when it is a virtual method '
      '(confidence `strings` / `class`). The block map and this index use ONLY those. `IMAGE-FUNCTIONS.csv` also carries '
      'labels spread from the call graph (`callees`, `callers`) and from the nearest labelled functions in the same source file '
      '(`neighbours`); those are weaker and are marked as such. Functions with no label at all are pure numeric/logic code with no strings or class.\n')
    nl_ = Counter(FEAT_HOW.get(i, 'none') for i in range(len(FUNCS)))
    w('Coverage of the %d functions: %s.\n' % (len(FUNCS), ', '.join('%s %d' % (k, v) for k, v in nl_.most_common())))
    ho = EXTRA['holdout']
    w('Deeper passes (`tools/imgdeep.py`) added: %d function names from vtable stores (constructors/destructors), %d from the game\'s own log strings, '
      '%d from names the port already gave, %d thunks to library calls, %d trivial getters/setters/constants named by shape, and %d features from the libraries a function calls. '
      'The remaining functions stay `sub_<address>`; the binary carries no symbols.\n' % (EXTRA['ctors'], EXTRA['log_names'], EXTRA['port_names'], EXTRA['thunks'], EXTRA['shape_names'], EXTRA['lib_features']))
    w('**Accuracy of the spread labels.** Test: hide 20%% of the directly labelled functions (%d of them), run the same spreading, compare with the hidden truth. '
      'Call graph (callees then callers): %d of %d correct (%.0f%%). Nearest labelled neighbours in the same source file: %d of %d correct (%.0f%%). '
      'So `callees`/`callers` labels are right about as often as the first number says, and `neighbours` as often as the second; the `strings` and `class` labels are not tested by this.\n' % (
          ho['hidden'], ho['graph_hit'], ho['graph_tot'], 100. * ho['graph_hit'] / max(1, ho['graph_tot']), ho['near_hit'], ho['near_tot'], 100. * ho['near_hit'] / max(1, ho['near_tot'])))
    w('## 5d. Companion files\n')
    w('| file | what |')
    w('|---|---|')
    w('| `IMAGE-FUNCTIONS.csv` | all %d functions: name and where it came from, feature and confidence, callers, callees, imports, strings |' % len(FUNCS))
    w('| `IMAGE-IMPORTS.csv` | all %d library stubs with the number of functions that call each |' % len(EXTRA['stubs']))
    w('| `IMAGE-GLOBALS.csv` | all %d writable globals the code touches: readers, writers, access widths, main feature, port files that cite them |' % len(EXTRA['globals']))
    w('| `IMAGE-STRUCTS.md` | inferred field maps of every class with a vtable |')
    w('| `IMAGE-VTABLES.md` | every vtable slot by slot |')
    w('')
    w('## 6. Data sections\n')
    w('Classification of each 8-byte word of `__const` and `__data` using the pointer fixups: `vtable` (inside a known vtable), `fnptr` (points into code), '
      '`strptr`, `dataptr`, `raw` (numbers: float tables, ints, string bytes, jump tables). Runs of 4 or more function pointers that are not vtables are listed: those are dispatch tables (handlers, callbacks) and usually mark a place worth reading.\n')
    for sec, kinds, runs_ in EXTRA['datamap']:
        w('**%s %s** (%s, %d KB): %s\n' % (sec[0], sec[1], hexs(sec[2]), sec[3] // 1024, ', '.join('%s %d KB' % (k, v // 1024) for k, v in kinds.most_common())))
        tabs = [(a_, b_) for a_, b_, k in runs_ if k == 'fnptr' and b_ - a_ >= 32]
        if tabs:
            w('| fn-pointer table | entries | first entries point to |')
            w('|---|---|---|')
            for a_, b_ in tabs[:60]:
                tg = [NAME.get(R[x], hexs(R[x])) for x in range(a_, min(b_, a_ + 24), 8)]
                w('| %s | %d | %s |' % (hexs(a_), (b_ - a_) // 8, ', '.join(tg[:3])))
            if len(tabs) > 60: w('\n(%d more tables)' % (len(tabs) - 60))
        w('')
    w('## 6b. Data: the most used globals\n')
    w('Writable globals (`__data`, `__common`, `__bss`) read or written through adrp+ldr/str, most used first. '
      '`[0xac2428]` is the Repentance manager, `[0xac1768]` the AB+ one (CLAUDE.md).\n')
    w('| address | section | code refs | port notes |')
    w('|---|---|---|---|')
    secn = lambda a: next((x[1] for x in sects if x[2] <= a < x[2] + x[3]), '')
    for a_, n in DREF.most_common(60):
        nf = Counter(f for ad, f in NOTES if ad == a_)
        w('| %s | %s | %d | %s |' % (hexs(a_), secn(a_), n, ', '.join(f for f, _ in nf.most_common(3))))
    w('')
    w('## 7. Hook points: where the Lua layer attaches to the game\n')
    w('This is the part to read before adding a callback. Every row is a place where the port already patches the binary; '
      'the next section lists which `MC_*` callbacks have one and which still need a new hook.\n')
    hs, _defs = imgmap_hooks.hooks_section()
    w(hs)
    w('')
    w('### 7.1 Callbacks: raised or missing\n')
    cs_, miss_ = imgmap_hooks.callbacks_section()
    w(cs_)
    w('')
    w('### 7.2 How to find and add a hook point\n')
    w('1. Find a string the feature prints or loads (a log message, an `.anm2` path, an animation name) in `__cstring` '
      '(`IMAGE-FUNCTIONS.csv` has the strings of every function; search it, or `python3 -P tools/xref.py ADDRESS`).\n'
      '2. `tools/xref.py` gives the function that builds that string; `tools/callers.py` its callers. The caller chain up to '
      'a vtable method (section 3) or a function in section 7 gives the entry point.\n'
      '3. Check the signature by reading the arguments at the call sites (`tools/dis.py ADDR N`) before hooking.\n'
      '4. Prefer a vtable slot (entity classes: slot 4 Update, 6 Render, 9 TakeDamage, 23 HandleCollision) over patching code; '
      'otherwise chain a function start as `lua_hooks.c chain_start` does: the first four words are moved to a continuation page, '
      'and only if none is PC-relative. A hook takes five words and must not sit inside a jump-table block (`CLAUDE.md`).\n'
      '5. Runtime patches need `mprotect` and `__builtin___clear_cache`.\n')
    w('## 8. Measured entity layouts\n')
    w('Field offsets the port and the Lua layer rely on (`lua/scripts/20_entity.lua`; every offset has its evidence in the comments there). '
      'All entity structs start with the Entity base.\n')
    w(imgmap_hooks.struct_section())
    w('## 9. Landmarks measured in this port\n')
    w('Functions and fields the port or the Lua layer already relies on. Each is from a measurement, not a guess.\n')
    w('| address | what |')
    w('|---|---|')
    for a_, t in LANDMARKS:
        w('| %s | %s |' % (a_, t))
    w('')
    open(sys.argv[1] if len(sys.argv) > 1 else 'IMAGE-MAP.md', 'w').write('\n'.join(out))
    # ---- IMAGE-FUNCTIONS.csv ----
    import csv
    ed_of = lambda a: next((k for k, (lo, hi) in sorted(ED_RANGE.items(), key=lambda kv: kv[1][0]) if lo <= a < hi and k != '(global)'), 'shell')
    base_dir = os.path.dirname(os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else 'IMAGE-MAP.md'))
    with open(os.path.join(base_dir, 'IMAGE-FUNCTIONS.csv'), 'w', newline='') as fh:
        cw = csv.writer(fh)
        cw.writerow(['address', 'end', 'bytes', 'part', 'name', 'name_source', 'feature', 'confidence', 'callers', 'callees', 'imports', 'strings'])
        for i, f in enumerate(FUNCS):
            cw.writerow([hexs(f), hexs(func_end(i)), func_end(i) - f, ed_of(f).replace('Isaac', ''), NAME.get(f, 'sub_%x' % f), NAME_SRC.get(f, ''),
                         FEAT_OF.get(i, ''), FEAT_HOW.get(i, 'none'), len(CALLERS.get(i, ())), len(CALLEES.get(i, ())),
                         ' '.join(n for n, _ in EXTRA['stubcalls'].get(i, Counter()).most_common(4)),
                         ' | '.join(x[:60] for x in fstrings(i)[:3])])
    # ---- IMAGE-IMPORTS.csv ----
    callers_of_import = defaultdict(set)
    for i, c in EXTRA['stubcalls'].items():
        for n in c: callers_of_import[n].add(i)
    with open(os.path.join(base_dir, 'IMAGE-IMPORTS.csv'), 'w', newline='') as fh:
        cw = csv.writer(fh)
        cw.writerow(['stub', 'import', 'functions_calling'])
        for a_, n in sorted(EXTRA['stubs'].items()):
            cw.writerow([hexs(a_), n, len(callers_of_import.get(n, ()))])
    # ---- IMAGE-GLOBALS.csv ----
    with open(os.path.join(base_dir, 'IMAGE-GLOBALS.csv'), 'w', newline='') as fh:
        cw = csv.writer(fh)
        cw.writerow(['address', 'section', 'readers', 'writers', 'access', 'main_feature', 'port_files', 'example_writers'])
        secn_ = lambda a: next((x[1] for x in sects if x[2] <= a < x[2] + x[3]), '')
        for a_, r in sorted(EXTRA['globals'].items()):
            fc = Counter(FEAT_OF[i] for i in (r['r'] | r['w']) if i in FEAT_OF and FEAT_OF[i] not in GENERIC)
            nf = Counter(f for ad, f in NOTES if ad == a_)
            ex = ' '.join(NAME.get(FUNCS[i], 'sub_%x' % FUNCS[i]) for i in sorted(r['w'])[:3])
            cw.writerow([hexs(a_), secn_(a_), len(r['r']), len(r['w']), ' '.join('%s%d' % kv for kv in r['kinds'].most_common(3)),
                         fc.most_common(1)[0][0] if fc else '', ' '.join(f for f, _ in nf.most_common(3)), ex])
    # ---- IMAGE-STRUCTS.md ----
    fnames = imgmap_hooks.field_names()
    st = ['# Field maps of the classes (inferred from the code)\n',
          'For every class that has a vtable: each offset its virtual methods and constructor access through `this` (offsets from 0x20), with the '
          'width the code uses (`f32` float, `f64` double, `i32`/`i64` integers or pointers, `u8`, `u16`, `vec16` 16-byte copy), how many loads (`ld`) and stores (`st`) '
          'there are, and `0` in the init column when the constructor stores zero. "known name" comes from the measured tables in `lua/scripts/20_entity.lua`. '
          'Width is what the code does, not a declared type: an `i32` may be a float moved through a w register, a pointer is `i64`. '
          'Offsets below 0x3f0 in entity classes are the shared Entity base.\n']
    for c, tot, nfun in sorted(EXTRA['structs'], key=lambda t: t[0]['name']):
        short = c['name'].split('::')[-1].replace('Entity_', '').replace('GridEntity_', 'Grid')
        names_ = dict(fnames.get('Entity', {})); names_.update(fnames.get(short, {}))
        st.append('## %s  (vtable %s, %d functions scanned)\n' % (c['name'], hexs(c['vt']), nfun))
        st.append('| offset | width | ld | st | init | known name |')
        st.append('|---|---|---|---|---|---|')
        for off in sorted(tot):
            r = tot[off]
            if r['ld'] + r['st'] < 2 and off not in names_: continue
            st.append('| 0x%x | %s | %d | %d | %s | %s |' % (off, '/'.join(k for k, _ in r['w'].most_common(2)), r['ld'], r['st'], r['init'] or '', names_.get(off, '')))
        st.append('')
    open(os.path.join(base_dir, 'IMAGE-STRUCTS.md'), 'w').write('\n'.join(st))
    # ---- IMAGE-VTABLES.md ----
    vt = ['# Vtables of the image\n', 'Every class with a vtable: slot number, function address, and whether the slot is the base class\'s (inherited) or the class\'s own. '
          'Slot roles known for entity classes: 4 Update, 6 Render, 9 TakeDamage, 23 HandleCollision (measured, `lua_hooks.c`); 2 is the init the constructor path calls. '
          'Generated by `tools/imgmap.py`.\n']
    for c in sorted(classes.values(), key=lambda c: c['vt'] if 'vt' in c else 1 << 60):
        if not c['slots']: continue
        b_ = classes.get(c['base_ti'])
        vt.append('## %s  (vtable %s%s)\n' % (c['name'], hexs(c['vt']), ', base ' + b_['name'] if b_ else ''))
        vt.append('| slot | function | own | role |')
        vt.append('|---|---|---|---|')
        for k, t in enumerate(c['slots']):
            bs = b_['slots'] if b_ else []
            own = 'own' if (k >= len(bs) or bs[k] != t) else 'inherited'
            vt.append('| %d | %s | %s | %s |' % (k, hexs(t), own, ROLE.get(k, '') if c['name'].split('::')[-1].startswith(('Entity_', 'GridEntity_')) else ''))
        vt.append('')
    open(os.path.join(base_dir, 'IMAGE-VTABLES.md'), 'w').write('\n'.join(vt))
    print(len(FUNCS), 'functions', len(classes), 'classes')


main()
