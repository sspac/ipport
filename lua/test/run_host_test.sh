#!/usr/bin/env bash
# Host test of the Lua layer: builds TeamREPENTOGON's LuaJIT for this machine (with the port's
# portability patches), the layer's C files, and runs them against a fake game (host_test.c).
#   bash lua/test/run_host_test.sh
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
LUA="$(dirname "$HERE")"
OUT="${OUT:-$LUA/test/out}"
mkdir -p "$OUT"
if [ ! -f "$OUT/luajit/src/libluajit.a" ]; then
  rm -rf "$OUT/luajit"
  git clone -q "$(grep -m1 '^LUAJIT_REPO=' "$LUA/build_luajit.sh" | cut -d= -f2)" "$OUT/luajit"
  git -C "$OUT/luajit" checkout -q "$(grep -m1 '^LUAJIT_COMMIT=' "$LUA/build_luajit.sh" | cut -d= -f2)"
  python3 "$LUA/tools/luajit_portable.py" "$OUT/luajit"
  make -C "$OUT/luajit/src" -j"$(nproc)" BUILDMODE=static XCFLAGS="-DLUAJIT_ENABLE_LUA52COMPAT" libluajit.a >/dev/null
fi
python3 "$LUA/tools/embed.py" "$LUA/scripts" "$OUT/lua_embedded.h"
gcc -O1 -g -Wall -Wextra -Wno-unused-parameter -I"$HERE/include" -I"$OUT" -I"$OUT/luajit/src" \
  "$HERE/host_test.c" "$LUA/src/lua_port.c" "$LUA/src/lua_api.c" "$LUA/src/lua_content.c" "$OUT/luajit/src/libluajit.a" -lm -ldl -o "$OUT/host_test"
rm -rf "$OUT/luamods_parent"; mkdir -p "$OUT/luamods_parent"
cp -r "$HERE/mods" "$OUT/luamods_parent/luamods"
cp -r "$HERE/installed" "$OUT/luamods_parent/mods"
"$OUT/host_test" "$OUT/luamods_parent"
