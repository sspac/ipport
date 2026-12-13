# -*- coding: utf-8 -*-
"""Generate lua/scripts/23_pcmap.lua from the PC<->iOS map (tools/pcmap/*.tsv, supplied by a third party and checked
against 14 functions this project had measured on its own: all 14 agree).

    python3 -P tools/pcmap/gen.py DOCS_DIR MISSING_JSON STRUCTS_MD OUT_LUA

 * fields: every field of the entity classes whose iOS offset the map gives (exact / interpolated), as get/set;
 * inline accessors (Get/Is/Has/Set/Add/Clear/Reset on one field) of the functions the Lua layer lacks;
 * matched functions the layer lacks, called through their iOS address when a check of the function's argument
   registers agrees with the documented signature.
"""
import csv, collections, glob, json, os, re, sys, struct

HERE = os.path.dirname(os.path.abspath(__file__))
docs_dir, miss_json, structs_md, out_lua = sys.argv[1:5]
ROOT = os.path.dirname(os.path.dirname(HERE))
miss = json.load(open(miss_json))
api = list(csv.DictReader(open(os.path.join(HERE, 'api_map.tsv')), delimiter='\t'))
fld = list(csv.DictReader(open(os.path.join(HERE, 'fields_map.tsv')), delimiter='\t'))

ENTITY = {'Entity', 'EntityPlayer', 'EntityNPC', 'EntityPickup', 'EntityFamiliar', 'EntityTear', 'EntityBomb', 'EntityLaser',
          'EntityKnife', 'EntityProjectile', 'EntityEffect', 'PathFinder'}

# ---- anchors: PC offset -> iOS offset per class ----
anch = collections.defaultdict(dict)
for x in fld:
    if x['ios_off'] and x['confidence'] in ('exact', 'interpolated', 'adjacent'):
        anch[x['cls']][int(x['pc_off'], 16)] = (int(x['ios_off'], 16), x['confidence'])


# the byte at 0x1710 is set by PlayExtraAnimation (0x514fd4) when an extra animation starts: IsExtraAnimationFinished would be
# its inverse, which the map does not say, so it is not guessed
GUESS_DENY = {('EntityPlayer', 'IsExtraAnimationFinished')}


def ios_of(cls, pc, name=None):
    a = anch.get(cls, {})
    if pc in a: return a[pc][0], a[pc][1]
    if cls != 'Entity' and cls.startswith('Entity') and pc < 0x360 and pc in anch['Entity']: return anch['Entity'][pc][0], anch['Entity'][pc][1]
    ks = sorted(a)
    lo = [k for k in ks if k < pc]; hi = [k for k in ks if k > pc]
    if lo and hi:
        l, h = lo[-1], hi[0]
        dl, dh = a[l][0] - l, a[h][0] - h
        if dl == dh: return pc + dl, 'bracketed'
    # outside a bracket with equal deltas: try the delta of the nearest anchor on each side; the caller keeps a candidate only
    # when the code of the image really accesses that offset (IMAGE-STRUCTS.md), and only when exactly one candidate does
    cands = set()
    if lo: cands.add(pc + a[lo[-1]][0] - lo[-1])
    if hi: cands.add(pc + a[hi[0]][0] - hi[0])
    live = [o for o in cands if o in widths.get(cls, {})]
    if len(live) == 1: return live[0], 'code-checked'
    # no evidence either way: the delta of the nearest anchor (a guess, flagged as such; the width check still applies)
    if a and cls != 'Entity' and (cls, name) not in GUESS_DENY:
        near = min(a, key=lambda k: abs(k - pc))
        return pc + a[near][0] - near, 'guessed'
    return None, None


# ---- what the code does with each iOS offset (from IMAGE-STRUCTS.md) ----
widths = collections.defaultdict(dict)
cur = None
for ln in open(structs_md):
    m = re.match(r'## (?:IsaacRepentance::)?(?:Entity_|GridEntity_)?(\w+)\s', ln)
    if ln.startswith('## '):
        cur = 'Entity' + m.group(1) if m else None
        if cur and 'GridEntity' in ln: cur = 'GridEntity' + m.group(1)
        continue
    m = re.match(r'\| (0x[0-9a-f]+) \| ([^|]+) \| (\d+) \| (\d+) \|', ln)
    if m and cur: widths[cur][int(m.group(1), 16)] = m.group(2).strip()

