#!/bin/sh
# Compare la lecture d'un GABC par le moteur et par Gregorio (référence).
# Usage : sh test/conformite.sh <fichier.gabc|dossier>...
# Code de sortie : 0 si aucun écart, 1 si écart/plantage, 77 si gregorio absent.
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
LUA=${GABC_LUA:-/home/jacques/programmes/liseuse/koreader/koreader-emulator-x86_64-unknown-linux-gnu-debug/koreader/luajit}
PATHS="$ROOT/?.lua;$ROOT/?/init.lua;$ROOT/test/?.lua"
TMP=${TMPDIR:-/tmp}
OUT="$TMP/gabc-conformite-$$.lua"

if ! command -v gregorio >/dev/null 2>&1; then
    echo "gregorio introuvable dans PATH (requis pour la comparaison)" >&2
    exit 77
fi

if [ "$#" -eq 0 ]; then
    echo "usage: sh test/conformite.sh <fichier.gabc|dossier>..." >&2
    exit 2
fi

moonc -o "$OUT" "$ROOT/test/conformite.moon"
trap 'rm -f "$OUT"' EXIT INT TERM

# Lanceur temporaire (les args après -e sont interprétés comme nom de fichier).
LAUNCH="$TMP/gabc-conformite-launch-$$.lua"
cat > "$LAUNCH" <<LAUNCH
package.path = [[$PATHS]]
local m = dofile([[$OUT]])
local a = {}
for i = 1, #arg do a[i] = arg[i] end
m.main(a)
LAUNCH
trap 'rm -f "$OUT" "$LAUNCH"' EXIT INT TERM
"$LUA" "$LAUNCH" "$@"
