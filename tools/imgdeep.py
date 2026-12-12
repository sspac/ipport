# -*- coding: utf-8 -*-
"""Deeper passes of the image map (called by imgmap.py with its namespace): what the binary says about itself.

 1. imports: every stub in __stubs resolved to the library function it calls; thunks named after them
 2. constructors and destructors: functions that store a class's vtable pointer
 3. names from the game's own log strings ("[warn] ANM2::GetNullFrame ...")
 4. names the port already gave (#define FN_*, landmarks)
 5. trivial functions by shape (getters, setters, constants, tail calls)
 6. features from the libraries a function calls (GL, audio, file, GameController...)
 7. field maps per class (offset, width, reads, writes, constructor initial value) -> IMAGE-STRUCTS.md
 8. data map of __const/__data (vtables, typeinfo, pointer tables, literals) and a CSV of every global
 9. a hold-out test of the feature labelling (hide 20% of the direct labels, spread, count hits)
"""
import bisect
import os
import random
import re
import struct
import sys
from collections import Counter, defaultdict

import capstone
from capstone import arm64 as A


def run(g):
    D, FUNCS, T0, T1 = g['D'], g['FUNCS'], g['T0'], g['T1']
    sects, hexs = g['sects'], g['hexs']
    fn_index, func_end = g['fn_index'], g['func_end']
    NAME, FEAT_OF, FEAT_HOW, owner, classes = g['NAME'], g['FEAT_OF'], g['FEAT_HOW'], g['owner'], g['classes']
    R, RINV, NOTES = g['R'], g['RINV'], g['NOTES']
    fstrings = g['fstrings']
    NAME_SRC = g.setdefault('NAME_SRC', {})
    for a in NAME: NAME_SRC[a] = 'vtable/hook'
    extra = {}

    # ---------- 1. imports ----------
    stub = next(s for s in sects if s[1] == '__stubs')
    got_names = {}
    fx = None
    _p = 32
    for _ in range(struct.unpack_from('<I', D, 16)[0]):
        _c, _sz = struct.unpack_from('<II', D, _p)
        if _c == 0x80000034: fx = struct.unpack_from('<I', D, _p + 8)[0]
        _p += _sz
    _h = struct.unpack_from('<7I', D, fx)
    _imports, _symbols = fx + _h[2], fx + _h[3]

    class gotname:                                   # same lookup as tools/gotname.py (which runs on import)
        @staticmethod
        def bind_at(vaddr):
            v = struct.unpack_from('<Q', D, vaddr)[0]
            if not (v >> 63): return None
            rec = struct.unpack_from('<I', D, _imports + 4 * (v & 0xFFFFFF))[0]
            off = rec >> 9
            e = D.find(b'\0', _symbols + off)
            return D[_symbols + off:e].decode()
    md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_ARM)
    md.detail = True
    STUBS = {}                                   # stub address -> import name
    for a in range(stub[2], stub[2] + stub[3], 12):
        ins = list(md.disasm(D[a:a + 12], a))
        if len(ins) == 3 and ins[0].mnemonic == 'adrp' and ins[1].mnemonic == 'ldr':
            page = ins[0].operands[1].imm - 0x100000000 if ins[0].operands[1].imm >= 0x100000000 else ins[0].operands[1].imm
            slot = page + ins[1].operands[1].mem.disp
            try:
                nm = gotname.bind_at(slot)
            except Exception:
                nm = None
            STUBS[a] = nm or '?'
    # objc stubs (objc_msgSend variants): selector stubs
    ostub = next(s for s in sects if s[1] == '__objc_stubs')
    extra['stubs'] = STUBS

    # ---------- one pass over the code ----------
    VT = {c['vt']: c for c in classes.values() if 'vt' in c and c['slots']}
    refs = defaultdict(set)                      # function index -> resolved adrp+add addresses
    stubcalls = defaultdict(Counter)             # function index -> Counter(import name)
    insn_n = Counter()
    body = {}                                    # small functions: list of (mnemonic, op_str)
    page = {}
    cur = -1
    for x in g['md'].disasm(D[T0:T1], T0):
        a = x.address
        if cur + 1 < len(FUNCS) and a >= FUNCS[cur + 1]:
            while cur + 1 < len(FUNCS) and a >= FUNCS[cur + 1]: cur += 1
            page = {}
        if cur < 0: continue
        insn_n[cur] += 1
        if insn_n[cur] <= 10:
            body.setdefault(cur, []).append((x.mnemonic, x.op_str, a))
        m, o = x.mnemonic, x.op_str
        if m == 'adrp':
            r, v = o.split(', ')
            page[r] = int(v.lstrip('#'), 16)
        elif m == 'add' and o.count('#') == 1:
            p = o.split(',')
            if p[0] in page and p[1].strip() == p[0]:
                ad = page[p[0]] + int(o.split('#')[1], 16)
                page[p[0]] = ad
                refs[cur].add(ad)
        elif m == 'bl' or m == 'b':
            t = int(o.lstrip('#'), 16)
            if t in STUBS: stubcalls[cur][STUBS[t]] += 1
    n_import_calls = sum(1 for i in stubcalls if stubcalls[i])
    # thunks: <= 3 instructions ending in a branch to a stub
    thunk = 0
    for i, ins in body.items():
        if insn_n[i] <= 4 and ins and ins[-1][0] in ('b',):
            t = int(ins[-1][1].lstrip('#'), 16)
            if t in STUBS and FUNCS[i] not in NAME:
                NAME[FUNCS[i]] = 'thunk_' + STUBS[t].lstrip('_'); NAME_SRC[FUNCS[i]] = 'thunk'; thunk += 1
    extra['imports_used'] = n_import_calls
    extra['thunks'] = thunk

    # ---------- 2. constructors / destructors ----------
    ctor = 0
    for i, rs in refs.items():
        f = FUNCS[i]
        if f in NAME: continue
        for r in rs:
            c = VT.get(r)
            if c is None: continue
            kind = 'destructor' if (f in c['slots'][:2]) else 'ctor_or_dtor'
            if insn_n[i] < 14 and kind != 'destructor' and False: continue
            NAME[f] = '%s::%s' % (c['name'], kind); NAME_SRC[f] = 'vtable store'; ctor += 1
            break
    extra['ctors'] = ctor

    # ---------- 3. names from log strings ----------
    log_re = re.compile(r'(?<![\w:])([A-Z][A-Za-z0-9_]+)::([A-Za-z_][A-Za-z0-9_]+)')
    logn = 0
    for i in range(len(FUNCS)):
        f = FUNCS[i]
        if f in NAME: continue
        cand = Counter()
        for s in fstrings(i):
            for m in log_re.finditer(s):
                cand[m.group(1) + '::' + m.group(2)] += 1
        if cand:
            nm, _ = cand.most_common(1)[0]
            NAME[f] = nm + ('' if len(cand) == 1 else '?'); NAME_SRC[f] = 'log string'; logn += 1
    extra['log_names'] = logn

    # ---------- 4. names the port gave ----------
    port_names = 0
    ROOT = g['ROOT']
    seen = {}
    for sub in ('port/app/src/main/cpp', 'lua/src', 'lua/scripts', 'ff'):
        for dp, dn, fn in os.walk(os.path.join(ROOT, sub)):
            for fnm in fn:
                if not fnm.endswith(('.c', '.h', '.lua')): continue
                txt = open(os.path.join(dp, fnm), errors='replace').read()
                for m in re.finditer(r'#define\s+(FN_\w+|\w*_FN|\w+_ADDR)\s+\(?(0x[0-9a-fA-F]{5,6})\)?', txt):
                    a = int(m.group(2), 16)
                    if T0 <= a < T1: seen.setdefault(a, (m.group(1), fnm))
    for a, (n, fnm) in seen.items():
        if a in FUNCS and (a not in NAME or NAME_SRC.get(a) in ('thunk', 'log string', 'vtable store')):
            NAME[a] = 'port:' + re.sub(r'^FN_', '', n).lower(); NAME_SRC[a] = 'port define (%s)' % fnm; port_names += 1
    extra['port_names'] = port_names

    # ---------- 5. trivial shapes ----------
    shape = 0
    for i, ins in body.items():
        f = FUNCS[i]
        if f in NAME or insn_n[i] > 6: continue
        ms = [(m, o) for m, o, _ in ins]
        nm = None
        if ms == [('ret', '')]: nm = 'nop_ret'
        elif len(ms) == 2 and ms[1][0] == 'ret':
            m0, o0 = ms[0]
            mm = re.match(r'([wxsd])0, \[x0(?:, #(0x[0-9a-f]+))?\]$', o0)
            if m0 == 'ldr' and mm: nm = 'get_%s_%s' % ({'w': 'i32', 'x': 'i64', 's': 'f32', 'd': 'f64'}[mm.group(1)], mm.group(2) or '0x0')
            elif m0 == 'ldrb' and re.match(r'w0, \[x0, #(0x[0-9a-f]+)\]$', o0): nm = 'get_u8_' + re.match(r'w0, \[x0, #(0x[0-9a-f]+)\]$', o0).group(1)
            elif m0 == 'mov' and re.match(r'w0, #', o0): nm = 'const_' + o0.split('#')[1]
            elif m0 == 'movz' or (m0 == 'mov' and o0.startswith('x0, #')): nm = 'const_' + o0.split('#')[1].split(',')[0]
        elif len(ms) == 2 and ms[0][0] in ('str', 'strb') and ms[1][0] == 'ret':
            mm = re.match(r'[wxsd]1, \[x0(?:, #(0x[0-9a-f]+))?\]$', ms[0][1])
            if mm: nm = 'set_%s_%s' % (ms[0][0], mm.group(1) or '0x0')
        elif ms and ms[-1][0] == 'b' and len(ms) <= 2:
            t = int(ms[-1][1].lstrip('#'), 16)
            if t not in STUBS: nm = 'tail_%x' % t
        if nm:
            NAME[f] = nm; NAME_SRC[f] = 'shape'; shape += 1
    extra['shape_names'] = shape

    # ---------- 6. features from libraries ----------
    LIBF = [
        ('Rendering, shaders, textures', r'^_?gl[A-Z]|^_?EAGL|CGContext|CGImage|^_?glUniform'),
        ('Audio and music', r'^_?(Audio|AU)[A-Z]|AVAudio|alc?[A-Z]|OpenAL|_?SLES'),
        ('Input and controllers', r'GC[A-Z]|GameController|CMMotion'),
        ('File / system / memory', r'^_?(fopen|fread|fwrite|fclose|fseek|open|read|write|stat|mkdir|unlink|rename|fsync)$'),
        ('Save data, options, achievements', r'GKAchievement|GKLocal|NSUserDefaults|iCloud'),
        ('Store / purchases (cut out of the port)', r'SKPayment|SKProduct|StoreKit'),
        ('Cutscenes and video', r'AVPlayer|AVAsset|MPMovie|theora'),
    ]
    libf = 0
    for i, c in stubcalls.items():
        if i in FEAT_OF and FEAT_HOW.get(i) in ('strings', 'class'): continue
        sc = Counter()
        for nm, k in c.items():
            for ft, rx in LIBF:
                if re.search(rx, nm): sc[ft] += k
        if sc:
            FEAT_OF[i] = sc.most_common(1)[0][0]; FEAT_HOW[i] = 'imports'; libf += 1
    extra['lib_features'] = libf

    # ---------- 7. field maps ----------
    structs = []
    # constructors by class: functions that reference the vtable
    ctors_of = defaultdict(list)
    for i, rs in refs.items():
        for r in rs:
            if r in VT: ctors_of[r].append(i)
    md2 = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_ARM)
    md2.detail = True
    NAMED = g.get('FIELD_NAMES', {})

    def accesses(f, end, this_regs=None):
        this = set(this_regs or {'x0'})
        acc = defaultdict(lambda: {'ld': 0, 'st': 0, 'w': Counter(), 'init': None})
        for ins in md2.disasm(D[f:end], f):
            t, ops = ins.mnemonic, ins.operands
            if t == 'mov' and len(ops) == 2 and ops[0].type == A.ARM64_OP_REG and ins.op_str.split(',')[1].strip() in this:
                this.add(ins.reg_name(ops[0].reg))
            if t.startswith(('ld', 'st')) and ops and any(o.type == A.ARM64_OP_MEM for o in ops):
                for k, o in enumerate(ops):
                    if o.type != A.ARM64_OP_MEM: continue
                    b = ins.reg_name(o.mem.base)
                    if b not in this or o.mem.index != 0 or o.mem.disp < 0x20: continue
                    reg = ins.reg_name(ops[0].reg) if ops[0].type == A.ARM64_OP_REG else '?'
                    kind = {'s': 'f32', 'd': 'f64', 'q': 'vec16', 'w': 'i32', 'x': 'i64'}.get(reg[:1], '?')
                    if t in ('ldrb', 'strb', 'ldrsb'): kind = 'u8'
                    elif t in ('ldrh', 'strh', 'ldrsh'): kind = 'u16'
                    elif t in ('ldp', 'stp') and reg[:1] in 'sdqwx':
                        kind = {'s': 'f32', 'd': 'f64', 'q': 'vec16', 'w': 'i32', 'x': 'i64'}[reg[:1]]
                    r = acc[o.mem.disp]
                    r['st' if t.startswith('st') else 'ld'] += 1
                    r['w'][kind] += 1
                    if t.startswith('st') and reg in ('wzr', 'xzr') and r['init'] is None: r['init'] = '0'
        return acc

    for vt, c in sorted(VT.items()):
        fs = set(t for t in c['slots'] if g['use'][t] == 1) | set(FUNCS[i] for i in ctors_of.get(vt, []))
        if not fs: continue
        tot = defaultdict(lambda: {'ld': 0, 'st': 0, 'w': Counter(), 'init': None})
        for f in fs:
            i = fn_index(f)
            if i is None or func_end(i) - f > 0x20000: continue
            for off, r in accesses(f, func_end(i)).items():
                t = tot[off]
                t['ld'] += r['ld']; t['st'] += r['st']; t['w'].update(r['w'])
                if t['init'] is None and r['init']: t['init'] = r['init']
        if tot: structs.append((c, tot, len(fs)))
    extra['structs'] = structs

    # ---------- 8. data map ----------
    dm = []
    ptr_runs = []
    ro = [s for s in sects if s[0] in ('__TEXT', '__DATA_CONST') and s[1] in ('__const',)] + [s for s in sects if s[1] in ('__data',)]
    vt_ranges = sorted((c['vt'], c['vt'] + 8 * len(c['slots'])) for c in classes.values() if 'vt' in c and c['slots'])
    ti_set = set(c['ti'] for c in classes.values() if c['ti'] > 0)
    for sec in ro:
        lo, hi = sec[2], sec[2] + sec[3]
        kinds = Counter()
        a = lo
        # walk in 8-byte words
        run_start, run_len, run_kind = None, 0, None
        out_runs = []
        while a < hi:
            if a in R:
                t = R[a]
                k = 'fnptr' if T0 <= t < T1 else ('strptr' if g['cstr_lo'] <= t < g['cstr_hi'] else 'dataptr')
            else:
                k = 'raw'
            vi = bisect.bisect_right(vt_ranges, (a, 1 << 62)) - 1
            if vi >= 0 and vt_ranges[vi][0] <= a < vt_ranges[vi][1]: k = 'vtable'
            if k == run_kind: run_len += 8
            else:
                if run_kind: out_runs.append((run_start, run_start + run_len, run_kind))
                run_start, run_len, run_kind = a, 8, k
            kinds[k] += 8
            a += 8
        if run_kind: out_runs.append((run_start, run_start + run_len, run_kind))
        dm.append((sec, kinds, out_runs))
    extra['datamap'] = dm

    # globals csv rows: address, refs, readers, writers, features, port notes
    gl = defaultdict(lambda: {'r': set(), 'w': set(), 'kinds': Counter()})
    cur = -1
    page = {}
    pure = set()
    for x in g['md'].disasm(D[T0:T1], T0):
        a = x.address
        if cur + 1 < len(FUNCS) and a >= FUNCS[cur + 1]:
            while cur + 1 < len(FUNCS) and a >= FUNCS[cur + 1]: cur += 1
            page = {}; pure = set()
        if cur < 0: continue
        m, o = x.mnemonic, x.op_str
        if m == 'adrp':
            r, v = o.split(', ')
            page[r] = int(v.lstrip('#'), 16); pure.add(r)
        elif m == 'add' and o.count('#') == 1:
            p = o.split(',')
            if p[0] in page and p[1].strip() == p[0]:
                page[p[0]] = page[p[0]] + int(o.split('#')[1], 16); pure.discard(p[0])
                ad = page[p[0]]
                if g['DATA0'] <= ad < g['DATA1']: gl[ad]['r'].add(cur)
        elif m[:3] in ('ldr', 'str') and '[x' in o:
            mm = re.search(r'\[(x\d+)(?:, #(0x[0-9a-f]+))?\]', o)
            if mm and mm.group(1) in page and mm.group(1) not in pure:
                ad = page[mm.group(1)]
                if g['DATA0'] <= ad < g['DATA1']:
                    gl[ad]['w' if m.startswith('str') else 'r'].add(cur)
                    gl[ad]['kinds'][o.split(',')[0][0] + ('b' if m.endswith('b') else '')] += 1
            elif mm and mm.group(1) in pure and mm.group(2):
                ad = page[mm.group(1)] + int(mm.group(2), 16)
                if g['DATA0'] <= ad < g['DATA1']:
                    gl[ad]['w' if m.startswith('str') else 'r'].add(cur)
                    gl[ad]['kinds'][o.split(',')[0][0] + ('b' if m.endswith('b') else '')] += 1
    extra['globals'] = gl

    # ---------- 9. hold-out test of the label spreading ----------
    direct = [i for i in range(len(FUNCS)) if FEAT_HOW.get(i) in ('strings', 'class') and FEAT_OF.get(i) not in g['GENERIC']]
    rnd = random.Random(7)
    hidden = set(rnd.sample(direct, max(1, len(direct) // 5)))
    known = {i: FEAT_OF[i] for i in direct if i not in hidden}
    CALLEES, CALLERS = g['CALLEES'], g['CALLERS']

    def spread_once(lab, nbrs):
        add = {}
        for i in range(len(FUNCS)):
            if i in lab: continue
            c = Counter(lab[j] for j in nbrs.get(i, ()) if j in lab)
            if c:
                f, n = c.most_common(1)[0]
                if n * 2 > sum(c.values()) or len(c) == 1: add[i] = f
        lab.update(add)
        return add
    lab = dict(known)
    spread_once(lab, CALLEES); spread_once(lab, CALLEES); spread_once(lab, CALLERS)
    hit = tot_ = 0
    for i in hidden:
        pass
    # hidden functions are "unlabelled" in lab, so give them the neighbour-spread label and compare
    lab2 = dict(known)
    for i in hidden: lab2.pop(i, None)
    lab2.update({})
    spread_once(lab2, CALLEES); spread_once(lab2, CALLEES); spread_once(lab2, CALLERS)
    for i in hidden:
        if i in lab2:
            tot_ += 1; hit += lab2[i] == FEAT_OF[i]
    near_hit = near_tot = 0
    for i in hidden:
        near = [known[j] for j in range(max(0, i - 3), min(len(FUNCS), i + 4)) if j in known and abs(FUNCS[j] - FUNCS[i]) < 0x1000]
        if near:
            near_tot += 1; near_hit += Counter(near).most_common(1)[0][0] == FEAT_OF[i]
    extra['holdout'] = {'hidden': len(hidden), 'graph_tot': tot_, 'graph_hit': hit, 'near_tot': near_tot, 'near_hit': near_hit}
    extra['refs'] = refs
    extra['stubcalls'] = stubcalls
    extra['insn_n'] = insn_n
    return extra
