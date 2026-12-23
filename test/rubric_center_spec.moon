-- Une rubrique après un texte chanté (« nos. <i>ij.</i> ») n'attire pas la
-- note (centrage) et ne se coupe pas (césure intra-syllabe). Voir
-- docs/agents/rubrics.md.
--
-- Chaque contrôle est isolé : tous les échecs sont rapportés ensemble, pour
-- que la spec montre à la fois le centrage et la césure sur le code d'avant.

harnais = require "harnais"

gabc = (body) -> "name: RubricCenter;\n%%\n(c3) " .. body .. " (::)\n"

score_of = (body, width = 400, opts = {}) ->
  ctxt = harnais.context!
  for key, value in pairs opts
    ctxt[key] = value
  harnais.layout ctxt, gabc(body), width

-- Parole dont le texte source contient `needle`.
findLyric = (body, needle, width = 400, opts = {}) ->
  score = score_of body, width, opts
  for i = 0, #score.notations - 1
    for lyric in *score.notations[i + 1].lyrics or {}
      if lyric.originalText and lyric.originalText\find needle, 1, true
        return lyric, score
  error "parole introuvable : #{needle}"

failures = {}
check = (label, f) ->
  ok, err = pcall f
  failures[#failures + 1] = "#{label} : #{err}" unless ok

-- 1. Centrage : la note se centre sur le o de « nos. », pas sur le i de la
-- rubrique. « ii. » est la forme gravée de « ij. » en orthographe 1962.
for _, rubric in ipairs { "<i>ij.</i>", "<i>ii.</i>" }
  check "centrage sur #{rubric}", ->
    lyric = findLyric "Chri(h)ste,(gh) au(f)di(g) nos. " .. rubric .. "(h.)", "nos."
    assert lyric.vowelSegmentStart == 1,
      "voyelle #{lyric.vowelSegmentStart} au lieu de 1 (le o de nos)"
check "centrage sur son", ->
  lyric = findLyric "i(e)son. <i>ij.</i>(f.)", "son."
  assert lyric.vowelSegmentStart == 1,
    "voyelle #{lyric.vowelSegmentStart} au lieu de 1 (le o de son)"

-- 2. Césure : en fin de système, aucune frontière dans la rubrique (ni
-- au-delà du texte chanté). À cette largeur, l'ancien code coupait « nos. i- »
-- / « i. ».
litanies = "Chri(h)ste,(gh) au(f)di(g) nos. <i>ii.</i>(h.) (::) " ..
  "Chri(h)ste,(g) ex(h)áu(f)di(g) nos. <i>ii.</i>(h.)"
check "césure en fin de système", ->
  score = score_of litanies, 170, { hyphenateWithinSyllables: true }
  for line in *score.lines
    if line.intraSyllableSplit
      split = line.intraSyllableSplit
      error "césure intra-syllabe à l'offset #{split.offset} : « #{split.prefix.text}- » / « #{split.lyric.text} »"
check "candidats de césure", ->
  lyric = findLyric "nos. <i>ii.</i>(h.)", "nos."
  assert #lyric\intraSyllableCandidates! == 0, "une frontière de césure subsiste dans la rubrique"

-- 3. Témoins : sans texte chanté avant, centrage inchangé.
check "rubrique seule", ->
  lyric = findLyric "<i>ij.</i>(gh//efED.)", "ij."
  assert lyric.vowelSegmentStart == 0, "voyelle #{lyric.vowelSegmentStart} au lieu de 0"
check "astérisque et rubrique", ->
  lyric = findLyric "* <i>ij.</i>(ghGF)", "ij."
  assert lyric.vowelSegmentStart == 2, "voyelle #{lyric.vowelSegmentStart} au lieu de 2"

-- Rubrique AVANT le texte chanté : inchangé.
check "rubrique avant le texte", ->
  lyric = findLyric "<i>Ps.</i> Be(h)", "Ps."
  assert lyric.vowelSegmentStart == 5, "voyelle #{lyric.vowelSegmentStart} au lieu de 5"

-- Italique chanté : inchangé (pas une rubrique).
check "italique chanté ra", ->
  lyric = findLyric "o(g)<i>ra</i>(f)", "ra"
  assert lyric.vowelSegmentStart == 1, "voyelle #{lyric.vowelSegmentStart} au lieu de 1"
check "italique chanté tú", ->
  lyric = findLyric "vir<i>tú</i>tis(h)", "vir"
  assert lyric.vowelSegmentStart == 1, "voyelle #{lyric.vowelSegmentStart} au lieu de 1"

-- Deux mots romains sans rubrique : dernier mot comme aujourd'hui.
check "deux mots romains", ->
  lyric = findLyric "et ad(h)", "et ad"
  assert lyric.vowelSegmentStart == 3, "voyelle #{lyric.vowelSegmentStart} au lieu de 3"

-- 4. Centrage explicite : il garde la priorité sur le texte chanté.
check "centrage explicite", ->
  lyric = findLyric "nos. <i>{ij.}</i>(h.)", "nos."
  assert lyric.centerStartIndex == 5, "le centrage explicite doit rester à 5 : #{lyric.centerStartIndex}"
  assert lyric.vowelSegmentStart == 5, "voyelle #{lyric.vowelSegmentStart} au lieu de 5"

-- 5. Longueur chantée : texte moins les rubriques de fin (espaces compris).
checkLength = (label, body, needle, expected, width = 400, opts = {}) ->
  check label, ->
    lyric = findLyric body, needle, width, opts
    actual = lyric\sungLength!
    assert actual == expected, "longueur chantée #{actual} au lieu de #{expected}"

checkLength "longueur ij", "nos. <i>ij.</i>(h.)", "nos.", 4
checkLength "longueur ii", "nos. <i>ii.</i>(h.)", "nos.", 4
checkLength "longueur espace de fin", "nos. <i>ij.</i> (h.)", "nos.", 4
checkLength "longueur deux rubriques", "nos. <i>ij.</i> <i>Ps.</i>(h.)", "nos.", 4
checkLength "longueur rubrique seule", "<i>ij.</i>(h.)", "ij.", 3
checkLength "longueur astérisque", "* <i>ij.</i>(h.)", "*", 5
checkLength "longueur rubrique avant", "<i>Ps.</i> Be(h)", "Ps.", 6
checkLength "longueur deux mots", "et ad(h)", "et ad", 5
checkLength "longueur sans espace", "vir<i>tú</i>tis(h)", "vir", 8
-- Rubrique au milieu : rien n'est retiré.
checkLength "longueur rubrique au milieu", "nos. <i>ij.</i> sunt(h)", "nos.", 13
-- L'option de couleur ne change rien à la longueur chantée.
checkLength "longueur sans couleur", "nos. <i>ij.</i>(h.)", "nos.", 4, 400, { rubric_italics: false }
-- Connecteur présent dans les spans (syllabe de début de mot) : il ne compte pas.
checkLength "longueur avec connecteur", "nos. <i>ij.</i>(h)ter(g)", "nos.", 4, 60

if #failures > 0
  error "\n" .. table.concat failures, "\n"
print "rubric_center_spec: ok"
