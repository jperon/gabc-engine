-- Signe de verset après une barre : la préférence de coupure à la barre ne
-- sépare jamais le ℣ (ou ℟) de la barre qui le précède -- GR 1961 les colle
-- (Alleluia : le verset suit la double barre du jubilus sur le même système).
init = require "exsurge.init"
D = require "exsurge.drawing"

layout = (source, width, lineBreaking) ->
  ctxt = D.ChantContext.new!
  ctxt\setFont "Fake", 16, {}, { Regular: init.fakeFont }
  ctxt\setGlyphScaling 12 / ctxt.glyphPunctumWidth
  ctxt.barBreakPreference = 1
  ctxt.lineBreaking = lineBreaking if lineBreaking
  mappings = init.createMappingsFromSource ctxt, source
  score = init.Chant.ChantScore.new ctxt, mappings, false
  score\performLayout ctxt
  score\layoutChantLines ctxt, width
  score

endings = (score) ->
  out = {}
  for line in *score.lines
    index = line.notationsStartIndex + line.numNotationsOnLine
    notation = score.notations[index]
    out[#out + 1] = (notation and notation.className or "-") .. "@" .. index
  table.concat out, ","

sans = [[name: T;
%%
(c4) a(f) b(g) c(h) d(i) (::) e(j) f(k) (::)
]]
avec = [[name: T;
%%
(c4) a(f) b(g) c(h) d(i) (::) <sp>V/</sp>. e(j) f(k) (::)
]]

-- Largeur où la préférence coupe après la double barre quand la suite est
-- une syllabe ordinaire...
assert endings(layout sans, 260) == "DoubleBar@5,DoubleBar@8"
-- ... et ne la coupe pas quand la suite est un signe de verset : il reste
-- sur le même système que la barre.
assert endings(layout avec, 260) == "DoubleBar@8"

-- Même règle en découpage optimal (la pénalité de barre y est réduite au
-- prix ordinaire d'une fin d'élément quand un signe de verset suit).
assert endings(layout sans, 260, "optimal") == "DoubleBar@5,DoubleBar@8"
assert endings(layout avec, 260, "optimal") == "DoubleBar@8"

-- Sans caractère de verset, la préférence de barre reste entière : les deux
-- sources coupent au même endroit quand la suite est une syllabe.
assert endings(layout sans, 260) == endings(layout sans, 260, "optimal")

print "verse_bar_break_spec : OK"
