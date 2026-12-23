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
- `gabc_dropcap.moon` — pure drop-cap image wrapping: a binary ink mask and a
  band height give the left inset of each chant line.
- `gabc_webp.moon` — pure-Lua lossless WebP (VP8L) decoder and drop-cap mask
  helper; no FFI, no zlib. Lossy WebP and AVIF return a readable error.

## Usage

```lua
package.path = "path/to/gabc-engine/?.lua;path/to/gabc-engine/?/init.lua;" .. package.path
require("gabc_env").set(require "gabc_pure")
local svg = require("gabc_engine").render("name: T;\n%%\n(c4) Ký(f)ri(g)e(gh) (::)\n", 500, {})
```

`gabc_env` holds the injected dependencies: `gabc_pure` provides the SHA1,
sqlite3 (through the CLI) and fake-font adapters. A host such as KOReader
injects its own adapters instead.

## Dimensions

The layout dimensions are configurable through `dimensions` in the render
options, named after GregorioTeX's `\grechangedim` dimensions when a
correspondence exists:

```lua
local svg = require("gabc_engine").render(source, width, {
  dimensions = {
    staffsize = 2,                  -- staff twice as large
    interwordspacenotes = "0.29cm",  -- TeX units accepted
    interglyphspace = "120%",        -- 120% of the default
  },
})
```

Lengths are in staff intervals by default (one interval is the distance
between two staff lines); `staff`, `si` and `em` mean one interval, and the
TeX units `pt`, `bp`, `pc`, `in`, `cm`, `mm`, `dd`, `cc`, `ex`, `sp` are
converted with Gregorio's reference (one interval = 267750sp). A bare number
uses the dimension's canonical unit, and `%` is a percentage. Ratio dimensions
(`staffsize`, `stafflinethickness`, `condensingtolerance`) are multipliers.

Main names: `staffsize`, `stafflinethickness`, `interglyphspace`,
`intersyllablespacenotes`, `spaceafterlineclef`, `interwordspacenotes`,
`alterationspace`, `spaceabovelines`, `spacelinestext`, `spacebetweensystems`,
`maxextraspace`, `afterinitialshift`, `annotationpadding`,
`annotationseparation`, `ledgerlineoverhang`, `custosledgerlineoverhang`,
`condensingtolerance`. The full table, defaults and GregorioTeX correspondence
are in `docs/agents/dimensions.md`.

An unknown dimension name or unit raises a readable error. Empty options
produce exactly the previous SVG.

## Target line count

`targetlines` asks, best-effort, for an ideal number of chant systems: a number
or an ordered list of preferences (`{ 3, 4 }`). Only the lyrics are condensed
or expanded; notes and neumes are unchanged. The scale is searched in the
bounds `targetlines_min_scale` / `targetlines_max_scale` (default `0.94` /
`1.03`) with at most `targetlines_max_passes` layouts (default `12`). A target
above the natural count needs a maximum bound above 1; a target below it needs
a minimum bound below 1. Without an attainable target the normal render is
kept.

```lua
local engine = require "gabc_engine"
local svg, lines = engine.render(source, width, { targetlines = { 3, 4 } })
print(engine.line_count, engine.lyric_width_scale, engine.targetlines_achieved)
```

`line_count`, `lyric_width_scale`, `targetlines_achieved` and
`targetlines_passes` describe the last render. Hosts that cache SVGs must put
`targetlines` and its bounds in the cache key. Details and measurements:
`docs/agents/targetlines.md`.

`targetlines_survey = true` (or `engine.line_counts(source, width, opts)`)
does not aim at one count: it maps every system count reachable within the
same bounds, each with the lyric scale closest to 1 that reaches it and the
engraving size at that scale, in one bounded, deterministic search. The last
survey is `engine.targetlines_series`, an array of
`{ lines, scale, width, height }` sorted by `lines`; the returned SVG is the
normal render at the base scale. `survey_max_passes` (default `24`) bounds
the number of layouts. A host optimizer can then pick a count without
re-layouting blind.

## Drop caps

