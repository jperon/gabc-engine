-- Espaces neumatiques d'une syllabe : le blanc vaut une note entière (la
-- largeur d'un punctum), `/` vaut intraNeumeSpacing, `//` le double, et `!`
-- placé devant un espace ne change pas sa largeur : il le rend seulement
-- insécable (voir docs/agents/dimensions.md et chantline.moon).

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

-- Largeur d'une note (punctum gravé).
punctum = (ctxt) -> ctxt.glyphPunctumWidth * ctxt.glyphScaling

-- 1. Largeur après le premier neume et écart réel entre deux neumes (2 ou 3
-- notes) : `/` et `!/` valent intraNeumeSpacing ; le blanc et `! blanc` valent
-- une note (un punctum) ; `//` et `!//` valent le double de `/`.
measure = (syllable) ->
  ctxt, score = layout "a(#{syllable})"
  ns = neumes score
  assert #ns == 2, "#{syllable} : deux neumes attendus, #{#ns}"
  ts = spaceOf ns[1], ctxt
  gap = ns[2].bounds.x - ns[1].bounds.x
  { :ctxt, :ns, :ts, :gap, width: ns[1].bounds.width }

for syllable in *{ "f/g", "f!/g", "fe/g", "fe!/g" }
  { :ctxt, :ts, :gap, :width } = measure syllable
  expected = ctxt.intraNeumeSpacing
  assert math.abs(ts - expected) < 1e-9,
    "#{syllable} : espace #{ts} au lieu de #{expected}"
  assert math.abs(gap - (width + expected)) < 1e-6,
    "#{syllable} : écart #{gap} au lieu de #{width + expected}"

for syllable in *{ "f g", "fe g", "f! g", "fe! g" }
  { :ctxt, :ts, :gap, :width } = measure syllable
  expected = punctum ctxt
  assert math.abs(ts - expected) < 1e-9,
    "#{syllable} : blanc #{ts} au lieu d'une note #{expected}"
  assert math.abs(gap - (width + expected)) < 1e-6,
    "#{syllable} : écart #{gap} au lieu de #{width + expected}"

slash = measure "fe/g"
m = measure "fe!/g"
assert math.abs(m.ts - slash.ts) < 1e-9, "fe!/g : largeur #{m.ts} ≠ / (#{slash.ts})"
assert math.abs(m.gap - slash.gap) < 1e-9, "fe!/g : écart #{m.gap} ≠ / (#{slash.gap})"

-- Le blanc reste distinct de `/` (une note contre un demi-espace interglyphe).
blank = measure "fe g"
assert blank.ts > slash.ts + 1e-9, "le blanc (#{blank.ts}) n'est pas plus large que / (#{slash.ts})"

for syllable in *{ "f//g", "f!//g", "fe//g", "fe!//g" }
  { :ctxt, :ts } = measure syllable
  expected = 2 * ctxt.intraNeumeSpacing
  assert math.abs(ts - expected) < 1e-9,
    "#{syllable} : espace #{ts} au lieu de #{expected}"

-- `/!` reste un `/` insécable, de même largeur que `/`.
assert math.abs(measure("fe/!g").ts - slash.ts) < 1e-9

-- `(hhh)` et `(h h)` occupent la même place à la réserve d'unisson près :
-- dans (hhh), chaque note répétée ajoute intraNeumeSpacing, que le blanc
-- d'une note unique ne double pas.
span = (syllable) ->
  _, score = layout "a(#{syllable})"
  ns = neumes score
  ns[#ns].bounds\right! - ns[1].bounds.x
reserve = 2 * slash.ctxt.intraNeumeSpacing
assert math.abs(span("h h") - span("hhh")) <= reserve + 1e-6,
  "h h (#{span("h h")}) et hhh (#{span("hhh")}) diffèrent de plus que la réserve d'unisson #{reserve}"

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
  -- Le blanc est plus large qu'un « / » : il reste un point de coupure, mais
  -- le découpeur optimal préfère désormais couper là (0|1|...) au lieu de
  -- garder b d'un bloc ; le glouton ne change pas.
  blankExpected = if breaker == "greedy" then "0+1|2|3|4" else "0|1|2|3|4"
  assert summary("a(f) b(f g) c(h) d(i)", breaker) == blankExpected,
    "#{breaker} : le blanc doit rester un point de coupure (#{blankExpected})"
  assert summary("a(f) b(f!/g) c(h) d(i)", breaker) == "0|1+2|3|4",
    "#{breaker} : !/ ne doit pas couper entre les notes de b"
  assert summary("a(f) b(f! g) c(h) d(i)", breaker) == "0|1+2|3|4",
    "#{breaker} : ! blanc ne doit pas couper entre les notes de b"
  assert summary("a(f) b(f//g) c(h) d(i)", breaker) != "0|1+2|3|4",
    "#{breaker} : // doit rester coupable entre les notes de b"
  assert summary("a(f) b(f!//g) c(h) d(i)", breaker) == "0|1+2|3|4",
    "#{breaker} : !// ne doit pas couper entre les notes de b"

-- 3. Compression : le blanc se resserre comme les autres espaces, mais garde
-- la moitié de son excédent sur `/` : il ne devient jamais un `/`.
ctxt, score = layout "a(fe g) b(fe g) c(fe g) d(fe g) e(fe g)", 150,
  { condensingTolerance: 1 }
intra = ctxt.intraNeumeSpacing
seen = 0
for line in *score.lines
  for k = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 2
    prev = score.notations[k + 1]
    nxt = score.notations[k + 2]
    continue unless prev.isNeume and nxt.isNeume and prev.trailingSpace and
      type(prev.trailingSpace) == "table" and prev.trailingSpace.code == " "
    gap = nxt.bounds.x - prev.bounds\right!
    seen += 1
    assert gap >= intra + (prev.trailingSpace(ctxt) - intra) / 2 - 1e-6,
      "blanc compressé #{gap} sous la moitié de son excédent sur / (#{intra})"
assert seen > 0, "compression : aucun blanc mesuré"

print "separation_neumes_spec: ok"
