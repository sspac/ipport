"""Makes TeamREPENTOGON's LuaJIT fork build outside Windows (run on a fresh checkout of the fork).

The fork is built only for Windows (x86) upstream. Two things stop it elsewhere, both measured by
building it for linux-x86_64 and aarch64:
  1. one debug function, jit.classCounts (lib_jit.c), uses MSVC structured exceptions (__try/__except
     from <excpt.h>). On Android there is no SEH: the guard becomes a plain block.
  2. the fork's floor division (lj_parse.c, bcemit_idiv) calls lj_vm_floor, which on arm64 is the
     libm floor(); lj_parse.c never includes <math.h>, and clang 16+ refuses the implicit declaration.
  3. the fork's x86 JIT backend gained a spill-slot shuffle for side-trace heads when no register is
     free (asm_head_side_spmove_ok/sppop/sppush, lj_asm_x86.h), called from the common lj_asm.c.
     The other backends lack it; for them the helpers answer "not possible", which is exactly the
     upstream behaviour (the trace aborts with NYICOAL and the interpreter carries on).
  4. the fork's jit_State is about 18 KB (upstream about 3 KB), so the distance from the global state
     to the hot counters (GG_G2DISP+GG_DISP2HOT: 0x4b60, upstream 0xf20) no longer fits the single
     12-bit immediate of the arm64 VM's hotcheck (DynASM: "DASM error 110015d2", RANGE_I). The add is
     split in two: the low 12 bits, then the rest (a multiple of 4096, encoded with lsl #12).
     What grew is the penalty cache: PENALTY_SLOTS 64 -> 1024 (a tuning value, 16 bytes a slot). The
     arm64 VM also stores to jit_State fields that sit after it (GL_J(exitno), GL_J(parent), ...) with
     scaled 12-bit offsets, which overflow too ("DASM error 11000a9b"). On non-x86 targets the cache
     keeps upstream's 64 slots; the x86 build the fork ships is unchanged.
Everything else in the fork already guards its Windows headers.
Usage: python3 luajit_portable.py <fork-dir>
"""
import sys, os
src = os.path.join(sys.argv[1], 'src', 'lib_jit.c')
s = open(src, encoding='utf-8', newline='').read()
old = '#include <excpt.h>\n'
new = ('#ifdef _WIN32\n#include <excpt.h>\n#else\n'
       '/* no structured exceptions outside Windows: the guarded block simply runs (ipport lua layer) */\n'
       '#define __try if (1)\n#define __except(x) else\n#endif\n')
if new in s:
    print('lib_jit.c: already portable')
elif s.count(old) != 1:
    sys.exit('lib_jit.c: expected <excpt.h> include not found')
else:
    open(src, 'w', encoding='utf-8', newline='').write(s.replace(old, new))
    print('lib_jit.c: made portable')

src = os.path.join(sys.argv[1], 'src', 'lj_parse.c')
s = open(src, encoding='utf-8', newline='').read()
old = '#include "lj_obj.h"\n'
new = '#include <math.h>   /* floor() for the fork\'s floor division on non-x86 targets (ipport lua layer) */\n#include "lj_obj.h"\n'
if new in s:
    print('lj_parse.c: already portable')
elif s.count(old) != 1:
    sys.exit('lj_parse.c: expected include not found')
else:
    open(src, 'w', encoding='utf-8', newline='').write(s.replace(old, new, 1))
    print('lj_parse.c: <math.h> added')

src = os.path.join(sys.argv[1], 'src', 'lj_asm.c')
s = open(src, encoding='utf-8', newline='').read()
old = '#error "Missing assembler for target CPU"\n#endif\n'
new = old + ("\n#if !LJ_TARGET_X86ORX64\n"
  "/* ipport lua layer: the fork's x86-only side-trace spill shuffle, absent here: upstream behaviour */\n"
  "static int asm_head_side_spmove_ok(IRIns *ir, RegSP rs) { UNUSED(ir); UNUSED(rs); return 0; }\n"
  "static int32_t asm_head_side_sppop(ASMState *as, IRRef1 *refs, MSize n) { UNUSED(as); UNUSED(refs); UNUSED(n); return 0; }\n"
  "static void asm_head_side_sppush(ASMState *as, IRRef1 *refs, MSize n, int32_t nw, int32_t spdelta)\n"
  "{ UNUSED(as); UNUSED(refs); UNUSED(n); UNUSED(nw); UNUSED(spdelta); }\n"
  "#endif\n")
if 'side-trace spill shuffle' in s:
    print('lj_asm.c: already portable')
elif s.count(old) != 1:
    sys.exit('lj_asm.c: expected text not found')
else:
    open(src, 'w', encoding='utf-8', newline='').write(s.replace(old, new))
    print('lj_asm.c: non-x86 side-trace helpers added')

src = os.path.join(sys.argv[1], 'src', 'vm_arm64.dasc')
s = open(src, encoding='utf-8', newline='').read()
old = '|  add CARG1, CARG1, #GG_G2DISP+GG_DISP2HOT\n'
new = ('|  // ipport lua layer: the fork\'s larger jit_State puts the hot counters past a 12-bit immediate\n'
       '|  add CARG1, CARG1, #(GG_G2DISP+GG_DISP2HOT)&0xfff\n'
       '|  add CARG1, CARG1, #(GG_G2DISP+GG_DISP2HOT)&~0xfff\n')
if 'past a 12-bit immediate' in s:
    print('vm_arm64.dasc: already portable')
elif s.count(old) != 1:
    sys.exit('vm_arm64.dasc: expected hotcheck add not found')
else:
    open(src, 'w', encoding='utf-8', newline='').write(s.replace(old, new))
    print('vm_arm64.dasc: hotcheck add split')

src = os.path.join(sys.argv[1], 'src', 'lj_jit.h')
s = open(src, encoding='utf-8', newline='').read()
old = '#define PENALTY_SLOTS\t1024\t/* Penalty cache slot. Must be a power of 2. */\n'
new = ('#if LJ_TARGET_X86ORX64\n' + old +
       '#else\n/* ipport lua layer: upstream size; 1024 puts jit_State fields past the arm64 VM\'s immediates */\n'
       '#define PENALTY_SLOTS\t64\n#endif\n')
if 'past the arm64 VM' in s:
    print('lj_jit.h: already portable')
elif s.count(old) != 1:
    sys.exit('lj_jit.h: expected PENALTY_SLOTS not found')
else:
    open(src, 'w', encoding='utf-8', newline='').write(s.replace(old, new))
    print('lj_jit.h: penalty cache kept at 64 slots off x86')
