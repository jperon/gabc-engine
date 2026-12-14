-- The oracle: every corpus GABC rendered with its options (test/corpus/options.lua,
-- written by tools/ref/extract-corpus.mjs) at its width, compared byte for byte
-- with the SVG that exsurge makes under Node (test/reference).

gabc = require "exsurge"

read = (path) ->
  f = io.open path, "rb"
  data = f\read "*a"
  f\close!
  data

options = dofile "test/corpus/options.lua"

names = {}
p = io.popen "ls -1 test/corpus/*.gabc"
for line in p\lines!
  name = line\match "test/corpus/(.*)%.gabc$"
  names[#names + 1] = name if name
p\close!

-- Régénération : GABC_BLESS_REFERENCE=1 réécrit les références avec la sortie
-- du port. À n'utiliser que quand un défaut change exprès et que l'oracle JS
-- ne peut pas exprimer le nouveau réglage (dimensions propres au port) ; le
-- message de commit doit alors le justifier. Sans la variable, le spec
-- compare comme avant.
bless = (os.getenv "GABC_BLESS_REFERENCE") != nil

check = (name, source, expected, width, opts) ->
  ok, actual = pcall gabc.render_svg, source, width, opts
  unless ok
    io.write "ERROR #{name}: #{actual}\n"
    return false
  if bless
    f = io.open "test/reference/#{name}.svg", "wb"
    f\write actual
    f\close!
    return true
  if actual == expected
    return true
  n = math.min #actual, #expected
  i = 1
  while i <= n and actual\byte(i) == expected\byte(i)
    i += 1
  io.write "DIFF #{name} at byte #{i}:\n"
  io.write "  ours: #{string.format "%q", actual\sub(math.max(1, i - 80), i + 120)}\n"
  io.write "  ref : #{string.format "%q", expected\sub(math.max(1, i - 80), i + 120)}\n"
  false

identical = 0
total = 0
-- The corpus is the oracle of exsurge 40a2f01: pin the behaviours that this
-- port extends beyond upstream (line breaking inside a syllable), so the
-- corpus keeps checking the port against the original SVG byte for byte.
-- The new defaults are covered by test/line_break_spec.
oracle_options = (opts) ->
  pinned = {}
  for key, value in pairs opts
    pinned[key] = value
  pinned.unisonBreakBehavior = "breakable"
  -- L'évitement de la veuve finale est une extension du port (activée par
  -- défaut) : l'oracle garde la découpe d'exsurge amont.
  pinned.avoidFinalWidow = false
  -- Le plafond d'étirement en glouton est une extension du port (activée par
  -- défaut) : l'oracle garde les coupures d'exsurge amont.
  pinned.greedyStretchLimit = false
  -- L'astérisque de chœur est agrandi et descendu par le port (star_spec) :
  -- l'oracle garde le caractère brut d'exsurge amont.
  pinned.asteriskProperties = {}
  unless pinned.lineBreaking == "optimal"
    pinned.unbreakableSyllableNotes = 0
    pinned.unbreakableInitialNotes = 0
    pinned.unbreakableFinalNotes = 0
  pinned
for name in *names
  total += 1
  source = read "test/corpus/#{name}.gabc"
  expected = read "test/reference/#{name}.svg"
  opts = oracle_options(options[name] or {})
  width = opts.width or 400
  identical += 1 if check name, source, expected, width, opts

-- A real-world GABC with NABC but no nabc-lines header: both renderings must
-- match the oracle, with and without the NABC font.
standalone = "offertoire-ad-te-domine"
standalone_source = read "test/#{standalone}.gabc"
for entry in *{
  { suffix: "", opts: {} }
  { suffix: "-nabc", opts: { nabcFont: "gregall" } }
}
  name = "#{standalone}#{entry.suffix}"
  total += 1
  expected = read "test/reference/#{name}.svg"
  identical += 1 if check name, standalone_source, expected, 400, oracle_options(entry.opts)

if bless
  print "svg_spec: #{total} références réécrites depuis le port"
else
  print "svg_spec: #{identical}/#{total} identical"
  assert identical == total, "#{total - identical} corpus cases differ"
