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

layout = (content, width = 400) ->
  ctxt = D.ChantContext.new!
  ctxt\setFont "Fake", 16, {}, { Regular: E.fakeFont }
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
for { syllable, expected } in *{
  { "g/h", intra }
  { "g//h", 2 * intra }
  { "g h", intra }
  { "g!/h", intra }
  { "g!//h", 2 * intra }
  { "g! h", intra }
}
  m = notationGapsOf syllable
  assert #m.gaps == 1 and approx(m.gaps[1], expected),
    "#{syllable} : écart de notation #{m.gaps[1]} au lieu de #{expected}"

-- Un séparateur devant une note de même hauteur ne double pas la réserve.
for syllable in *{ "h/h", "h h", "h!/h", "h!//h", "h! h" }
  m = gapsOf syllable
  expected = if syllable == "h!//h" then 2 * intra else intra
  assert #m.gaps == 1 and approx(m.gaps[1], expected),
    "#{syllable} : unisson #{m.gaps[1]} au lieu de #{expected}"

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

print "joint_spacing_spec: ok"
