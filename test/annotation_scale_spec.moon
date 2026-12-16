-- Annotation au-dessus de la lettrine : annotationScale multiplie le corps
-- des deux lignes sans déplacer son centrage ni toucher aux notes et à la
-- lettrine ; à 1 le rendu reste identique octet pour octet.
require("gabc_env").set require "gabc_pure"
E = require "exsurge.init"
D = require "exsurge.drawing"
Engine = require "gabc_engine"

source = table.concat {
  "name: T;"
  "annotation: Comm.;"
  "annotation: 7;"
  "%%"
  "(c4) Al(f)le(g)lu(h)ia(i) (::)"
}, "\n"
source ..= "\n"

layout = (scale) ->
  ctxt = E.ChantContext.new!
  ctxt\setFont "Fake", 14.4, {}, { Regular: E.fakeFont }
  ctxt\setAnnotationScale scale if scale
  mappings = E.createMappingsFromSource ctxt, source
  score = E.ChantScore.new ctxt, mappings, true
  score.annotation = D.Annotations.new ctxt, "Comm.", "7"
  score\performLayout ctxt
  score\layoutChantLines ctxt, 400
  ctxt, score

-- 1. Hauteur de l'annotation (deux lignes) et espacement entre les lignes
-- multipliés par 0,8 ; largeur aussi ; notes et lettrine inchangées.
baseCtxt, baseScore = layout!
scaledCtxt, scaledScore = layout 0.8
baseAnn, scaledAnn = baseScore.annotation, scaledScore.annotation
assert math.abs(scaledAnn.bounds.height - 0.8 * baseAnn.bounds.height) < 1e-9,
  "hauteur de l'annotation non multipliée par 0,8 : #{scaledAnn.bounds.height} ≠ 0,8 × #{baseAnn.bounds.height}"
assert math.abs(scaledAnn.bounds.width - 0.8 * baseAnn.bounds.width) < 1e-9,
  "largeur de l'annotation non multipliée par 0,8"
assert math.abs(scaledAnn.bounds.x - baseAnn.bounds.x) < 1e-9,
  "le centrage de l'annotation a changé"
assert #scaledAnn.annotations == 2, "annotation à deux lignes"
assert math.abs(scaledAnn.annotations[2].bounds.y - 0.8 * baseAnn.annotations[2].bounds.y) < 1e-9,
  "la seconde ligne de l'annotation n'est pas à l'échelle"

baseCap, scaledCap = baseScore.dropCap, scaledScore.dropCap
for field in *{ "x", "y", "width", "height" }
  assert math.abs(scaledCap.bounds[field] - baseCap.bounds[field]) < 1e-9,
    "lettrine modifiée (#{field})"
assert #baseScore.notes == #scaledScore.notes, "nombre de notes changé"
for i = 1, #baseScore.notes
  a, b = baseScore.notes[i], scaledScore.notes[i]
  for field in *{ "x", "y", "width", "height" }
    assert math.abs(b.bounds[field] - a.bounds[field]) < 1e-9,
      "note #{i} modifiée (#{field})"

-- La clé de cache des tailles de lettrine et d'annotation porte l'échelle.
assert baseScore\dropCapAndAnnotationSizes! != scaledScore\dropCapAndAnnotationSizes!,
  "annotationScale absent de la clé de tailles"

-- 2. Rendu public : défaut et 1 identiques octet pour octet ; à 0,8, corps
-- de l'annotation et de ses deux lignes × 0,8, lignes de portée et notes aux
-- mêmes coordonnées, lettrine au même corps.
svg = (opts) ->
  rendered, err = Engine.render source, 400, opts
  assert rendered, "rendu impossible : #{err}"
  rendered
fontSize = (svg, cls) ->
  body = svg\match "%." .. cls .. "%{([^}]*)}"
  assert body, "classe #{cls} absente"
  tonumber body\match "font%-size:([%d%.]+)px"
annotationSizes = (svg) ->
  sizes = {}
  for size in svg\gmatch '<text[^>]-class="annotation"[^>]-font%-size="([%d%.]+)"'
    sizes[#sizes + 1] = tonumber size
  sizes
uses = (svg) ->
  out = {}
  for tag in svg\gmatch "<use[^>]*>"
    out[#out + 1] = tag
  out
staffLines = (svg) ->
  out = {}
  for tag in svg\gmatch "<line[^>]*>"
    out[#out + 1] = tag
  out

defaultSvg = svg {}
assert defaultSvg == svg { annotationScale: 1 },
  "annotationScale 1 change le rendu par défaut"
assert fontSize(defaultSvg, "annotation") == 12
scaledSvg = svg { annotationScale: 0.8 }
assert math.abs(fontSize(scaledSvg, "annotation") - 0.8 * fontSize(defaultSvg, "annotation")) < 1e-9,
  "corps CSS de l'annotation non mis à l'échelle"
baseSizes, scaledSizes = annotationSizes(defaultSvg), annotationSizes(scaledSvg)
assert #baseSizes == 2 and #scaledSizes == 2, "deux lignes d'annotation attendues"
for i = 1, 2
  assert math.abs(scaledSizes[i] - 0.8 * baseSizes[i]) < 1e-9,
    "ligne #{i} de l'annotation non mise à l'échelle"
assert fontSize(scaledSvg, "dropCap") == fontSize(defaultSvg, "dropCap"),
  "lettrine modifiée"
baseUses, scaledUses = uses(defaultSvg), uses(scaledSvg)
assert #baseUses == #scaledUses, "notes modifiées"
for i = 1, #baseUses
  assert baseUses[i] == scaledUses[i], "note #{i} déplacée"
assert table.concat(staffLines(defaultSvg), "\n") == table.concat(staffLines(scaledSvg), "\n"),
  "lignes de portée déplacées"

print "annotation_scale_spec: ok"
