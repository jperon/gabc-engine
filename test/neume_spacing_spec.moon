-- Réserve latérale intra-neume et stem hors de l'interstice.
--
-- Les glyphes de gabc-engine sont des boîtes d'encre pure (aucune chasse) :
-- chaîner deux `noteAt` sans espace soudait les encres (pièce 777, « cá » de
-- multiplicábitur, séquence `hihhghvGFg`). Voir
-- docs/agents/defaut-espacement-intra-neume.md côté graduale.

Drawing = require "exsurge.drawing"
Gabc = require "exsurge.gabc"
Chant = require "exsurge.chant"
init = require "exsurge.init"

SOURCE = [[name: NeumeSpacing;
%%
(c4) cá(ixff/hihhghvGFg)bi(e)tur. (::)
]]

layout = ->
  ctxt = Drawing.ChantContext.new!
  ctxt\setFont "Fake", 16, {}, { Regular: init.fakeFont }
  ctxt\setGlyphScaling 12 / ctxt.glyphPunctumWidth
  mappings = Gabc.createMappingsFromSource ctxt, SOURCE
  score = Chant.ChantScore.new ctxt, mappings, false
  score\performLayout ctxt
  score, ctxt

score, ctxt = layout!

-- Plancher typographique : la réserve ne peut pas être plus fine que deux
-- traits de neume, et suit `intraNeumeSpacing`.
floorGap = math.max ctxt.intraNeumeSpacing, ctxt.neumeLineWeight * 2
assert floorGap > 0

notesOf = (notation) ->
  out = {}
  for note in *notation.notes
    out[#out + 1] = note
  out

-- Stems : les visualisateurs de trait sont des `rect`; les notes, des glyphes.
stemsOf = (notation) ->
  out = {}
  for viz in *notation.visualizers
    if viz.svgTag == "rect" and viz.bounds
      out[#out + 1] = viz
  out

-- (a) Écart minimal entre notes consécutives chaînées par `noteAt`.
assertNoteChainSpacing = (notation) ->
  notes = notesOf notation
  assert #notes >= 2, "notation sans chaîne de notes"
  for i = 1, #notes - 1
    previous = notes[i]
    following = notes[i + 1]
    -- Un glyphe aligné à droite (PodatusUpper) est posé en recouvrement
    -- volontaire sur la note précédente : il ne reçoit pas de réserve.
    continue if following.glyphVisualizer.align == "right"
    gap = following.bounds.x - (previous.bounds.x + previous.bounds.width)
    assert gap >= floorGap - 1e-9,
      "écart #{gap} < plancher #{floorGap} (#{notation.className} note #{i})"

-- (b) Aucun stem ne chevauche la bbox d'une note du même neume. Le trait peut
-- toucher le bord (le stem de clivis affleure la note qu'il prolonge), mais pas
-- mordre dedans : c'est ce qui le mettait « dans l'interstice ».
assertStemsOutsideNotes = (notation) ->
  stems = stemsOf notation
  notes = notesOf notation
  for stem in *stems
    sx0 = stem.bounds.x
    sx1 = stem.bounds.x + stem.bounds.width
    sy0 = stem.bounds.y
    sy1 = stem.bounds.y + stem.bounds.height
    for note in *notes
      nx0 = note.bounds.x
      nx1 = note.bounds.x + note.bounds.width
      ny0 = note.bounds.y
      ny1 = note.bounds.y + note.bounds.height
      overlapX = math.min(sx1, nx1) - math.max(sx0, nx0)
      overlapY = math.min(sy1, ny1) - math.max(sy0, ny0)
      assert not (overlapX > 1e-9 and overlapY > 1e-9),
        "stem [#{sx0}, #{sx1}] chevauche la note [#{nx0}, #{nx1}] (#{notation.className})"

-- La séquence doit produire le torculus `hih` (3 puncta, chaîne `noteAt`) et
-- la clivis `hg` (stem descendant) du cas signalé.
byClass = {}
for notation in *score.notations
  if notation.notes and notation.className
    byClass[notation.className] = notation

assert byClass.Torculus, "torculus absent de la séquence"
assert byClass.Clivis, "clivis absente de la séquence"
assert #byClass.Torculus.notes == 3
assert #byClass.Clivis.notes == 2

assertNoteChainSpacing byClass.Torculus
assertNoteChainSpacing byClass.Clivis
assertStemsOutsideNotes byClass.Clivis

-- Non-régression : les neumes espacés explicitement par `advanceBy` (distropha)
-- et les glyphes alignés à droite (podatus) gardent leur largeur d'avant.
widthOf = (notation) ->
  left = math.huge
  right = -math.huge
  for viz in *notation.visualizers
    if viz.bounds
      left = math.min left, viz.bounds.x
      right = math.max right, viz.bounds.x + viz.bounds.width
  right - left

assert widthOf(byClass.Distropha) == ctxt.intraNeumeSpacing + 2 * ctxt.staffInterval,
  "la distropha ne doit pas recevoir de réserve supplémentaire"

print "neume_spacing_spec: ok (plancher #{floorGap})"