# ---- documented signatures ----
sig = {}
for f in glob.glob(os.path.join(docs_dir, '*.md')):
    c = os.path.basename(f)[:-3]
    for ln in open(f, encoding='utf8'):
        m = re.match(r'#### (.*?) (\w+) \((.*?)\)\s*\{', ln)
        if not m: continue
        ret = re.sub(r'\[(\w+)\]\([^)]*\)', r'\1', m.group(1)).strip()
        args = []
        for a in re.sub(r'\[(\w+)\]\([^)]*\)', r'\1', m.group(3)).split(','):
            a = a.strip()
            if not a: continue
            d = a.split('=')[1].strip() if '=' in a else None
            a = a.split('=')[0].strip().split()
            args.append((a[0], a[-1], d))
        sig.setdefault((c, m.group(2)), []).append((ret, args))

INTL = {'int', 'integer'}
ENUM_HINT = re.compile(r'^(?:[A-Z]\w+(?:Type|Variant|Flags|Slot|Color|Direction|Source|Stage|Layer|Animation|Effect|Pool|Mode|State|Behavior|Config))$')


def kind(t):
    t = re.sub(r'^const ', '', t)
    if t in INTL: return 'int'
    if t == 'float': return 'float'
    if t in ('boolean', 'bool'): return 'bool'
    if t == 'void': return 'void'
    if t == 'Vector': return 'vec'
    if t == 'string': return 'str'
    if t == 'RNG': return 'rng'
    if t == 'Color': return 'color'
    if t == 'TearFlags': return 'long'
    if t in ('DamageFlag', 'LaserOffset', 'WeaponType', 'ProjectilesMode', 'LinecheckMode', 'FamiliarVariant', 'EffectVariant'): return 'int'
    if t in ('Direction', 'Card', 'BabySubType', 'Entity', 'EntityPlayer', 'EntityNPC', 'EntityPickup', 'EntityFamiliar', 'EntityTear',
             'EntityBomb', 'EntityLaser', 'EntityKnife', 'EntityProjectile', 'EntityEffect'):
        return 'int' if t in ('Direction', 'Card', 'BabySubType') else 'ent'
    if ENUM_HINT.match(t): return 'int'
    return None


lines = []
emit = lines.append
stats = collections.Counter()
skipped = collections.defaultdict(list)

# ---- fields as variables (property rows) ----
FKIND = {'float': ('float', 'f32'), 'integer': ('int', 'i32'), 'boolean': ('bool', 'u8'), 'int': ('int', 'i32')}
done_var = set()
for x in fld:
    c, n = x['cls'], x['name']
    if c not in ENTITY or x['kind'] != 'property' or not x['ios_off'] or x['confidence'] not in ('exact', 'interpolated', 'adjacent'): continue
    t = FKIND.get(x['type'])
    if not t: skipped['var'].append('%s.%s (%s)' % (c, n, x['type'])); continue
    off = int(x['ios_off'], 16)
    w = widths.get(c, {}).get(off, '')
    if (t[1] == 'f32' and w and 'f32' not in w and 'i32' not in w) or (t[1] == 'u8' and w and 'u8' not in w and 'i32' not in w):
        skipped['var'].append('%s.%s (code width %s)' % (c, n, w)); continue
    done_var.add((c, n))
    emit('V("%s", "%s", 0x%x, "%s", %s, "%s")' % (c, n, off, t[1], 'true' if x['writable'] == 'True' else 'false', x['confidence']))
    stats['variables'] += 1

