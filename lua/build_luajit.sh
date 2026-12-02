#!/usr/bin/env bash
# Builds TeamREPENTOGON's LuaJIT fork (the VM PROJECT BABYLON runs on) as a static arm64-v8a
# library for the port, with the portability patches in tools/luajit_portable.py.
#   bash lua/build_luajit.sh <ndk-dir> <out-dir>
# <out-dir> gets lib/libluajit.a and include/ (lua.h lauxlib.h lualib.h luaconf.h luajit.h lua.hpp).
# The host compiler builds DynASM's buildvm for the 64-bit target, so HOST_CC must be a 64-bit cc.
set -euo pipefail
LUAJIT_REPO=https://github.com/TeamREPENTOGON/LuaJIT
LUAJIT_COMMIT=b2820379a86c349dfa35b99c5e9e89b82be0ceff
API=24                                          # the port's minSdk is higher; 24 is enough for LuaJIT

NDK="${1:?usage: build_luajit.sh <ndk-dir> <out-dir>}"
OUT="${2:?usage: build_luajit.sh <ndk-dir> <out-dir>}"
HERE="$(cd "$(dirname "$0")" && pwd)"
BIN="$NDK/toolchains/llvm/prebuilt/linux-x86_64/bin"
CC="$BIN/aarch64-linux-android$API-clang"
[ -x "$CC" ] || { echo "no NDK clang at $CC" >&2; exit 1; }

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
git clone -q "$LUAJIT_REPO" "$WORK/luajit"
git -C "$WORK/luajit" checkout -q "$LUAJIT_COMMIT"
python3 "$HERE/tools/luajit_portable.py" "$WORK/luajit"

# -fPIC: the archive is linked into libisaacport.so. LUA52COMPAT: the fork's Lua 5.3 surface needs it.
make -C "$WORK/luajit/src" -j"$(nproc)" \
  HOST_CC="gcc" CROSS="$BIN/llvm-" \
  STATIC_CC="$CC -fPIC" DYNAMIC_CC="$CC -fPIC" TARGET_LD="$CC" \
  TARGET_AR="$BIN/llvm-ar rcus" TARGET_STRIP="$BIN/llvm-strip" \
  TARGET_SYS=Linux BUILDMODE=static XCFLAGS="-DLUAJIT_ENABLE_LUA52COMPAT" \
  libluajit.a

mkdir -p "$OUT/lib" "$OUT/include"
cp "$WORK/luajit/src/libluajit.a" "$OUT/lib/"
for h in lua.h lauxlib.h lualib.h luaconf.h luajit.h lua.hpp; do cp "$WORK/luajit/src/$h" "$OUT/include/"; done
echo "luajit (TeamREPENTOGON fork $LUAJIT_COMMIT) built for arm64-v8a: $OUT/lib/libluajit.a"
