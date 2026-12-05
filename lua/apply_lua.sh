#!/usr/bin/env bash
# Adds the Lua layer to the port source (run from the repo root, AFTER apply_yama.sh and apply_ff.sh:
# its hooks chain after the Fiend Folio ones).
#   bash lua/apply_lua.sh [ndk-dir]
# ndk-dir defaults to $ANDROID_NDK_HOME, then the NDK the project pins under $ANDROID_HOME.
#
#   lua_port.c   the LuaJIT VM, the mod loader entry, the calls into Lua (always pcall'd)
#   lua_hooks.c  where the game hands over: Game::Update, EvaluateItems, the Update / TakeDamage slots
#   lua_api.c    the native half of the API: the game functions the port already measured
#   scripts/     the Lua half (PC API surface), embedded into the library as lua_embedded.h
# Mods: <port folder>/luamods/<mod>/main.lua; errors: luamods/lua-log.txt (release build too).
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
CPP=port/app/src/main/cpp
NDK="${1:-${ANDROID_NDK_HOME:-${ANDROID_HOME:-}/ndk/27.0.12077973}}"

# 1. LuaJIT (TeamREPENTOGON's fork) for arm64-v8a, once per source tree
if [ ! -f "$CPP/luajit/lib/libluajit.a" ]; then
  bash "$HERE/build_luajit.sh" "$NDK" "$CPP/luajit"
fi

# 2. the layer's sources and the embedded scripts
cp "$HERE/src/lua_port.c" "$HERE/src/lua_hooks.c" "$HERE/src/lua_content.c" "$HERE/src/lua_api.c" "$HERE/src/lua_port.h" "$CPP/"
python3 "$HERE/tools/embed.py" "$HERE/scripts" "$CPP/lua_embedded.h"

# 3. anchored edits: CMake, the install at load, the port folder, the HUD pass
python3 - <<'PY'
def edit(path, marker, old, new):
    s = open(path, encoding='utf-8', newline='').read()
    if marker in s:
        print('already applied: ' + path); return
    if s.count(old) != 1:
        raise SystemExit("expected text found %d times in %s: %r" % (s.count(old), path, old[:70]))
    nl = '\r\n' if '\r\n' in s else '\n'
    open(path, 'w', encoding='utf-8', newline='').write(s.replace(old, new.replace('\n', nl)))
    print('lua layer: ' + path)

C = 'port/app/src/main/cpp/'
edit(C + 'CMakeLists.txt', 'lua_port.c',
     'add_library(isaacport SHARED ',
     'add_library(isaacport SHARED lua_port.c lua_hooks.c lua_api.c lua_content.c ')
s = open(C + 'CMakeLists.txt', encoding='utf-8', newline='').read()
if 'libluajit.a' not in s:
    s = s.rstrip('\r\n') + '\n' + (
        '# the Lua layer: TeamREPENTOGON\'s LuaJIT, built by lua/build_luajit.sh\n'
        'target_include_directories(isaacport PRIVATE ${CMAKE_CURRENT_SOURCE_DIR}/luajit/include)\n'
        'target_link_libraries(isaacport ${CMAKE_CURRENT_SOURCE_DIR}/luajit/lib/libluajit.a m dl)\n')
    open(C + 'CMakeLists.txt', 'w', encoding='utf-8', newline='').write(s)

loader = open(C + 'loader.c', encoding='utf-8', newline='').read()
ff = '        { void shim_ffsound_install(unsigned char *); shim_ffsound_install(im.base); }\n'
rf = '        { void shim_rangefix_install(unsigned char *); shim_rangefix_install(im.base); }\n'
after = ff if ff in loader else rf
edit(C + 'loader.c', 'shim_lua_install', after,
     after + '        /* the Lua layer: last, so its hooks chain after every other layer\'s (lua_hooks.c) */\n'
             '        { void shim_lua_install(unsigned char *); shim_lua_install(im.base); }\n')
edit(C + 'loader.c', 'shim_lua_setup',
     '    { void shim_usermods_setup(const char *); shim_usermods_setup(s); }   /* the player\'s resource mods */\n',
     '    { void shim_usermods_setup(const char *); shim_usermods_setup(s); }   /* the player\'s resource mods */\n'
     '    { void shim_lua_setup(const char *); shim_lua_setup(s); }             /* the player\'s Lua mods: luamods/ */\n')
edit(C + 'trace.c', 'shim_lua_render',
     'void shim_mods_draw(void); shim_mods_draw();',
     'void shim_mods_draw(void); shim_mods_draw();\n'
     '                          void shim_lua_render(void); shim_lua_render();   /* the Lua mods\' MC_POST_RENDER */')
print("lua layer applied")
PY