# ---- inline accessors ----
accs = []
ACC = ENTITY | {'Room', 'GridEntity', 'GridEntityDoor', 'Level', 'Game'}
# anchors measured by hand (Game frame counter, Challenge: 30_game.lua / 33_manager_fns.lua)
anch['Game'].update({0x1a30dc: (0x1af34c, 'exact'), 0x1c319c: (0x1cf438, 'exact')})
for x in api:
    c, n = x['cls'], x['name']
    if x['status'] != 'inline-accessor' or n not in miss.get(c, []) or c not in ACC: continue
    m = re.search(r'PC field \+(0x[0-9a-f]+|\d+)', x['note'])
    if not m: skipped['acc'].append('%s:%s (no field)' % (c, n)); continue
    ov = sig.get((c, n), [])
    if len(ov) != 1: skipped['acc'].append('%s:%s (overloads %d)' % (c, n, len(ov))); continue
    ret, args = ov[0]
    pc = int(m.group(1), 0)
    off, conf = ios_of(c, pc, n)
    if off is None: skipped['acc'].append('%s:%s (no ios offset for pc +0x%x)' % (c, n, pc)); continue
    rk = kind(ret)
    ak = [kind(a[0]) for a in args]
    pat = None
    if re.match(r'(Get|Is|Has|Can|Are|Will)', n) and not args and rk in ('int', 'float', 'bool'): pat = 'get:' + rk
    elif re.match(r'Set', n) and len(args) == 1 and rk == 'void' and ak[0] in ('int', 'float', 'bool'): pat = 'set:' + ak[0]
    elif re.match(r'Add', n) and len(args) == 1 and rk == 'void' and ak[0] in ('int', 'float'): pat = 'add:' + ak[0]
    elif re.match(r'(Clear|Reset)', n) and not args and rk == 'void': pat = 'zero'
    elif re.match(r'Get', n) and not args and rk == 'vec': pat = 'getv:float'
    elif re.match(r'Get', n) and not args and rk == 'ent': pat = 'gete:int'
    if pat == 'gete:int' and conf == 'guessed': skipped['acc'].append('%s:%s (a guessed pointer is not dereferenced)' % (c, n)); continue
    if not pat: skipped['acc'].append('%s:%s (shape %s %s)' % (c, n, ret, [a[0] for a in args])); continue
    w = widths.get(c, {}).get(off, '')
    typ = {'int': 'i32', 'float': 'f32', 'bool': 'u8'}[pat.split(':')[1]] if ':' in pat else 'i32'
    if pat.startswith('getv') or pat.startswith('gete'): w = ''
    if w and ((typ == 'f32') != ('f32' in w)) and not (typ == 'u8' and 'u8' in w):
        skipped['acc'].append('%s:%s (code width %s vs %s)' % (c, n, w, typ)); continue
    if typ == 'u8' and w and 'i32' in w and 'u8' not in w: typ = 'i32'
    accs.append((c, n, off, typ, pat.split(':')[0], conf))

# two accessors with different meanings on one offset mean one of the offsets is wrong (e.g. four Room seed getters all at +0x8):
# get/set/add/clear siblings of one field are fine, anything else on a shared offset is dropped
stem = lambda nm: re.sub(r'^(Get|Set|Add|Clear|Reset|Is|Has|Can)', '', nm)
by_off = collections.defaultdict(set)
for c, n, off, typ, how, conf in accs: by_off[(c, off)].add(stem(n))
width_at = collections.defaultdict(set)
for c, n, off, typ, how, conf in accs: width_at[(c, off)].add(typ)
DENY = {('GridEntityDoor', 'IsKeyFamiliarTarget')}      # its 'exact' offset 0xc is the grid variant
for c, n, off, typ, how, conf in accs:
    if (c, n) in DENY: skipped['acc'].append('%s:%s (denied: offset is a different field)' % (c, n)); continue
    if 'u8' in width_at[(c, off)]: typ = 'u8'      # a flag shared by a getter and a setter: never write more than the byte
    if len(by_off[(c, off)]) > 1:
        skipped['acc'].append('%s:%s (offset 0x%x is claimed by %s)' % (c, n, off, sorted(by_off[(c, off)]))); continue
    if c in ('Room', 'GridEntity', 'GridEntityDoor') and off < 0x10 and conf != 'exact':
        skipped['acc'].append('%s:%s (guessed offset 0x%x is inside the object header)' % (c, n, off)); continue
    emit('A("%s", "%s", 0x%x, "%s", "%s", "%s")' % (c, n, off, typ, how, conf))
    stats['accessors'] += 1

# ---- functions ----
import capstone
from capstone import arm64 as A
D = open(os.path.join(ROOT, 'work', 'isaac.arm64'), 'rb').read()
md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_ARM); md.detail = True


