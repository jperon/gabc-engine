-- Espacement des coupures neumatiques sous compression de ligne.
--
-- Règle : l'écart d'une coupure neumatique (« / », « // », blanc de mélisme,
-- frontière implicite entre deux éléments, formes insécables « !/ ») ne
-- descend jamais sous l'espace interneumatique ordinaire
-- (intraNeumeSpacing), même quand la ligne se comprime (condensingTolerance)
-- ou que keepWithinStaffRight rabat le bord droit. Les largeurs nominales
-- restent celles d'exsurge : / = intra, // = 2 intra, blanc = un punctum,
-- /0 = intra / 2.

E = require "exsurge.init"
D = require "exsurge.drawing"

layout = (content, width = 400, textSize = 16, opts = {}) ->
  ctxt = D.ChantContext.new!
  ctxt\setFont "Fake", textSize, {}, { Regular: E.fakeFont }
  ctxt\setGlyphScaling 12 / ctxt.glyphPunctumWidth
  ctxt.unbreakableSyllableNotes = 0
  ctxt.unbreakableInitialNotes = 0
  ctxt.unbreakableFinalNotes = 0
  for key, value in pairs opts
    ctxt[key] = value
  source = "name: T;\n%%\n(c4) #{content} (::)\n"
  mappings = E.createMappingsFromSource ctxt, source
  score = E.ChantScore.new ctxt, mappings, false
  score\performLayout ctxt
  score\layoutChantLines ctxt, width
  ctxt, score

approx = (a, b) -> math.abs(a - b) < 1e-6

neumes = (score) ->
  out = {}
  for notation in *score.notations
    out[#out + 1] = notation if notation.isNeume
  out

-- Écarts entre notations neumatiques consécutives, ligne par ligne (les
-- coordonnées de deux lignes différentes ne se comparent pas). Le couple
-- précédent/suivant est renvoyé pour écarter les cas hors sujet.
notationGaps = (score) ->
  out = {}
  for line in *score.lines
    prev = nil
    for idx = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 1
      notation = score.notations[idx + 1]
      continue unless notation and notation.isNeume
      if prev
        out[#out + 1] = { gap: notation.bounds.x - prev.bounds\right!, prev: prev, curr: notation }
      prev = notation
  out

-- Une notation se termine-t-elle par un punctum mora ? Le point est kerné
-- dans l'espace de queue (Markings.ts, Mora) : c'est une métrique de signe,
-- pas une coupure, et elle est traitée à part.
endsWithMora = (notation) ->
  last = notation.notes and notation.notes[#notation.notes]
  last and last.morae and #last.morae > 0

-- 1. Largeurs nominales : la protection des coupures ne change pas l'espacement
-- ordinaire d'exsurge.
ctxt = layout "a(iji/hih/ghFE.)"
intra = ctxt.intraNeumeSpacing
punctum = ctxt.glyphPunctumWidth * ctxt.glyphScaling
ns = neumes layout "a(h/g)"
assert #ns == 2, "h/g : deux neumes attendus"
slashNominal = ns[2].bounds.x - ns[1].bounds\right!
assert approx(slashNominal, intra), "h/g : coupure #{slashNominal} au lieu de #{intra}"

for { syllable, expected } in *{
  { "h//g", 2 * intra }
  { "h g", punctum }
  { "h/!g", intra }
  { "h!//g", 2 * intra }
  { "h/0g", intra / 2 }
}
  ns = neumes layout "a(#{syllable})"
  assert #ns == 2, "#{syllable} : deux neumes attendus"
  gap = ns[2].bounds.x - ns[1].bounds\right!
  assert approx(gap, expected), "#{syllable} : écart #{gap} au lieu de #{expected}"

-- Frontière implicite (aucun séparateur écrit) : même largeur que « / ».
implicit = neumes layout "a(hihgh)"
assert #implicit >= 2, "hihgh : deux neumes attendus"
assert approx(implicit[2].bounds.x - implicit[1].bounds\right!, slashNominal),
  "frontière implicite #{implicit[2].bounds.x - implicit[1].bounds\right!} ≠ / (#{slashNominal})"

-- 2. Compression : à 200 et 220 unités de large et tolérance 1, les coupures
-- gardent l'espace ordinaire (avant correctif : 2,08 et 3,75).
for width in *{ 400, 220, 200 }
  ctxt, score = layout "lo(iji/hih/ghFE.)", width, 16, { condensingTolerance: 1 }
  gaps = notationGaps score
  assert #gaps >= 2, "width #{width} : #{#gaps} écarts, au moins 2 attendus"
  for { :gap, :prev } in *gaps
    continue if endsWithMora prev
    assert gap >= ctxt.intraNeumeSpacing - 1e-6,
      "width #{width} : coupure #{gap} sous l'espace ordinaire #{ctxt.intraNeumeSpacing}"

-- Un « // » ne se comprime pas sous un « / » : même plancher.
for width in *{ 400, 220, 200 }
  ctxt, score = layout "lo(iji//hih//ghFE.)", width, 16, { condensingTolerance: 1 }
  for { :gap, :prev } in *notationGaps score
    continue if endsWithMora prev
    assert gap >= ctxt.intraNeumeSpacing - 1e-6,
      "width #{width} : « // » #{gap} sous l'espace ordinaire #{ctxt.intraNeumeSpacing}"

-- 3. keepWithinStaffRight : le rabattement du bord droit ne mange pas non plus
-- les coupures (passage du livre, « lo » de « a sǽculo », 670-56).
ctxt, score = layout "lo(jv.iji//hihghFE.)", 200, 30,
  { keepLyricsWithinStaffRight: true, condensingTolerance: 0.5 }
seen = 0
for { :gap, :prev } in *notationGaps score
  continue if endsWithMora prev
  seen += 1
  assert gap >= ctxt.intraNeumeSpacing - 1e-6,
    "livre : coupure #{gap} sous l'espace ordinaire #{ctxt.intraNeumeSpacing}"
assert seen > 0, "livre : aucune coupure mesurée"

-- 4. Les joints « ! » volontaires restent collés : la protection ne les élargit
-- pas.
ns = neumes layout "a(h!g)"
assert approx(ns[2].bounds.x - ns[1].bounds\right!, 0),
  "h!g : joint #{ns[2].bounds.x - ns[1].bounds\right!} au lieu de 0"

print "neume_cut_spacing_spec: ok"
