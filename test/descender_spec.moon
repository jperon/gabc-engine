-- Frontière de système et jambages : la profondeur réelle de la dernière
-- ligne de paroles doit passer sous la frontière, sinon la tranche suivante
-- redessine en tête de page les fragments coupés (Q, g, q, virgule).

js = require("exsurge.js")
ex = require("exsurge")
Drawing = require("exsurge.drawing")
Gabc = require("exsurge.gabc")
Chant = require("exsurge.chant")
Engine = require("gabc_engine")

-- Police de mesure du cas fautif : ascendante 1 em (la boîte de ligne de
-- 1,1 em ne laisse que 0,1 em sous la ligne de base) et descender 0,3 em.
-- C'est le cas réel : les métriques verticales de mesure ne décrivent pas la
-- profondeur des glyphes dessinés, que l'hôte fournit par `descender`.
fontWithDescenders =
  unitsPerEm: 1000
  descender: 0.3
  layout: (text) ->
    { advanceWidth: 500 * js.length16(text), bbox: { minX: 0, maxY: 1000, height: 1000 } }

-- Même police sans descender : aucune réserve au-delà de la boîte de ligne.
fontWithoutDescenders =
  unitsPerEm: 1000
  descender: 0
  layout: (text) ->
    { advanceWidth: 500 * js.length16(text), bbox: { minX: 0, maxY: 1000, height: 1000 } }

-- « Quí » (Q), « géns » (g), virgule : descendantes en fin de mot.
SOURCE = [[name: Jambages;
%%
(c4) Quí(f) sunt(g) (,) qui(h) géns(i) (,) pu(g)pulus(h) (::)
]]

layout = (font, width) ->
  ctxt = Drawing.ChantContext.new!
  ctxt\setFont "Fake", 16, {}, { Regular: font }
  ctxt\setGlyphScaling 12 / ctxt.glyphPunctumWidth
  mappings = Gabc.createMappingsFromSource ctxt, SOURCE
  score = Chant.ChantScore.new ctxt, mappings, false
  score\performLayout ctxt
  score\layoutChantLines ctxt, width
  score

-- Extents verticaux des systèmes, comme exsurge/init.moon:line_extents, puis
-- frontières de tranche par gabc_engine.system_bounds.
systemBounds = (score) ->
  lines = {}
  for line in *score.lines
    top = line.bounds.y + (line.notationBounds and line.notationBounds.y or 0)
    height = line.notationBounds and line.notationBounds.height or line.bounds.height
    lines[#lines + 1] = { :top, bottom: top + height }
  table.sort lines, (a, b) -> a.top < b.top
  svg_h = if #lines > 0 then lines[#lines].bottom else 1
  Engine.system_bounds lines, svg_h

lyrics = (line) ->
  out = {}
  for i = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 1
    notation = line.score.notations[i + 1]
    for lyric in *notation.lyrics
      out[#out + 1] = lyric if lyric and lyric.bounds and lyric.origin
  out

-- Bas réel du texte : dernière ligne de base + descender de la police.
textBottom = (line, font) ->
  deepest = nil
  for lyric in *lyrics line
    bottom = lyric.bounds.y + font.descender * line.lyricLineHeight / 1.1
    deepest = bottom if not deepest or bottom > deepest
  deepest

-- Bas de la boîte de ligne que le moteur réservait avant le correctif.
boxBottom = (line) ->
  maxOrigin = 0
  for lyric in *lyrics line
    maxOrigin = math.max maxOrigin, lyric.origin.y
  offset = line.lyricLineBaseline - maxOrigin
  offset + line.lyricLineHeight * line.numLyricLines + line.extraTextOnlyHeight

-- 1. Cas avec descendantes : le bas du système couvre le bas réel des paroles,
-- donc la frontière de tranche passe sous leur profondeur.
score = layout fontWithDescenders, 150
assert #score.lines >= 2, "descender_spec : au moins deux systèmes attendus, vu #{#score.lines}"
bounds = systemBounds score
assert #bounds == #score.lines
for i, line in ipairs score.lines
  bottom = textBottom line, fontWithDescenders
  continue unless bottom
  assert line.notationBounds\bottom! >= bottom - 1e-6,
    "descender_spec : système #{i}, bas #{line.notationBounds\bottom!} au-dessus du texte #{bottom}"
  assert bounds[i][2] >= bottom - 1e-6,
    "descender_spec : système #{i}, frontière #{bounds[i][2]} au-dessus du texte #{bottom}"

-- Le bas du système descend vraiment sous la boîte de ligne : sans cela le
-- cas ne reproduirait pas le défaut et le test serait inerte.
extended = false
for i, line in ipairs score.lines
  if textBottom(line, fontWithDescenders) and line.notationBounds\bottom! > boxBottom(line) + 1e-6
    extended = true
assert extended, "descender_spec : aucun système étendu sous la boîte de ligne"

-- 2. Cas sans descendantes : le bas de la boîte reste celui de la boîte de
-- ligne, et le nombre de systèmes ne bouge pas.
reference = #score.lines
score = layout fontWithoutDescenders, 150
assert #score.lines == reference,
  "descender_spec : #{#score.lines} systèmes sans descendantes, #{reference} avec"
bounds = systemBounds score
assert #bounds == #score.lines
for i, line in ipairs score.lines
  continue unless line.numLyricLines > 0
  assert math.abs(line.notationBounds\bottom! - boxBottom(line)) < 1e-6,
    "descender_spec : système #{i}, bas #{line.notationBounds\bottom!} ≠ boîte #{boxBottom line}"

print "descender_spec: ok"