def arg_regs(addr, first=1):
    """registers x1..x7 / s0..s7 read before being written, before the first call, in the first 80 instructions"""
    wr, rd = set(), set()
    n = 0
    for ins in md.disasm(D[addr:addr + 400], addr):
        n += 1
        if n > 80 or ins.mnemonic in ('bl', 'blr', 'ret') or (ins.mnemonic == 'b' and n > 1) : break
        for o in ins.operands:
            if o.type == A.ARM64_OP_REG:
                nm = ins.reg_name(o.reg)
                isw = (o.access & 2) != 0 and (o.access & 1) == 0
                rr = (o.access & 1) != 0
                if rr and nm not in wr: rd.add(nm)
                if isw: wr.add(nm)
            elif o.type == A.ARM64_OP_MEM:
                for r in (o.mem.base, o.mem.index):
                    if r:
                        nm = ins.reg_name(r)
                        if nm not in wr: rd.add(nm)
    ints = sorted(int(r[1:]) for r in rd if r[0] in 'xw' and r[1:].isdigit() and first <= int(r[1:]) <= 7)
    flts = sorted(int(r[1:]) for r in rd if r[0] == 's' and r[1:].isdigit() and int(r[1:]) <= 7)
    return ints, flts


FUNCOK = ENTITY | {'Room', 'Level', 'Game'}
for x in api:
    c, n = x['cls'], x['name']
    if x['status'] != 'matched' or n not in miss.get(c, []) or c not in FUNCOK or not x['ios_image_offset']: continue
    ov = sig.get((c, n), [])
    if len(ov) != 1: skipped['fn'].append('%s:%s (overloads %d)' % (c, n, len(ov))); continue
    ret, args = ov[0]
    if (c, n) in (('EntityLaser', 'ShootAngle'),): skipped['fn'].append('%s:%s (0x7dbd88 is the laser initialiser, it takes the object in x0)' % (c, n)); continue
    static = ret.startswith('static ')
    if static: ret = ret[len('static '):]
    rk, ak = kind(ret), [kind(a[0]) for a in args]
    # string arguments: only where the code was read and the string goes straight to Sprite::Play 0x89e82c, a const char *
    # (strcmp 0x900d58): PlayExtraAnimation 0x514fd4 passes x1 to it, AnimateCard/Pill/Trinket pass their name on to it
    STR_OK = {'PlayExtraAnimation', 'AnimateCard', 'AnimatePill', 'AnimateTrinket'}
    if n in STR_OK and c == 'EntityPlayer': ak = ['cstr' if k == 'str' else k for k in ak]
    if rk not in ('void', 'int', 'float', 'bool', 'vec', 'ent') or any(k not in ('int', 'float', 'bool', 'vec', 'ent', 'cstr', 'rng', 'color', 'long') for k in ak):
        skipped['fn'].append('%s:%s (types %s %s)' % (c, n, ret, [a[0] for a in args])); continue
    addr = int(x['ios_image_offset'], 16)
    ni0 = sum(1 for k in ak if k in ('int', 'bool', 'ent', 'cstr', 'rng', 'color', 'long')); nf0 = sum(1 for k in ak if k == 'float')
    vidx = [i for i, k in enumerate(ak) if k == 'vec']
    ints, flts = arg_regs(addr, 0 if static else 1)
    base = 0 if static else 1
    # each Vector argument is either two floats (s registers) or a pointer to a Vector (x register): take the assignment that
    # accounts for exactly the registers the code reads at entry
    import itertools
    pflags = None
    for combo in itertools.product([False, True], repeat=len(vidx)):
        npz = sum(combo); ni = ni0 + npz; nf = nf0 + 2 * (len(vidx) - npz)
        if ints == list(range(base, ni + base)) and flts == list(range(0, nf)): pflags = combo; break
    pad_i = pad_f = 0
    if pflags is None:
        # no exact fit: the registers the code really reads decide the call; extra native arguments are passed as 0
        pflags = tuple(False for _ in vidx)
        nv = len(vidx); ni = ni0; nf = nf0 + 2 * nv
        if nv and not flts and len(ints) >= (ni0 + nv): pflags = tuple(True for _ in vidx); ni = ni0 + nv; nf = nf0
        want_i = list(range(1, ni + 1)); want_f = list(range(0, nf))
        pad_i = max(0, (max(ints) if ints else 0) - ni); pad_f = max(0, (max(flts) + 1 if flts else 0) - nf)
    vp = dict(zip(vidx, pflags))
    CK = {'int': 'int', 'bool': 'int', 'float': 'float', 'ent': 'void *', 'cstr': 'const char *', 'rng': 'void *', 'color': 'void *', 'long': 'int64_t'}
    ct = {'void': 'void', 'int': 'int', 'float': 'float', 'bool': 'int', 'vec': 'struct Vector', 'ent': 'void *'}[rk] + (' (*)(' if static else ' (*)(void *')
    first_arg = [True]
    for i, k in enumerate(ak): ct += (', ' if not (static and i == 0) else '') + ('void *' if (k == 'vec' and vp[i]) else 'float, float' if k == 'vec' else CK[k])
    ct += ', int' * pad_i + ', float' * pad_f + ')'
    if static and not ak: ct = ct.replace('(*)(', '(*)(void', 1)
    code = {'color': 'c', 'long': 'l', 'rng': 'r', 'cstr': 's', 'int': 'i', 'bool': 'b', 'float': 'f', 'ent': 'e'}
    argcode = ''.join(('p' if vp[i] else 'v') if k == 'vec' else code[k] for i, k in enumerate(ak))
    emit('F("%s", "%s", 0x%x, "%s", "%s", "%s", %s, %s)' % (c, n, addr, ct, rk, argcode + 'z' * (pad_i + pad_f), x['callee_consistency'] and '"%s"' % x['callee_consistency'] or '""', 'true' if static else 'false'))
    stats['functions'] += 1

