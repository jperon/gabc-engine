-- Espaces neumatiques d'une syllabe : le blanc a la largeur de `/`, `//` la
-- double, et `!` placé devant un espace ne change pas sa largeur : il le rend
-- seulement insécable (voir docs/agents/dimensions.md et chantline.moon).

E = require "exsurge.init"
D = require "exsurge.drawing"

layout = (content, width = 400, opts = {}) ->
  ctxt = D.ChantContext.new!
  ctxt\setFont "Fake", 16, {}, { Regular: E.fakeFont }
  ctxt\setGlyphScaling 12 / ctxt.glyphPunctumWidth
  ctxt.unbreakableSyllableNotes = 0
  ctxt.unbreakableInitialNotes = 0
  ctxt.unbreakableFinalNotes = 0
  for key, value in pairs opts
    ctxt[key] = value
  source = "name: T;\n%%\n(c4) #{content} (::)\n"
  mappings = E.createMappingsFromSource ctxt, source
  score = E.ChantScore.new ctxt, mappings, false
  score\performLayout ctxt
  score\layoutChantLines ctxt, width
  ctxt, score

neumes = (score) ->
  out = {}
  for notation in *score.notations
    out[#out + 1] = notation if notation.isNeume
  out

spaceOf = (notation, ctxt) ->
  value = notation.trailingSpace
  value = value ctxt if type(value) == "function" or (type(value) == "table" and value.__call)
  value

-- 1. Largeur après le premier neume et écart réel entre deux neumes (2 ou 3
-- notes) : `/`, blanc et `!/` sont identiques ; `//` et `!//` valent le double.
measure = (syllable) ->
  ctxt, score = layout "a(#{syllable})"
  ns = neumes score
  assert #ns == 2, "#{syllable} : deux neumes attendus, #{#ns}"
  ts = spaceOf ns[1], ctxt
  gap = ns[2].bounds.x - ns[1].bounds.x
  { :ctxt, :ns, :ts, :gap, width: ns[1].bounds.width }

for syllable in *{ "f/g", "f g", "f!/g", "fe/g", "fe g", "fe!/g", "f! g", "fe! g" }
  { :ctxt, :ts, :gap, :width } = measure syllable
  expected = ctxt.intraNeumeSpacing
  assert math.abs(ts - expected) < 1e-9,
    "#{syllable} : espace #{ts} au lieu de #{expected}"
  assert math.abs(gap - (width + expected)) < 1e-6,
    "#{syllable} : écart #{gap} au lieu de #{width + expected}"

slash = measure "fe/g"
for syllable in *{ "fe g", "fe!/g", "fe! g" }
  m = measure syllable
  assert math.abs(m.ts - slash.ts) < 1e-9, "#{syllable} : largeur #{m.ts} ≠ / (#{slash.ts})"
  assert math.abs(m.gap - slash.gap) < 1e-9, "#{syllable} : écart #{m.gap} ≠ / (#{slash.gap})"

for syllable in *{ "f//g", "f!//g", "fe//g", "fe!//g" }
  { :ctxt, :ts } = measure syllable
  expected = 2 * ctxt.intraNeumeSpacing
  assert math.abs(ts - expected) < 1e-9,
    "#{syllable} : espace #{ts} au lieu de #{expected}"

-- `/!` reste un `/` insécable, de même largeur que `/`.
assert math.abs(measure("fe/!g").ts - slash.ts) < 1e-9

-- 2. Coupure de ligne : `/` et le blanc coupent entre deux notes de la même
-- syllabe ; `!/`, `!//` et `! ` l'empêchent et reportent la syllabe suivante.
summary = (content, breaker) ->
  _, score = layout content, 90, { lineBreaking: breaker, avoidFinalWidow: false }
  lines = {}
  for line in *score.lines
    ids = {}
    for k = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 1
      notation = score.notations[k + 1]
      ids[#ids + 1] = tostring(k) if notation.isNeume
    lines[#lines + 1] = table.concat ids, "+"
  table.concat lines, "|"

source = "a(f) b(f/g) c(h) d(i)"
for breaker in *{ "greedy", "optimal" }
  assert summary("a(f) b(f/g) c(h) d(i)", breaker) == "0+1|2|3|4",
    "#{breaker} : / doit couper entre les notes de b"
  assert summary("a(f) b(f g) c(h) d(i)", breaker) == "0+1|2|3|4",
    "#{breaker} : le blanc doit couper comme /"
  assert summary("a(f) b(f!/g) c(h) d(i)", breaker) == "0|1+2|3|4",
    "#{breaker} : !/ ne doit pas couper entre les notes de b"
  assert summary("a(f) b(f! g) c(h) d(i)", breaker) == "0|1+2|3|4",
    "#{breaker} : ! blanc ne doit pas couper entre les notes de b"
  assert summary("a(f) b(f//g) c(h) d(i)", breaker) != "0|1+2|3|4",
    "#{breaker} : // doit rester coupable entre les notes de b"
  assert summary("a(f) b(f!//g) c(h) d(i)", breaker) == "0|1+2|3|4",
    "#{breaker} : !// ne doit pas couper entre les notes de b"

print "separation_neumes_spec: ok"
