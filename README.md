# gabc-engine

The GABC/MoonScript chant engine extracted from
[gabc.koplugin](https://github.com/jperon/gabc.koplugin): the exsurge port
plus the pure GABC modules (`gabc_engine`, `gabc_env`, `gabc_pure`,
`gabc_fake`, `gabc_sha1`, `gabc_sqlite_cli`, `gabc_ortho`, `gabc_norm`,
`gabc_latin`, `gabc_tones`). It has no KOReader dependency and runs under a
bare LuaJIT.

## Usage

```lua
package.path = "path/to/gabc/?.lua;path/to/gabc/?/init.lua;" .. package.path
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
