-- Veuve finale : un dernier système réduit à un reliquat (une note, un mot
-- bref) est ramené sur le précédent par compression, ou rééquilibré. Voir
-- docs/agents/linebreaking.md.

ex = require("exsurge")
Drawing = require("exsurge.drawing")
Gabc = require("exsurge.gabc")
Chant = require("exsurge.chant")

-- Défauts du contexte : évitement activé, un neume, 15 % de la ligne, et une
-- compression maximale de 50 % par espace.
ctxt = Drawing.ChantContext.new!
assert ctxt.avoidFinalWidow == true
assert ctxt.widowNeumes == 1
assert ctxt.widowWidth == 0.15
assert ctxt.widowMaxCompression == 0.5

-- « Alleluia » tient en quatre syllabes : au gré des largeurs, la finale tombe
-- seule sur son système.
SOURCE = [[name: Veuve;
%%
(c4) Al(f)le(g)lú(h)ia(i) (::)
]]

layout = (width, opts = {}) ->
  ctxt = Drawing.ChantContext.new!
  ctxt\setFont "Fake", 16, {}, { Regular: ex.fakeFont }
  ctxt\setGlyphScaling 12 / ctxt.glyphPunctumWidth
  for key, value in pairs opts
    ctxt[key] = value
  mappings = Gabc.createMappingsFromSource ctxt, SOURCE
  score = Chant.ChantScore.new ctxt, mappings, false
  score\performLayout ctxt
  score\layoutChantLines ctxt, width
  score

-- Nombre de neumes du dernier système (et de chaque système, pour le détail).
neumes = (score) ->
  counts = {}
  for line in *score.lines
    count = 0
    for k = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 1
      notation = score.notations[k + 1]
      count += 1 if notation.isNeume and notation.notes and #notation.notes > 0
    counts[#counts + 1] = count
  counts

summary = (score) -> table.concat neumes(score), ","

-- Aucune note ne déborde du système et deux neumes consécutifs ne se
-- chevauchent pas.
checkWithinLine = (score, label) ->
  for li, line in ipairs score.lines
    for k = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 1
      notation = score.notations[k + 1]
      assert notation.bounds\right! <= line.staffRight + 0.0001,
        "#{label} : système #{li}, notation #{k} déborde"
      prev = score.notations[k]
      if k > line.notationsStartIndex and prev and prev.isNeume and notation.isNeume
        assert notation.bounds.x >= prev.bounds\right! - 0.0001,
          "#{label} : système #{li}, notations #{k - 1}/#{k} se chevauchent"
      if k > line.notationsStartIndex and prev then
        for j = 1, math.min(#prev.lyrics, #notation.lyrics)
          p, c = prev.lyrics[j], notation.lyrics[j]
          if p and c and p.originalText and c.originalText
            assert c\getLeft! >= p\getRight! - 0.0001,
              "#{label} : système #{li}, paroles #{k - 1}/#{k} se chevauchent"

for breaker in *{ "greedy", "optimal" }
  opts = { lineBreaking: breaker }
  label = breaker
  -- Avant : la finale « ia » occupe seule le dernier système.
  off = layout 130, { lineBreaking: breaker, avoidFinalWidow: false }
  assert summary(off) == "3,1", "#{label} : avant, 3,1 attendu, vu #{summary off}"
  -- Après : rééquilibrage en reportant une syllabe du système précédent.
  on = layout 130, opts
  assert summary(on) == "2,2", "#{label} : rééquilibrage, 2,2 attendu, vu #{summary on}"
  checkWithinLine on, label

  -- Largeur 140 : la compression suffit, le reliquat tient sur le précédent.
  off = layout 140, { lineBreaking: breaker, avoidFinalWidow: false }
  assert summary(off) == "3,1", "#{label} : avant 140, 3,1 attendu, vu #{summary off}"
  on = layout 140, opts
  assert summary(on) == "4", "#{label} : compression, 4 attendu, vu #{summary on}"
  checkWithinLine on, label

  -- Compression maximale : à 30 %, la même ligne ne tient plus, le
  -- rééquilibrage prend le relais ; à 50 % (défaut), elle tient.
  assert summary(layout(140, { lineBreaking: breaker, widowMaxCompression: 0.3 })) == "2,2"
  assert summary(layout(140, opts)) == "4"

  -- Seuils du reliquat : sans le seuil en neumes, une largeur relative de
  -- 5 % ne reconnaît pas la veuve, 50 % la reconnaît.
  assert summary(layout(130, {
    lineBreaking: breaker, widowNeumes: 0, widowWidth: 0.05
  })) == "3,1"
  assert summary(layout(130, {
    lineBreaking: breaker, widowNeumes: 0, widowWidth: 0.5
  })) == "2,2"

  -- Désactivation : la découpe reste exactement celle d'avant.
  assert summary(layout(130, { lineBreaking: breaker, avoidFinalWidow: false })) == "3,1"

print "widow_spec: ok"
