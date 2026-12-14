-- Custos de fin de système : hauteur de la note suivante, position au bord
-- droit dégagée de la dernière notation, absence en fin de pièce et après une
-- barre finale (double barre).

init = require "exsurge.init"
D = require "exsurge.drawing"
Gabc = require "exsurge.gabc"
Chant = require "exsurge.chant"

layout = (source, width) ->
  ctxt = D.ChantContext.new!
  ctxt\setFont "Fake", 16, {}, { Regular: init.fakeFont }
  ctxt\setGlyphScaling 12 / ctxt.glyphPunctumWidth
  mappings = Gabc.createMappingsFromSource ctxt, source
  score = Chant.ChantScore.new ctxt, mappings, false
  score\performLayout ctxt
  score\layoutChantLines ctxt, width
  { :score, :ctxt }

firstNeumeAfter = (score, index) ->
  k = index + 1
  while k <= #score.notations
    notation = score.notations[k]
    if notation.isNeume and notation.notes and #notation.notes > 0
      return notation
    k += 1
  nil

lastNeumeOnLine = (score, line) ->
  last = nil
  for k = line.notationsStartIndex + 1, line.notationsStartIndex + line.numNotationsOnLine
    notation = score.notations[k]
    if notation.isNeume and notation.notes and #notation.notes > 0
      last = notation
  last

lastNotationOnLine = (score, line) ->
  score.notations[line.notationsStartIndex + line.numNotationsOnLine]

-- 1. Hauteur : la note suivante, pas la dernière note du système.
NOTES = [[name: Custos hauteur;
%%
(c3) a(g) b(h) c(i) d(j) e(k) f(l) g(m) h(n)
]]
{ :score, :ctxt } = layout NOTES, 150
assert #score.lines >= 2, "il faut au moins deux systèmes"
line = score.lines[1]
nextLine = score.lines[2]
custos = line.custos
assert custos, "custos attendu en fin de premier système"
lastNeume = lastNeumeOnLine score, line
nextNeume = firstNeumeAfter score, line.notationsStartIndex + line.numNotationsOnLine
assert lastNeume and nextNeume, "neumes encadrant la coupure introuvables"
lastPos = line.startingClef\pitchToStaffPosition lastNeume.notes[#lastNeume.notes].pitch
nextPos = nextLine.startingClef\pitchToStaffPosition nextNeume.notes[1].pitch
assert lastPos != nextPos, "le test doit distinguer dernière note et note suivante"
assert custos.staffPosition == nextPos,
  "hauteur du custos #{custos.staffPosition} != note suivante #{nextPos} (dernière note #{lastPos})"

-- 2. Position : bord droit du système, dégagée de la dernière notation, y
-- compris quand la ligne n'est pas justifiée et finit par une barre.
BAR = [[name: Custos x;
%%
(c3) a(g) b(h) (:) c(k) d(j)
]]
{ :score, :ctxt } = layout BAR, 200
line = score.lines[1]
assert #score.lines == 2, "la barre doit finir le premier système"
custos = line.custos
assert custos, "custos attendu après la barre, la pièce continuant"
last = lastNotationOnLine score, line
assert last.isDivider, "le système doit finir par une barre"
assert math.abs(custos.bounds\right! - line.staffRight) < 0.0001,
  "custos pas au bord droit (#{custos.bounds\right!} != #{line.staffRight})"
assert custos.bounds.x > last.bounds\right! + ctxt.intraNeumeSpacing,
  "custos collé à la dernière notation (#{custos.bounds.x} <= #{last.bounds\right!} + marge)"

-- 3. Pas de custos en fin de pièce.
for width in *{ 150, 800 }
  { :score } = layout NOTES, width
  lastLine = score.lines[#score.lines]
  assert lastLine.custos == nil, "aucun custos en fin de pièce (largeur #{width})"

-- 4. Pas de custos après une barre finale (double barre), même si des notes
-- suivent dans le score.
FINAL = [[name: Custos barre finale;
%%
(c3) a(g) b(h) c(i) d(j) (::) e(k) f(l) g(m)
]]
{ :score } = layout FINAL, 150
barLine = nil
for candidate in *score.lines
  if lastNotationOnLine(score, candidate).className == "DoubleBar"
    barLine = candidate
assert barLine, "un système doit finir par la double barre"
assert firstNeumeAfter(score, barLine.notationsStartIndex + barLine.numNotationsOnLine),
  "le test doit avoir des notes après la double barre"
assert barLine.custos == nil, "pas de custos après une barre finale"

print "custos_spec : OK"
