-- Espacement des joints entre éléments neumatiques.
--
-- Règles (spec utilisateur) :
--  - aucun espace ajouté pour un joint « ! » seul, ni au sein d'un élément
--    neumatique ordinaire (pes, clivis, torculus, climacus…) ;
--  - espacement requis aux coupures de neume (/ , // , blanc) et à leurs
--    formes insécables (!/ , !// , ! blanc) ;
--  - espacement requis pour les strophæ / pressus / pressus de rencontre,
--    c'est-à-dire les suites de notes à la même hauteur (hh, hhh, hhg,
--    ghhg…) ;
--  - une frontière implicite entre deux éléments vaut l'espace de « / »
--    (insécable), et un « ! » qui suit ne l'annule pas.
--
-- Les mesures sont absolues dans la ligne : position de la notation dans la
-- ligne + bbox d'encre de la note dans la notation.

E = require "exsurge.init"
D = require "exsurge.drawing"

layoutSource = (source, width = 400, textSize = 16, opts = {}) ->
  ctxt = D.ChantContext.new!
  ctxt\setFont "Fake", textSize, {}, { Regular: E.fakeFont }
  ctxt\setGlyphScaling 12 / ctxt.glyphPunctumWidth
  ctxt.unbreakableSyllableNotes = 0
  ctxt.unbreakableInitialNotes = 0
  ctxt.unbreakableFinalNotes = 0
  for key, value in pairs opts
    ctxt[key] = value
  mappings = E.createMappingsFromSource ctxt, source
  score = E.ChantScore.new ctxt, mappings, false
  score\performLayout ctxt
  score\layoutChantLines ctxt, width
  ctxt, score

layout = (content, width = 400, opts = {}) ->
  layoutSource "name: T;\n%%\n(c4) #{content} (::)\n", width, 16, opts

readFile = (path) ->
  f = io.open path, "rb"
  data = f\read "*a"
  f\close!
  data

-- Toutes les notes d'une syllabe, dans l'ordre, avec leur bbox d'encre
-- absolue dans la ligne et le neume qui les porte.
notesOf = (score) ->
  out = {}
  for notation in *score.notations
    if notation.isNeume
      for note in *notation.notes
        out[#out + 1] = {
          note: note
          neume: notation
          x: notation.bounds.x + note.bounds.x
          right: notation.bounds.x + note.bounds\right!
          staffPosition: note.staffPosition
        }
  out

-- Écarts entre notes consécutives (ink right -> ink left), en unités du moteur.
gapsOf = (syllable) ->
  ctxt, score = layout "a(#{syllable})"
  ns = notesOf score
  gaps = {}
  for i = 1, #ns - 1
    gaps[#gaps + 1] = ns[i + 1].x - ns[i].right
  { :ctxt, :ns, :gaps, :score }

-- Écart entre deux notations consécutives (position réelle dans la ligne).
notationGapsOf = (syllable) ->
  ctxt, score = layout "a(#{syllable})"
  list = {}
  for notation in *score.notations
    list[#list + 1] = notation if notation.isNeume
  gaps = {}
  for i = 1, #list - 1
    gaps[#gaps + 1] = list[i + 1].bounds.x - list[i].bounds\right!
  { :ctxt, :gaps, :list }

approx = (a, b) -> math.abs(a - b) < 1e-6

-- 1. Joint « ! » seul : colle, aucun espace ajouté.
{ :ctxt, :gaps } = gapsOf "g!h"
assert #gaps == 1 and approx(gaps[1], 0),
  "g!h : joint #{gaps[1]} au lieu de 0"

-- 2. Coupures explicites et formes insécables : NeumeSpace, jamais plus.
intra = ctxt.intraNeumeSpacing
punctum = ctxt.glyphPunctumWidth * ctxt.glyphScaling
for { syllable, expected } in *{
  { "g/h", intra }
  { "g//h", 2 * intra }
  { "g!/h", intra }
  { "g!//h", 2 * intra }
}
  m = notationGapsOf syllable
  assert #m.gaps == 1 and approx(m.gaps[1], expected),
    "#{syllable} : écart de notation #{m.gaps[1]} au lieu de #{expected}"
-- Le blanc vaut une note entière (largeur du punctum), insécable avec « ! ».
for syllable in *{ "g h", "g! h" }
  m = notationGapsOf syllable
  assert #m.gaps == 1 and approx(m.gaps[1], punctum),
    "#{syllable} : blanc #{m.gaps[1]} au lieu d'une note #{punctum}"

-- Un séparateur devant une note de même hauteur ne double pas la réserve.
for syllable in *{ "h/h", "h!/h", "h!//h" }
  m = gapsOf syllable
  expected = if syllable == "h!//h" then 2 * intra else intra
  assert #m.gaps == 1 and approx(m.gaps[1], expected),
    "#{syllable} : unisson #{m.gaps[1]} au lieu de #{expected}"
-- Le blanc, plus large que la réserve d'unisson, garde sa largeur.
for syllable in *{ "h h", "h! h" }
  m = gapsOf syllable
  assert #m.gaps == 1 and approx(m.gaps[1], punctum),
    "#{syllable} : unisson #{m.gaps[1]} au lieu du blanc #{punctum}"

-- 3. Unisson : la réserve de la distropha (intraNeumeSpacing). Les autres
-- joints de la séquence restent ceux de leur neume (clivis : 0).
for { syllable, expected } in *{
  { "hh", { intra } }
  { "hhh", { intra, intra } }
  { "hhg", { intra, 0 } }
}
  m = gapsOf syllable
  assert #m.gaps == #expected, "#{syllable} : #{#m.gaps} joints, #{#expected} attendus"
  for i = 1, #expected
    assert approx(m.gaps[i], expected[i]),
      "#{syllable} : joint #{i} = #{m.gaps[i]} au lieu de #{expected[i]}"
-- ghhg : Podatus (recouvrement volontaire du PodatusUpper), puis unisson
-- h-h à la réserve de la distropha, puis clivis 0.
m = gapsOf "ghhg"
assert #m.gaps == 3, "ghhg : #{#m.gaps} joints, 3 attendus"
assert m.gaps[1] < 0, "ghhg : recouvrement du PodatusUpper perdu (#{m.gaps[1]})"
assert approx(m.gaps[2], intra), "ghhg : unisson #{m.gaps[2]} au lieu de #{intra}"
assert approx(m.gaps[3], 0), "ghhg : clivis #{m.gaps[3]} au lieu de 0"

-- 4. Frontière implicite : même largeur que « / » (ici « !/ »), et le « ! »
-- qui suit ne l'annule pas : il ne colle que les deux notes qui l'encadrent.
implicit = gapsOf "hvGFe!fwg"
explicit = gapsOf "hvGF!/e!fwg"
assert #implicit.gaps == #explicit.gaps,
  "frontière implicite : #{#implicit.gaps} écarts contre #{#explicit.gaps}"
for i = 1, #explicit.gaps
  assert approx(implicit.gaps[i], explicit.gaps[i]),
    "frontière implicite : écart #{i} = #{implicit.gaps[i]} au lieu de #{explicit.gaps[i]}"
-- F et e sont les notes 3 et 4 de la suite ; e et f les notes 4 et 5.
assert approx(implicit.gaps[3], intra),
  "frontière implicite F->e : #{implicit.gaps[3]} au lieu de #{intra}"
assert approx(implicit.gaps[4], 0),
  "joint e!f : #{implicit.gaps[4]} au lieu de 0"

-- 5. Cas exclus : inchangés.
-- Pes : le PodatusUpper (aligné à droite) recouvre volontairement la note basse.
pes = gapsOf "gh"
assert pes.ns[2].right == pes.ns[1].right,
  "pes : le PodatusUpper n'est plus aligné à droite"
assert pes.gaps[1] < 0, "pes : recouvrement du PodatusUpper perdu (#{pes.gaps[1]})"
-- Clivis non-unisson : les deux notes se touchent, sans réserve ajoutée.
clivis = gapsOf "hg"
assert #clivis.gaps == 1 and approx(clivis.gaps[1], 0),
  "clivis : joint #{clivis.gaps[1]} au lieu de 0"
-- Torculus : chaîne ordinaire, aucun espace ajouté.
torculus = gapsOf "hih"
assert #torculus.gaps == 2 and approx(torculus.gaps[1], 0) and approx(torculus.gaps[2], 0),
  "torculus : joints #{table.concat torculus.gaps, ','} au lieu de 0,0"
-- Climacus : inclinata, chevauchement du port inchangé.
climacus = gapsOf "jIH"
assert #climacus.gaps >= 1 and climacus.gaps[#climacus.gaps] < 0,
  "climacus : chevauchement des inclinata perdu (#{climacus.gaps[#climacus.gaps]})"
-- Joint « ! » seul entre deux notes de même hauteur : colle volontairement.
joint = gapsOf "h!h"
assert #joint.gaps == 1 and approx(joint.gaps[1], 0),
  "h!h : joint #{joint.gaps[1]} au lieu de 0"

-- 6. Unisson avant un quilisma : le quilisma se colle, mais pas au point de
-- souder deux notes de même hauteur.
quilisma = gapsOf "hhw"
assert #quilisma.gaps == 1 and approx(quilisma.gaps[1], intra),
  "hhw : unisson #{quilisma.gaps[1]} au lieu de #{intra}"

-- 7. Cas du livre : toute suite de notes consécutives de même hauteur reçoit
-- la réserve, sans doubler un espace déjà posé (advanceBy, séparateur).
-- Les notes sont prises ligne par ligne (les coordonnées absolues de deux
-- lignes différentes ne se comparent pas).
notesPerLine = (score) ->
  out = {}
  for line in *score.lines
    ns = {}
    for idx = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 1
      notation = score.notations[idx + 1]
      continue unless notation and notation.isNeume
      for note in *notation.notes
        ns[#ns + 1] = {
          staffPosition: note.staffPosition
          x: notation.bounds.x + note.bounds.x
          right: notation.bounds.x + note.bounds\right!
        }
    out[#out + 1] = ns
  out

unisonGapsIn = (score) ->
  out = {}
  for ns in *notesPerLine score
    for i = 1, #ns - 1
      if ns[i].staffPosition == ns[i + 1].staffPosition
        out[#out + 1] = ns[i + 1].x - ns[i].right
  out

checkUnisons = (label, syllable, count, width = 400, opts = {}) ->
  ctxt, score = layout "a(#{syllable})", width, opts
  gaps = unisonGapsIn score
  assert #gaps == count, "#{label} : #{#gaps} unissons, #{count} attendus"
  for gap in *gaps
    assert gap > 0, "#{label} : unisson #{gap} non strictement positif"
    assert approx(gap, ctxt.intraNeumeSpacing),
      "#{label} : unisson #{gap} au lieu de #{ctxt.intraNeumeSpacing} (espace doublé ou manquant)"

-- 224-29, « li » de noli : j puis jv (virga) à l'unisson.
checkUnisons "ixjjvIG'", "ixjjvIG'", 1
-- 292-8, « Dó » de Dómini : hv puis h à l'unisson, juste après un « ! ».
checkUnisons "Dómini", "f_[oh:h]g_[oh:h]d_[oh:h]fv.efd.!fg!hvhg", 1
-- 1157-25, « min, » de Béniamin : jjj (deux joints) et hh de ijhhg.
checkUnisons "Béniamin", "jjjkvJ'IGh_g/h!iw!jvIHijhhg.", 3
-- 1268-7, « gá » de Congregáte : hh répétés.
checkUnisons "Congregáte", "hf/hhf//hhf//hhjvIH.!f!hhjvIH'/!ihh'hf", 6
-- Témoin non-unisson : dans hvhg, la clivis h-g garde son joint 0.
witness = gapsOf "hvhg"
assert approx(witness.gaps[2], 0),
  "hvhg : clivis h-g #{witness.gaps[2]} au lieu de 0"

-- 8. Mécanisme général : une chaîne noteAt de deux notes de même hauteur reçoit
-- la réserve (aucun GABC courant ne produit une telle chaîne hors fusion, où
-- la réserve est désactivée : le cas est vérifié directement sur le builder).
N = require "exsurge.neumes"
C = require "exsurge.chant"
ctxt = D.ChantContext.new!
ctxt\setFont "Fake", 16, {}, { Regular: E.fakeFont }
ctxt\setGlyphScaling 12 / ctxt.glyphPunctumWidth
ctxt.activeClef = C.Clef.default!
first = C.Note.new!
second = C.Note.new!
first.staffPosition = 5
second.staffPosition = 5
chain = N.Neume.new { first, second }
builder = N.NeumeBuilder.new ctxt, chain
builder\noteAt first, D.GlyphCode.PunctumQuadratum
builder\noteAt second, D.GlyphCode.PunctumQuadratum
chainGap = second.bounds.x - (first.bounds.x + first.bounds.width)
assert approx(chainGap, ctxt.intraNeumeSpacing),
  "chaîne noteAt d'unisson : #{chainGap} au lieu de #{ctxt.intraNeumeSpacing}"

-- 9. Compression de ligne : à tolérance de condensation 1 (celle de la
-- compression de veuve), un espace peut être réduit à néant. C'est le défaut
-- réel du « li » de noli (224-29) : deux j exactement adjacents. La réserve
-- d'unisson doit survivre à la compression, sans doubler les advanceBy.
compressed = (syllable, width = 116) ->
  layout "a(#{syllable})", width, { condensingTolerance: 1 }

checkCompressed = (label, syllable, count) ->
  ctxt, score = compressed syllable
  gaps = unisonGapsIn score
  assert #gaps == count, "#{label} : #{#gaps} unissons, #{count} attendus"
  for gap in *gaps
    assert gap > 0, "#{label} : unisson #{gap} non strictement positif"
    assert approx(gap, ctxt.intraNeumeSpacing),
      "#{label} : unisson #{gap} au lieu de #{ctxt.intraNeumeSpacing}"

-- 224-29, « li » de noli : clef, accidental x, j puis jv (virga) : 0 avant
-- correctif.
checkCompressed "ixjjvIG' compressé", "ixjjvIG'", 1
-- 1157-25, « min, » de Béniamin : jjj (deux joints) puis hh de ijhhg.
checkCompressed "Béniamin compressé", "jjjkvJ'IGh_g/h!iw!jvIHijhhg.", 3
-- 1268-7, « gá » de Congregáte : hh répétés.
checkCompressed "Congregáte compressé", "hf/hhf//hhf//hhjvIH.!f!hhjvIH'/!ihh'hf", 6
-- 292-8, « Dó » de Dómini : hv puis h.
checkCompressed "Dómini compressé", "f_[oh:h]g_[oh:h]d_[oh:h]fv.efd.!fg!hvhg", 1
-- hhg et ghhg : Apostropha/Clivis et Podatus/Clivis.
checkCompressed "hhg compressé", "hhg", 1
checkCompressed "ghhg compressé", "ghhg", 1
-- Distropha et tristropha : 6, jamais 12.
checkCompressed "hh compressé", "hh", 1
checkCompressed "hhh compressé", "hhh", 2

-- À la même largeur, les cas déjà corrects ne bougent pas.
jointCtxt, jointScore = compressed "h!h"
jointNs = notesOf jointScore
assert approx(jointNs[2].x - jointNs[1].right, 0),
  "h!h compressé : joint #{jointNs[2].x - jointNs[1].right} au lieu de 0"
clivisCtxt, clivisScore = compressed "hg"
clivisNs = notesOf clivisScore
assert approx(clivisNs[2].x - clivisNs[1].right, 0),
  "hg compressé : clivis #{clivisNs[2].x - clivisNs[1].right} au lieu de 0"
_, pesScore = compressed "gh"
pesNs = notesOf pesScore
assert pesNs[2].x < pesNs[1].right, "gh compressé : recouvrement du PodatusUpper perdu"

-- 10. Ligne entière de la pièce 224-29 (Veni Domine, copie du GABC du livre
-- dans test/fixtures), aux proportions du livre : paroles larges, texte à 30
-- pour un staff à 12, largeur de staff de 800 unités, keepWithinStaffRight
-- actif. C'est le chemin réel du PDF : keepWithinStaffRight rabat les
-- notations de droite vers la gauche et annulait l'espace j/jv du « li » de
-- noli (6 -> 0), sans passer par la condensation.
bookCtxt, bookScore = layoutSource readFile("test/fixtures/224-29.gabc"), 800, 30,
  { keepLyricsWithinStaffRight: true, condensingTolerance: 0.5 }
bookPairGap = nil
for line in *bookScore.lines
  prev = nil
  for idx = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 1
    notation = bookScore.notations[idx + 1]
    continue unless notation and notation.isNeume
    if prev and prev.notes[1] and prev.notes[1].sourceGabc == "j" and
        notation.notes[1] and notation.notes[1].sourceGabc == "jv"
      bookPairGap = notation.bounds.x - prev.bounds\right!
      break
    prev = notation
assert bookPairGap != nil, "224-29 : paire j/jv introuvable dans la ligne"
assert bookPairGap > 0, "224-29 : écart j/jv #{bookPairGap} non strictement positif"
assert approx(bookPairGap, bookCtxt.intraNeumeSpacing),
  "224-29 : écart j/jv #{bookPairGap} au lieu de #{bookCtxt.intraNeumeSpacing}"

-- 11. Espace de mot : la frontière li -> tar de 224-29 vaut au moins l'espace
-- inter-verbal, et le bémol x ne change pas cette valeur propre : il ajoute
-- une notation d'accidental en tête de syllabe, ce qui allonge la ligne et
-- déclenche keepWithinStaffRight. Sans x, l'écart est plus large.
M = require "exsurge.chantline"
wordSource = readFile "test/fixtures/224-29.gabc"
wordOpts = { keepLyricsWithinStaffRight: true, condensingTolerance: 1 }
wordCtxt, wordScore = layoutSource wordSource, 500, 16, wordOpts
interwordMinimum = wordCtxt.staffInterval * wordCtxt.dimensions.interwordspacenotes
assert interwordMinimum > 0

liTarGap = (score) ->
  for line in *score.lines
    prev = nil
    lastLyric = nil
    for idx = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 1
      notation = score.notations[idx + 1]
      continue unless notation and notation.isNeume
      text = if notation.lyrics and notation.lyrics[1] and notation.lyrics[1].originalText
        notation.lyrics[1].originalText
      else
        ""
      if prev and text == "tar" and lastLyric == "li"
        return notation.bounds.x - prev.bounds\right!
      lastLyric = text if text != ""
      prev = notation
  nil

withX = liTarGap wordScore
assert withX != nil, "224-29 : frontière li/tar introuvable"
assert withX >= interwordMinimum - 1e-6,
  "li->tar #{withX} sous l'espace inter-verbal #{interwordMinimum}"
-- Pas au plancher quand d'autres frontières de mot de la ligne gardent une
-- large marge : la correction se répartit au prorata des écarts retirables.
assert withX > interwordMinimum + 1e-6,
  "li->tar #{withX} collé au plancher #{interwordMinimum} alors que d'autres mots gardent leur marge"
_, noXScore = layoutSource wordSource\gsub("li%(ixjjvIG'%)", "li(ijjvIG')"), 500, 16, wordOpts
withoutX = liTarGap noXScore
assert withoutX != nil, "224-29 sans x : frontière li/tar introuvable"
assert withoutX > withX + 1e-6,
  "sans x, li->tar #{withoutX} devrait dépasser #{withX} (le x déclenche la compression)"

-- Toutes les frontières de mot de la ligne gardent au moins l'inter-verbal.
for line in *wordScore.lines
  prev = nil
  for idx = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 1
    notation = wordScore.notations[idx + 1]
    if notation and notation.isNeume and prev and prev.isNeume and M.startsWordWithLyrics(notation)
      gap = notation.bounds.x - prev.bounds\right!
      assert gap >= interwordMinimum - 1e-6,
        "frontière de mot #{gap} sous l'espace inter-verbal #{interwordMinimum}"
    prev = notation

-- 12. Frontière implicite avant hv (motif fhvGFg des graduels de mode 2) :
-- le zéro de raccord d'une note montante ne doit pas souder deux éléments
-- distincts ; l'écart vaut celui de « / », pas 0.
-- Écart absolu entre la note de source `before` et la suivante dont la source
-- commence par `after`.
gapBetweenSources = (syllable, before, after) ->
  ctxt, score = layout "a(#{syllable})", 100000
  ns = notesOf score
  for i = 1, #ns - 1
    srcA = ns[i].note.sourceGabc or ""
    srcB = ns[i + 1].note.sourceGabc or ""
    if srcA\sub(1, #before) == before and srcB\sub(1, #after) == after
      return ns[i + 1].x - ns[i].right
  nil

-- Même contexte avec « / » explicite : référence de l'espace attendu.
expected = gapBetweenSources "f/hvGFg", "f/", "hv"
assert expected != nil, "f/hvGFg : paire f/hv introuvable"
assert approx(expected, intra), "f/hvGFg : espace explicite #{expected} au lieu de #{intra}"
for syllable in *{ "fhvGFg", "d!efhvGFg", "g_[oh:h]fhvGFgvFE", "de'fhvGFgef", "g_[oh:h]fhvGFgf" }
  gap = gapBetweenSources syllable, "f", "hv"
  assert gap != nil, "#{syllable} : paire f/hv introuvable"
  assert approx(gap, expected),
    "#{syllable} : écart implicite f->hv #{gap} au lieu de #{expected} (espace de /)"

-- Le joint « ! » volontaire reste collé : d!e dans d!efhvGFg.
jointGap = gapBetweenSources "d!efhvGFg", "d!", "e"
assert jointGap != nil and approx(jointGap, 0),
  "d!efhvGFg : joint d!e #{tostring jointGap} au lieu de 0"

print "joint_spacing_spec: ok"
