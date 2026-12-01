#!/usr/bin/env bash
# Adds the Fiend Folio native modules to the port source (run from the repo root, after apply_yama.sh).
#   bash ff/apply_ff.sh
# ffchars.c  - the characters' stats, tear flags and colours (see the header of that file)
# ffheart.c  - Fiend's health rules (red dropped, containers and souls become black hearts), immoral hearts
# ffminion.c - the Fiend minions (immoral/black hearts that turn into minions when hit) and their critical hits
# ffmenu.c   - registers the character select / death screen art through the engine's own content loader (logs say if it runs)
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
CPP=port/app/src/main/cpp
cp "$HERE/ffchars.c" "$CPP/ffchars.c"
cp "$HERE/ffheart.c" "$CPP/ffheart.c"
cp "$HERE/ffsay.h" "$CPP/ffsay.h"
cp "$HERE/ffminion.c" "$CPP/ffminion.c"
cp "$HERE/fffireball.h" "$CPP/fffireball.h"
cp "$HERE/ffenemy.h" "$CPP/ffenemy.h"
cp "$HERE/ffanim_table.h" "$CPP/ffanim_table.h"
# every header of the monster / machine / chest groups (ffen_g*.h) and the tables the C code includes: a glob, so a new group is never forgotten
rm -f "$CPP/ffen_g8.h" "$CPP/ffen_g10.h" "$CPP/ffen_g15.h"      # the NPC pseudo-grids of c58-c64 are gone (ffgrid.h has real grids)
for h in "$HERE"/ffen_g*.h "$HERE"/ffgrid*.h "$HERE"/ffroomgfx.h "$HERE"/ffbackdrop.h "$HERE"/ffenums.h "$HERE"/ffoffsets.h "$HERE"/ffsounds.h "$HERE"/ffvending_table.h; do case "$(basename "$h")" in ffen_g8.h|ffen_g10.h|ffen_g15.h) continue;; esac; [ -f "$h" ] && cp "$h" "$CPP/$(basename "$h")"; done
cp "$HERE/ffmenu.c" "$CPP/ffmenu.c"
cp "$HERE/ffcharmenu.c" "$CPP/ffcharmenu.c"
cp "$HERE/ffsound.c" "$CPP/ffsound.c"
python3 - <<'PY'
def edit(path, old, new):
    s = open(path, encoding='utf-8', newline='').read()
    if 'ffchars' in s:
        print('already applied: ' + path); return
    if s.count(old) != 1:
        raise SystemExit("expected text found %d times in %s: %r" % (s.count(old), path, old[:70]))
    open(path, 'w', encoding='utf-8', newline='').write(s.replace(old, new))
C = 'port/app/src/main/cpp/'
edit(C + 'CMakeLists.txt', ' rangefix.c ', ' rangefix.c ffchars.c ffheart.c ffminion.c ffmenu.c ffcharmenu.c ffsound.c ')
edit(C + 'loader.c',
     '        { void shim_rangefix_install(unsigned char *); shim_rangefix_install(im.base); }\n',
     '        { void shim_rangefix_install(unsigned char *); shim_rangefix_install(im.base); }\n'
     '        /* Fiend Folio characters: their stats (ffchars.c) */\n'
     '        { void shim_ffchars_install(unsigned char *); shim_ffchars_install(im.base); }\n'
     '        /* Fiend Folio: Fiend\'s health rules (ffheart.c) */\n'
     '        { void shim_ffheart_install(unsigned char *); shim_ffheart_install(im.base); }\n'
     '        /* Fiend Folio: the Fiend minions and their crits (ffminion.c) */\n'
     '        { void shim_ffminion_install(unsigned char *); shim_ffminion_install(im.base); }\n'
     '        /* Fiend Folio: character select and death screen art (ffmenu.c) */\n'
     '        { void shim_ffmenu_install(unsigned char *); shim_ffmenu_install(im.base); }\n'
     '        /* Fiend Folio: the character select screen drawn by the port (ffcharmenu.c) */\n'
     '        { void shim_ffcharmenu_install(unsigned char *); shim_ffcharmenu_install(im.base); }\n'
     '        /* Fiend Folio: sounds (ffsound.c) */\n'
     '        { void shim_ffsound_install(unsigned char *); shim_ffsound_install(im.base); }\n')
print("fiend folio modules applied")
PY
python3 "$HERE/ffwatch_patch.py" "$CPP/pack.c"
python3 "$HERE/ffnoise_patch.py" "$CPP/loader.c"
python3 "$HERE/ffdraw_patch.py" "$CPP/trace.c"
# the console: Fiend Folio's monsters in the ENEMIES tab (ffenemies_table.h is written by tools/spawner_ff_enemies.py)
cp "$HERE/ffenemies_table.h" "$CPP/ffenemies_table.h"
python3 "$HERE/ffconsole_patch.py" "$CPP"
# the console: Fiend Folio's pickups in the ITEMS tab (ffpickups_table.h is written by tools/spawner_ff_pickups.py)
cp "$HERE/ffpickups_table.h" "$CPP/ffpickups_table.h"
python3 "$HERE/ffpickups_patch.py" "$CPP"
# category words in the console search (enemies, bosses, mini bosses, monsters, fiend folio, items, keys ...)
python3 "$HERE/ffsearch_patch.py" "$CPP"
# Mali crash (libGLES_mali.so, from libisaacport.so shim_gpu_passes_open+0x468): the per-pass timestamp queries of the report build
# (gpu.c ts_harvest -> glGetQueryObjectivEXT on a glQueryCounterEXT query) fault inside the driver. Measured from the crash address
# in the user's libisaacport.so. The timestamps are diagnostics only; the passes are still counted.
python3 - <<'PY'
p = 'port/app/src/main/cpp/gpu.c'
s = open(p, encoding='utf-8', newline='').read()
old = '        if (ts_counter && bits > 0) {\n            g_ts_on = bits;'
new = '        if (0 && ts_counter && bits > 0) {   /* off: the Mali driver faults reading these queries */\n            g_ts_on = bits;'
if 'the Mali driver faults' in s: print('gpu timestamps already off')
elif s.count(old) != 1: raise SystemExit('gpu.c: expected text found %d times' % s.count(old))
else:
    open(p, 'w', encoding='utf-8', newline='').write(s.replace(old, new)); print('gpu timestamp queries off')
PY
