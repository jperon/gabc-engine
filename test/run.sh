#!/bin/sh
# Runs the compiled Lua specs under a bare LuaJIT, without KOReader.
# package.path is ASSIGNED, never extended: no system module may be loaded.
# Optional arguments select spec names; GABC_LUA overrides the interpreter
# (default: the KOReader emulator's LuaJIT).
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
LUA=${GABC_LUA:-/home/jacques/programmes/liseuse/koreader/koreader-emulator-x86_64-unknown-linux-gnu-debug/koreader/luajit}
PATHS="$ROOT/?.lua;$ROOT/?/init.lua;$ROOT/test/?.lua"

cd "$ROOT"

if [ "$#" -eq 0 ]; then
    set -- "$ROOT"/test/*_spec.lua
fi
status=0
for spec in "$@"; do
    [ -e "$spec" ] || spec="$ROOT/test/$spec"
    [ -e "$spec" ] || continue
    echo "spec: $(basename "$spec")"
    "$LUA" -e "package.path = '$PATHS'" "$spec" || status=1
done
exit "$status"
