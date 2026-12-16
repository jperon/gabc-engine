-- Descente de la ligne de paroles : elle ne se calcule que sur l'encre de
-- notation réellement au-dessus d'un texte, avec la marge habituelle sous la
-- portée. Une note de mélisme sans syllabe, un custos ou un signe plus bas
-- ailleurs dans le système ne descendent plus toute la ligne.

js = require("exsurge.js")
ex = require("exsurge")
Drawing = require("exsurge.drawing")
Gabc = require("exsurge.gabc")
Chant = require("exsurge.chant")

-- Police dont « Q » monte plus haut que le reste : l'ascendante d'un texte
-- éloigné ne doit pas s'apparier avec une note grave sous un autre texte.
tallFont =
  unitsPerEm: 1000
  layout: (text) ->
    ascent = if text\find "Q", 1, true then 1000 else 700
    { advanceWidth: 500 * js.length16(text), bbox: { minX: 0, maxY: ascent, height: 900 } }

layout = (source) ->
  ctxt = Drawing.ChantContext.new!
  ctxt\setFont "Fake", 16, {}, { Regular: tallFont }
  mappings = Gabc.createMappingsFromSource ctxt, source
  score = Chant.ChantScore.new ctxt, mappings, false
  score\performLayout ctxt
  score\layoutChantLines ctxt, 1200
  assert #score.lines == 1, "lyric_descent_spec : un seul système attendu"
  line = score.lines[1]
  maxOrigin = 0
  lowestNote = -math.huge
  for i = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 1
    notation = score.notations[i + 1]
    for lyric in *notation.lyrics
      if lyric.text and lyric.text != ""
        maxOrigin = math.max maxOrigin, lyric.origin.y
    if notation.isNeume
      for note in *notation.notes
        lowestNote = math.max lowestNote, note.bounds.y + note.bounds.height
  {
    :ctxt
    :line
    :maxOrigin
    :lowestNote
    margin: ctxt.minSpaceBelowStaff * ctxt.staffInterval
    staffBottom: (ctxt.staffLineWeight / 2 - 1) * ctxt.staffInterval
  }

near = (a, b, label) ->
  assert math.abs(a - b) < 1e-6, "#{label} : #{a} ≠ #{b}"

-- 1. Système sans note grave : la ligne de paroles garde sa position normale,
-- juste sous la portée.
normal = layout [[name: T;
%%
(c4) Mi(f) se(g) (::)
]]
near normal.line.lyricLineBaseline, normal.staffBottom + normal.margin + normal.maxOrigin,
  "système normal : ligne de base"

-- 2. Note grave sous une syllabe : les paroles la dégagent, avec la même marge
-- que sous la portée.
low = layout [[name: T;
%%
(c4) Mi(a) se(g) (::)
]]
assert low.lowestNote > low.staffBottom, "lyric_descent_spec : la note devrait être sous la portée"
near low.line.lyricLineBaseline - low.maxOrigin, low.lowestNote + low.margin,
  "note grave sous une syllabe : haut des paroles"

-- 3. Note grave d'un mélisme sans syllabe : elle ne descend pas la ligne,
-- contrairement à la même note dans une syllabe.
melisma = layout [[name: T;
%%
(c4) Mi(f) (a) se(g) (::)
]]
highMelisma = layout [[name: T;
%%
(c4) Mi(f) (h) se(g) (::)
]]
assert melisma.lowestNote > melisma.staffBottom,
  "lyric_descent_spec : le mélisme devrait descendre sous la portée"
near melisma.line.lyricLineBaseline, highMelisma.line.lyricLineBaseline,
  "mélisme grave : ligne de base inchangée"

-- 4. Ascendante haute loin de la note grave : chaque texte n'est apparié
-- qu'avec l'encre qui le surplombe.
apart = layout [[name: T;
%%
(c4) Mi(a) se(g) Quí(h) (::)
]]
plain = layout [[name: T;
%%
(c4) Mi(a) se(g) mi(h) (::)
]]
near apart.line.lyricLineBaseline, plain.line.lyricLineBaseline,
  "ascendante éloignée : ligne de base"
near apart.line.lyricLineBaseline - 10.08, apart.lowestNote + apart.margin,
  "ascendante éloignée : la syllabe grave seule décide"

-- 5. Ascendante haute juste au-dessus de la note grave : elle est dégagée
-- avec sa propre hauteur.
together = layout [[name: T;
%%
(c4) Quí(a) se(g) (::)
]]
near together.line.lyricLineBaseline - together.maxOrigin, together.lowestNote + together.margin,
  "ascendante au-dessus de la note grave"

print "lyric_descent_spec: ok"
