-- Barres terminales de système : jamais centrées entre la dernière note et le
-- custos ; une barre intermédiaire reste centrée entre les notes ; le custos
-- ne chevauche jamais la barre. Un custos après une barre simple terminale est
-- légitime (la pièce continue), jamais après une double barre ni en fin de
-- pièce.

init = require "exsurge.init"
D = require "exsurge.drawing"
Gabc = require "exsurge.gabc"
Chant = require "exsurge.chant"

layout = (source, width) ->
  ctxt = D.ChantContext.new!
  ctxt\setFont "Fake", 16, {}, { Regular: init.fakeFont }
  ctxt\setGlyphScaling 12 / ctxt.glyphPunctumWidth
  ctxt.minimumDividerSpace = true
  ctxt.keepLyricsWithinStaffRight = true
  mappings = Gabc.createMappingsFromSource ctxt, source
  score = Chant.ChantScore.new ctxt, mappings, false
  score\performLayout ctxt
  score\layoutChantLines ctxt, width
  { :score, :ctxt }

lastNotationOnLine = (score, line) ->
  score.notations[line.notationsStartIndex + line.numNotationsOnLine]

lastNeumeOnLine = (score, line) ->
  last = nil
  for k = line.notationsStartIndex + 1, line.notationsStartIndex + line.numNotationsOnLine
    notation = score.notations[k]
    if notation.isNeume and notation.notes and #notation.notes > 0
      last = notation
  last

-- 1. Barre simple terminale avec custos (la pièce continue) : la barre est
-- après la dernière note, laissée avant le custos avec l'espace minimal, et
-- jamais au milieu de l'intervalle note-custos.
for bar in *{ "(:)", "(;)", "(,)" }
  source = "name: Barre terminale;\n%%\n(c3) a(g) b(h) #{bar} c(k) d(j)\n"
  { :score, :ctxt } = layout source, 150
  line = score.lines[1]
  barNotation = lastNotationOnLine score, line
  assert barNotation.isDivider, "#{bar} : le premier système doit finir par la barre"
  custos = line.custos
  assert custos, "#{bar} : custos attendu après une barre simple terminale"
  lastNeume = lastNeumeOnLine score, line
  assert lastNeume.bounds\right! < barNotation.bounds.x,
    "#{bar} : barre (#{barNotation.bounds.x}) avant la dernière note (#{lastNeume.bounds\right!})"
  minSpace = require("exsurge.signs").barSpace ctxt, barNotation
  assert barNotation.bounds\right! <= custos.bounds.x - minSpace + 0.01,
    "#{bar} : barre (#{barNotation.bounds\right!}) trop proche du custos (#{custos.bounds.x}, espace min #{minSpace})"
  assert custos.bounds\right! <= line.staffRight + 0.0001,
    "#{bar} : custos déborde du bord droit"
  center = (lastNeume.bounds\right! + custos.bounds.x - barNotation.bounds.width) / 2
  assert math.abs(barNotation.bounds.x - center) > 0.5,
    "#{bar} : la barre terminale est restée centrée entre la note et le custos"

-- 2. Double barre finale : pas de custos après elle, la barre est après la
-- dernière note (au bord droit si la ligne est justifiée).
FINAL = "name: Double barre terminale;\n%%\n(c4) a(f) b(g) c(h) (::) d(i) e(j)\n"
{ :score } = layout FINAL, 200
line = score.lines[1]
barNotation = lastNotationOnLine score, line
assert barNotation.className == "DoubleBar", "le système doit finir par la double barre"
assert line.custos == nil, "#{line.custos and line.custos.className} : pas de custos après une double barre"
lastNeume = lastNeumeOnLine score, line
assert barNotation.bounds.x > lastNeume.bounds\right!,
  "double barre (#{barNotation.bounds.x}) avant la dernière note (#{lastNeume.bounds\right!})"
assert math.abs(barNotation.bounds\right! - line.staffRight) < 0.01,
  "double barre pas au bord droit du système justifié (#{barNotation.bounds\right!} != #{line.staffRight})"

-- 3. Double barre intermédiaire : elle reste centrée entre les notes.
MID = "name: Double barre intermédiaire;\n%%\n(c4) a(f) b(g) (::) c(h) d(i)\n"
{ :score } = layout MID, 500
line = score.lines[1]
assert #score.lines == 1, "le cas intermédiaire doit tenir sur un seul système"
barIndex = nil
for k = line.notationsStartIndex + 1, line.notationsStartIndex + line.numNotationsOnLine
  if score.notations[k].className == "DoubleBar"
    barIndex = k
assert barIndex, "double barre intermédiaire introuvable"
bar = score.notations[barIndex]
prev = score.notations[barIndex - 1]
nxt = score.notations[barIndex + 1]
expected = (prev.bounds\right! + nxt.bounds.x - bar.bounds.width) / 2
assert math.abs(bar.bounds.x - expected) < 0.01,
  "double barre intermédiaire non centrée (#{bar.bounds.x} != #{expected})"
assert bar.bounds\right! < nxt.bounds.x,
  "double barre intermédiaire empiète sur la note suivante"

-- 4. Fin de pièce : aucun custos, quelle que soit la largeur.
for width in *{ 150, 800 }
  { :score } = layout FINAL, width
  lastLine = score.lines[#score.lines]
  assert lastLine.custos == nil, "aucun custos en fin de pièce (largeur #{width})"

print "terminal_bar_spec : OK"
