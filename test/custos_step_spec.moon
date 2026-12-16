-- Custos devant une note altérée au-delà de l'octave : sous la clé c2, un
-- bémol sur le poste de Do donne step -1 (Do♭ = Si de l'octave précédente).
-- La position du custos doit rester calculable (stepToStaffOffset périodique).

init = require "exsurge.init"
D = require "exsurge.drawing"
Gabc = require "exsurge.gabc"
Chant = require "exsurge.chant"
{ :Pitch } = require "exsurge.core"

layout = (source, width) ->
  ctxt = D.ChantContext.new!
  ctxt\setFont "Fake", 16, {}, { Regular: init.fakeFont }
  ctxt\setGlyphScaling 12 / ctxt.glyphPunctumWidth
  mappings = Gabc.createMappingsFromSource ctxt, source
  score = Chant.ChantScore.new ctxt, mappings, false
  score\performLayout ctxt
  score\layoutChantLines ctxt, width
  { :score, :ctxt }

-- fxf : note f (poste 3 sous la clé c2 = Do), bémol au même poste, note f,
-- comme « vi(fxf|///vi) » dans test/offertoire-ad-te-domine.gabc. La seconde
-- note a step -1 (Do♭ = Si, octave inférieure).
SOURCE = [[name: Custos altération;
%%
(c2) a(f) b(e) c(d) x(fxf) e(e) f(d) g(c)
]]

for width in *{ 60, 140 }
  ok, result = pcall layout, SOURCE, width
  assert ok, "plantage à la largeur #{width} : #{result}"
  { :score } = result
  hasFlatDo = false
  for notation in *score.notations
    if notation.notes
      for note in *notation.notes
        if note.pitch and note.pitch.step == -1
          hasFlatDo = true
  assert hasFlatDo, "le GABC doit produire un Do♭ (step -1)"
  for line in *score.lines
    if line.custos
      assert type(line.custos.staffPosition) == "number",
        "custos sans hauteur (largeur #{width})"
  first = score.lines[1]
  assert first.custos, "custos attendu en fin de premier système (largeur #{width})"
  assert first.custos.staffPosition == 2,
    "le custos de Do♭ doit viser Si (poste 2), pas #{first.custos.staffPosition} (largeur #{width})"

-- La table des hauteurs est périodique : 12 degrés = 7 postes.
assert Pitch.stepToStaffOffset(-1) == -1, "stepToStaffOffset(-1)"
assert Pitch.stepToStaffOffset(12) == 7, "stepToStaffOffset(12)"

print "custos_step_spec : OK"