The initial is controlled by the GABC header or by render options (options
win):

- `initial-style: N;` (header) or `dropCapLines = N` (option): the initial is
  `N` lines tall, for any `N >= 0` (`0` removes it). Gregorio only defines
  0–2; larger values are an engine extension. The default is 1. The first `N`
  lines are indented by the initial's width, the next one uses the full width.
- `initial-image: path;` (header) or `dropCapImage = source` (option): draw an
  image instead of the letter. `source` is a path or image data, handed as-is
  to the host decoder.
- `dropCapImageHeight = lines` (option): explicit image height, in chant
  lines; defaults to `dropCapLines`. Lines below the image get the full width
  back.
- `dropCapMargin = intervals` (option): gap after the rightmost ink pixel, in
  staff intervals; defaults to the drop cap padding (one interval).
- `dropCapImageScale = factor` (option): drawn scale of the image, independent
  of its height in lines; defaults to 1.
- `dropCapImageX` / `dropCapImageY` (options): drawn offsets as
  `{ value, unit }`, unit `staff` (staff intervals, the default), `svg` (SVG
  user units) or `fraction` (of the drawn width for x, height for y); default 0.

With an image, each line's left inset is not the image box width but the
rightmost ink pixel in the vertical band of that line (bands overlap by 10 %
and follow the y offset), plus the margin: the outline drives the wrapping.
The layout box is unchanged: only the drawn image and the insets follow the
scale and offsets. The image is drawn through the same drawing layer as the
text drop cap, as an SVG `<image>` element inside the score. The engine
reports the last layout's drawn geometry and left overflow as
`dropcap_geometry` and `left_overflow` (see docs/agents/dropcap-image.md).

### Host image decoding

The engine stays pure: the host provides `load_image` in its `gabc_env`
adapter (see `gabc_env.moon`):

```lua
load_image = function(source)  -- source: path or image data
  return {
    width = 32, height = 48,      -- pixels
    rows = mask,                 -- rows[y][x] = ink? (see below)
    href = "data:image/png;base64,...",  -- SVG xlink:href
  }
end
```

`rows` is the binary ink mask: `rows[y][x]` is true (or a number > 0) for ink,
false/nil for transparent. Build it from the decoded pixels with
`gabc_dropcap.mask_from_coverage(rows, width, height, threshold)`: pass alpha
values to keep transparency, or `255 - luminance` to treat white as empty.
`href` is what the SVG `<image>` references: a `data:` URI is the portable
choice, since MuPDF does not resolve relative file paths inside the SVG.
Without `load_image`, or if decoding fails, the engine logs a warning and
keeps the text initial.

For lossless WebP drop caps, the engine ships `gabc_webp.moon`:

```lua
local webp = require "gabc_webp"
local mask = assert(webp.mask(data, 128))  -- { width, height, rows }
-- href: "data:image/webp;base64,..." renders in rsvg-convert, but MuPDF
-- ignores WebP images: give it a PNG data URI instead.
```

`webp.decode(data)` returns `{ width, height, pixels }` (RGBA packed as
`r*2^24 + g*2^16 + b*2^8 + a`) when a host needs the pixels itself. Lossy
WebP (VP8) and AVIF are not decoded; both return a readable error suggesting
conversion to PNG or lossless WebP. Details, measurements and test fixtures:
`docs/agents/webp.md`.

- **KOReader** (`gabc_koreader.moon` in gabc.koplugin): render the image to a
  BlitBuffer with `require("ui/renderimage"):renderImageFile(path, false)` (or
  `renderImageData` for memory data), read `bb:getPixel(x, y):getAlpha()` (and
  RGB for a white threshold), fill `rows`, then `bb:free()`. For `href`, encode
  the original PNG bytes as base64 (KOReader ships
  `(require "ffi/sha2").bin_to_base64`), or reuse the PNG file path only if
  the renderer can open it.
- **SILE** (sile-gabc): decode with SILE's image library, expose the pixel
  mask the same way, and use a file path or data URI that SILE's SVG/MuPDF
  pipeline can resolve.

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
