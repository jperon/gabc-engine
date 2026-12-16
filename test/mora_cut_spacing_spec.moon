-- Écart entre un punctum mora et le neume suivant, à une coupure neumatique.
--
-- Règle : l'espace de coupure se mesure après l'encre du point (la notation
-- qui porte le point s'étend jusqu'à son bord droit), et sa largeur ne dépend
-- ni de la forme de la note pointée (punctum ou inclinatum) ni de la position
-- explicite du point (« . », « .0 » dessous, « .1 » dessus). Avant correctif,
-- le punctum mora terminant un neume réduisait l'espace de queue de son
-- origine de glyphe : la virga suivante venait à 3,12 pt du point au lieu de
-- 6 (intraNeumeSpacing), alors qu'un inclinatum pointé gardait 6.

E = require "exsurge.init"
D = require "exsurge.drawing"

layout = (content, width = 400, textSize = 16) ->
  ctxt = D.ChantContext.new!
  ctxt\setFont "Fake", textSize, {}, { Regular: E.fakeFont }
  ctxt\setGlyphScaling 12 / ctxt.glyphPunctumWidth
  ctxt.unbreakableSyllableNotes = 0
  ctxt.unbreakableInitialNotes = 0
  ctxt.unbreakableFinalNotes = 0
  source = "name: T;\n%%\n(c4) #{content} (::)\n"
  mappings = E.createMappingsFromSource ctxt, source
  score = E.ChantScore.new ctxt, mappings, false
  score\performLayout ctxt
  score\layoutChantLines ctxt, width
  ctxt, score

-- Écart entre le bord droit de la notation pointée (le point compris) et le
-- neume suivant. Le motif doit tenir sur une ligne.
dotToNextGap = (content) ->
  ctxt, score = layout content
  prev = nil
  for notation in *score.notations
    continue unless notation.isNeume
    if prev
      last = prev.notes[#prev.notes]
      if last.morae and #last.morae > 0
        return ctxt, notation.bounds.x - prev.bounds\right!
    prev = notation
  error "aucune notation pointée suivie d'un neume dans #{content}"

-- Les deux motifs du défaut (Béniamin et « Qui regis »), plus les positions
-- explicites .0 (dessous) et .1 (dessus), et les deux formes de note pointée.
cases = {
  "f.hvGF'g"
  "f.0hvGF'g"
  "f.1hvGF'g"
  "hF.hvF'Ef"
  "hF.0hvF'Ef"
  "hF.1hvF'Ef"
}

reference = nil
for pattern in *cases
  c, gap = dotToNextGap "(#{pattern})"
  reference = gap unless reference
  assert math.abs(gap - reference) <= 0.5,
    "#{pattern} : écart point→neume #{gap} ≠ #{reference} (autre motif)"
  assert math.abs(gap - c.intraNeumeSpacing) <= 0.5,
    "#{pattern} : écart point→neume #{gap} au lieu de l'espace interneumatique #{c.intraNeumeSpacing}"

print "mora_cut_spacing_spec: ok"
