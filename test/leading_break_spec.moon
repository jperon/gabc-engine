-- Un saut de ligne avant toute note (GABC « (c4)( ) (Z-) », puis « % »,
-- puis Glória) ne doit pas produire de système vide : Gregorio refuse un
-- saut de ligne sur la première syllabe (src/gabc/gabc-score-determination.c,
-- gabc_check_score_integrity : « line break is not supported on the first
-- syllable »), et une portée sans note ne serait qu'une clé.

ex = require("exsurge")
Drawing = require("exsurge.drawing")
Gabc = require("exsurge.gabc")
Chant = require("exsurge.chant")

SCREEN_W, SCREEN_H = 800, 1100
scale = math.min(SCREEN_W, SCREEN_H) / 600
MARGIN = math.ceil 15 * scale
KOBO_WIDTH = SCREEN_W - 2 * MARGIN
KOBO_STAFF = math.ceil(12 * scale) / 2
KOBO_TEXT = math.ceil 18 * scale

-- Même mise en page que le moteur, avec la police factice du contrat.
layout = (source, width = KOBO_WIDTH, opts = {}) ->
  ctxt = Drawing.ChantContext.new!
  ctxt\setFont "Fake", KOBO_TEXT, {}, { Regular: ex.fakeFont }
  ctxt\setGlyphScaling KOBO_STAFF / ctxt.glyphPunctumWidth
  for key, value in pairs opts
    ctxt[key] = value
  mappings = Gabc.createMappingsFromSource ctxt, source
  score = Chant.ChantScore.new ctxt, mappings, false
  score\performLayout ctxt
  score\layoutChantLines ctxt, width
  score

-- Début réel du GABC 14104 (Gloria du Venite, ton 6f festivus) : clé,
-- syllabe vide, saut de ligne forcé (Z-), séparateur de verset, puis notes.
SOURCE = [[name:Venite exsultemus (mode 6f festivus);
mode:6;
%%
(c4)( ) (Z-)
%
Gló(fh)ri(j)a(j) Pa(j)tri(h) et(i) Fí(i)li(h)o,(h) (,) 
et(h) Spi(h)rí(g)tu(h)i(f) Sanc(ggO1)to,(f) (;)
]]

noted = (line, score) ->
  for k = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 1
    n = score.notations[k + 1]
    return true if n and n.isNeume and n.notes and #n.notes > 0
  false

check = (label, opts) ->
  score = layout SOURCE, KOBO_WIDTH, opts
  print "#{label} : #{#score.lines} système(s)"
  for i, line in ipairs score.lines
    assert noted(line, score),
      "#{label} : le système #{i} n'a aucune note (clé/saut de ligne seulement)"
    print "  système #{i} : #{line.numNotationsOnLine} notation(s)"

check "glouton"
check "optimal", { lineBreaking: "optimal" }
print "leading_break_spec : OK"
