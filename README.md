# gabc-engine

A GABC chant engine in MoonScript, running on LuaJIT: it turns GABC notation
into SVG and paginates the result. It is a port of
[exsurge](https://github.com/bbloomf/exsurge) plus the GABC-specific modules
that drive it.

Used as a submodule by [gabc.koplugin](https://github.com/jperon/gabc.koplugin)
and sile-gabc. It has no KOReader dependency and runs under a bare LuaJIT;
hosts inject their own adapters when they need one.

## Modules

- `exsurge/` — the MoonScript port of exsurge: GABC parsing, chant layout and
  SVG drawing (entry point `exsurge/init.moon`).
- `gabc_engine.moon` — GABC to SVG, then paginated MuPDF page buffers; the
  only module that calls exsurge.
- `gabc_env.moon` — registry of injected dependencies (font, MuPDF, SQLite,
  SHA1); never requires KOReader itself.
- `gabc_pure.moon` — pure adapter for the CLI and any non-KOReader use:
  pure-Lua SHA1, SQLite through the `sqlite3` binary, local filesystem.
- `gabc_fake.moon` — deterministic fake font, so the CLI can produce SVG
  without FreeType or MuPDF.
- `gabc_sha1.moon` — SHA1 in pure Lua/LuaJIT.
- `gabc_sqlite_cli.moon` — SQLite adapter that shells out to `sqlite3`.
- `gabc_norm.moon` — text normalization and stable text keys.
- `gabc_ortho.moon` — 1962 book orthography, applied at render time only.
- `gabc_latin.moon` — Latin syllabification and accentuation for psalmody.
- `gabc_tones.moon` — generic psalmody: text plus tone gives GABC.

## Usage

```lua
package.path = "path/to/gabc-engine/?.lua;path/to/gabc-engine/?/init.lua;" .. package.path
require("gabc_env").set(require "gabc_pure")
local svg = require("gabc_engine").render("name: T;\n%%\n(c4) Ký(f)ri(g)e(gh) (::)\n", 500, {})
```

`gabc_env` holds the injected dependencies: `gabc_pure` provides the SHA1,
sqlite3 (through the CLI) and fake-font adapters. A host such as KOReader
injects its own adapters instead.

## Tests

```sh
sh test/run.sh            # all specs, bare LuaJIT
sh test/run.sh tones_spec.lua
```

`GABC_LUA` overrides the interpreter (default: the KOReader emulator's
LuaJIT).

## Recompiling

Each runtime `.moon` ships with its compiled `.lua` and a `.lua.sha256`
sidecar (the sha256 of the `.moon`, no trailing newline). After editing a
`.moon`:

```sh
tools/refresh-lua.sh
```

## Licence

MIT, except the NABC glyph data in `exsurge/nabc/`, which is under SIL OFL
1.1 (see `LICENSE` and `LICENSE-OFL.txt`).