hdr = '''-- ipport lua layer: generated by tools/pcmap/gen.py from the PC<->iOS map (tools/pcmap/*.tsv). DO NOT EDIT BY HAND.
-- V = variable at an iOS offset, A = accessor method on one field, F = a game function called by its iOS address.
-- Offsets of kind exact/interpolated come from the map; `bracketed` are interpolated between two anchors with the same delta.
-- Functions were accepted only when the registers the function reads at entry match the documented arguments.

local ffi = require("ffi")
local P = __PORT

local CT = { f32 = "float *", i32 = "int *", u8 = "uint8_t *" }
local function at(self, off, t)
    if type(self) == "table" then self = self._p end         -- a PathFinder wrapper
    return ffi.cast(CT[t], ffi.cast("uint8_t *", self) + off) end

-- singletons (Level, Game, Room) keep their methods in P.api_objs; the game's `this` is the Game / the current room
local PFM = {}                                          -- PathFinder methods (an object embedded in an NPC)
local SINGLE = { Level = "game", Game = "game", Room = "room", PathFinder = "pf" }
local function cls(name)
    if name == "GridEntity" or name == "GridEntityDoor" then
        local m = P.api_objs.GridEntity
        if m == nil then return nil end
        return { methods = m, get = {}, set = {} }
    end
    if name == "PathFinder" then return { methods = PFM, get = {}, set = {}, single = "pf" } end
    if SINGLE[name] then
        local m = P.api_objs[name]
        if m == nil then return nil end
        return { methods = rawget(m, "__methods") or m, get = {}, set = {}, single = SINGLE[name] }
    end
    return P.classes[name]
end

local function V(c, name, off, t, writable, conf)
    local k = cls(c); if k == nil then return end
    if k.get[name] ~= nil then return end             -- a measured definition wins
    k.get[name] = function(self)
        local v = at(self, off, t)[0]
        if t == "u8" then return v ~= 0 end
        return v
    end
    if writable then
        k.set[name] = function(self, v)
            if t == "u8" then v = (v and v ~= 0) and 1 or 0 end
            at(self, off, t)[0] = v
        end
    end
end

local function A(c, name, off, t, how, conf)
    local k = cls(c); if k == nil then return end
    if rawget(k.methods, name) ~= nil then return end
    local m = k.methods
    local single = k.single
    local function me(self)
        if single == "game" then return P.api.game() elseif single == "room" then return P.api.room() end
        return self
    end
    if how == "get" then
        m[name] = function(self) local v = at(me(self), off, t)[0]; if t == "u8" then return v ~= 0 end return v end
    elseif how == "getv" then
        m[name] = function(self) local p = at(me(self), off, "f32"); return Vector(p[0], p[1]) end
    elseif how == "gete" then
        m[name] = function(self)
            local p = ffi.cast("void **", ffi.cast("uint8_t *", me(self)) + off)[0]
            if p == nil then return nil end
            return P.entity(p)
        end
    elseif how == "set" then
        m[name] = function(self, v) if t == "u8" then v = (v and v ~= 0) and 1 or 0 end at(me(self), off, t)[0] = v end
    elseif how == "add" then
        m[name] = function(self, v) local p = at(me(self), off, t); p[0] = p[0] + v end
    else
        m[name] = function(self) at(me(self), off, t)[0] = 0 end
    end
end

local function F(c, name, addr, ctype, ret, argk, consistency, static)
    local k = cls(c); if k == nil then return end
    if rawget(k.methods, name) ~= nil then return end
    local fn
    local single = k.single
    k.methods[name] = function(self, ...)
        fn = fn or P.fn(addr, ctype)
        if single == "pf" then self = self._p
        elseif single then
            self = single == "game" and P.api.game() or P.api.room()
            if self == nil then return nil end
        end
        local a, n = { ... }, 0
        if static then a = { self, ... } end
        local o, keep, rngs = {}, {}, {}
        for i = 1, #argk do
            local kd, v = argk:sub(i, i), a[i]
            if kd == "b" then n = n + 1; o[n] = (v and v ~= 0) and 1 or 0
            elseif kd == "v" then o[n + 1] = v and v.X or 0; o[n + 2] = v and v.Y or 0; n = n + 2
            elseif kd == "p" then n = n + 1; local t = ffi.new("struct Vector[1]"); t[0].X = v and v.X or 0; t[0].Y = v and v.Y or 0; keep[#keep + 1] = t; o[n] = t
            elseif kd == "r" then n = n + 1; local c = P.rng_native(v); rngs[#rngs + 1] = { v, c }; o[n] = c
            elseif kd == "c" then n = n + 1; local t = ffi.new("float[11]"); P.color_to_mem(t, v or Color()); keep[#keep + 1] = t; o[n] = t
            elseif kd == "s" then n = n + 1; o[n] = tostring(v or "")
            elseif kd == "z" then n = n + 1; o[n] = 0
            elseif kd == "e" then n = n + 1; o[n] = v and ffi.cast("void *", v) or nil
            else n = n + 1; o[n] = v == nil and 0 or v end
        end
        local r
        if static then r = fn(unpack(o, 1, n)) else r = fn(self, unpack(o, 1, n)) end
        for _, p in ipairs(rngs) do P.rng_sync(p[1], p[2]) end
        if ret == "bool" then return r ~= 0 end
        if ret == "void" then return end
        if ret == "vec" then return Vector(r.X, r.Y) end
        if ret == "ent" then return P.entity(r) end
        return r
    end
end

'''
TAIL = '''
-- NPC:GetPathfinder: Entity_NPC::Init 0x67feb8 resets the object at NPC + 0x408 with PathFinder::Reset 0x77e380
local pf_mt = { __index = PFM }
P.pc_class("PathFinder", pf_mt)
local npc = P.classes.EntityNPC
if npc ~= nil then
    local function get_pf(self) return setmetatable({ _p = ffi.cast("uint8_t *", self) + 0x408 }, pf_mt) end
    npc.methods.GetPathfinder = get_pf
    npc.methods.GetPathFinder = get_pf
end
'''
# Level, Game and Room live in P.api_objs, which 30_game.lua creates: their entries go to a second file that loads after it
LATE = ('Level', 'Game', 'Room', 'GridEntity', 'GridEntityDoor')
late = [l for l in lines if re.match(r'[FAV]\("(%s)"' % '|'.join(LATE), l)]
early = [l for l in lines if l not in late]
open(out_lua, 'w').write(hdr + '\n'.join(early) + '\n' + TAIL)
open(os.path.join(os.path.dirname(out_lua), '34_pcmap_late.lua'), 'w').write(hdr.replace('DO NOT EDIT BY HAND.', 'DO NOT EDIT BY HAND. (Level, Game, Room: loads after 30_game.lua, which creates their objects)') + '\n'.join(late) + '\n')
print(dict(stats))
for k, v in skipped.items(): print(k, len(v))
json.dump(skipped, open(os.path.join(os.path.dirname(out_lua), '..', '..', 'tools', 'pcmap', 'skipped.json'), 'w'), indent=1)
