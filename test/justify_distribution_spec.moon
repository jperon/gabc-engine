-- Répartition de la justification (justifyBetweenSyllables) : l'espace
-- disponible est réparti sur tous les points utilisables (syllabes intra-mot,
-- espaces autour des barres), sans plafond qui laisserait la ligne non
-- remplie et sans concentration sur un seul écart. Voir
-- docs/agents/linebreaking.md.

E = require "exsurge.init"
D = require "exsurge.drawing"

SOURCE = "name: T;\n%%\n(c4) Ky(f)ri(g)e(h) (:) le(j)i(j)son(k) (:) Chri(l)ste(m) (:) e(n)le(o)i(p)son.(q) (::)\n"
WORDS = "name: T;\n%%\n(c4) a(f) b(g) c(h) d(i) (:) e(j) f(k) g(l) h(m) (::)\n"

layout = (source, width, opts = {}) ->
  ctxt = D.ChantContext.new!
  ctxt\setFont "Fake", 16, {}, { Regular: E.fakeFont }
  ctxt\setGlyphScaling 12 / ctxt.glyphPunctumWidth
  for key, value in pairs opts
    ctxt[key] = value
  score = E.ChantScore.new ctxt, E.createMappingsFromSource(ctxt, source), false
  score\performLayout ctxt
  score\layoutChantLines ctxt, width
  ctxt, score

breaks = (score) ->
  out = {}
  for line in *score.lines
    index = line.notationsStartIndex + line.numNotationsOnLine
    notation = score.notations[index]
    out[#out + 1] = (notation and notation.className or "-") .. "@" .. index
  table.concat out, ","

-- 1. Ligne pleine à plusieurs points : l'excédent est égalisé sur tous les
-- points (syllabes intra-mot comprises), aucun écart ne dépasse une fraction
-- raisonnable du total, et la ligne est entièrement justifiée (le plafond
-- maxextraspace ne laisse plus de reliquat au bord droit).
ctxt, wide = layout SOURCE, 100000, { greedyStretchLimit: false, justifyBetweenSyllables: true }
ctxt, on = layout SOURCE, 600, { greedyStretchLimit: false, justifyBetweenSyllables: true }
line = on.lines[1]
points = #(line.toJustify or {})
assert line.justify, "ligne 1 doit être justifiée"
assert points == 8, "points de justification attendus : 8, obtenus #{points}"
assert line\getWhitespaceOnRight(ctxt) <= 0.5,
  "la ligne doit être remplie, blanc résiduel #{line\getWhitespaceOnRight ctxt} pt"
stop = line.notationsStartIndex + line.numNotationsOnLine
shifts = {}
for i = line.notationsStartIndex, stop - 1
  shifts[#shifts + 1] = on.notations[i + 1].bounds.x - wide.notations[i + 1].bounds.x
total = shifts[#shifts]
share = total / (#shifts - 1)
assert total > points * ctxt.staffInterval * ctxt.maxExtraSpaceInStaffIntervals + 1e-9,
  "l'étirement total #{total} ne dépasse pas l'ancien plafond par point"
for k = 2, #shifts
  delta = shifts[k] - shifts[k - 1]
  assert delta > 1e-6, "écart #{k} non étiré : #{delta} pt"
  assert delta <= total / 2 + 1e-9,
    "écart #{k} concentré : #{delta} pt sur #{total} pt"
  assert math.abs(delta - share) < 1e-5,
    "écart #{k} non égalisé : #{delta} pt au lieu de #{share}"
-- La barre interne participe des deux côtés : l'espace avant et après elle
-- augmente chacun de la part commune.
barIndex = nil
for k = 1, #shifts
  n = on.notations[line.notationsStartIndex + k]
  barIndex = k if barIndex == nil and n and n.className == "FullBar" and k > 1 and k < #shifts - 1
assert barIndex != nil and barIndex > 1 and barIndex < #shifts - 1,
  "barre interne introuvable sur la ligne"
assert math.abs((shifts[barIndex - 1] - shifts[barIndex - 2]) - share) < 1e-5,
  "espace avant la barre non étiré"
assert math.abs((shifts[barIndex + 1] - shifts[barIndex]) - share) < 1e-5,
  "espace après la barre non étiré"

-- 2. Minimum des points intra-mot : un point qui doit loger un tiret reçoit
-- au moins son minimum, le reste est égalisé ; la somme vaut l'espace total.
offCtxt, off = layout SOURCE, 240, { greedyStretchLimit: false, justifyBetweenSyllables: true }
lineRef = off.lines[1]
riPoint = off.notations[2]
ePoint = off.notations[3]
barPoint = off.notations[4]
stricter = D.ChantContext.new!
stricter\setFont "Fake", 16, {}, { Regular: E.fakeFont }
stricter\setGlyphScaling 12 / stricter.glyphPunctumWidth
stricter.hyphenThreshold = 3
increments = lineRef\distributeJustifySpace stricter, { riPoint, ePoint, barPoint }, 14.4
minimum = lineRef\justifyMinimum stricter, riPoint
assert increments[1] + 1e-9 >= minimum,
  "minimum intra-mot non respecté : #{increments[1]} < #{minimum}"
sum = increments[1] + increments[2] + increments[3]
assert math.abs(sum - 14.4) < 1e-9, "espace non intégralement réparti : #{sum} pt"
assert increments[1] <= 14.4 / 2 + 1e-9,
  "minimum concentré sur un écart : #{increments[1]} sur 14,4 pt"

-- 3. Interaction avec greedyStretchLimit : désactivé (profil lutrin), la
-- ligne est justifiée ; activé (défaut moteur), une ligne dont l'étirement
-- moyen dépasse maxextraspace reste non justifiée. Les coupures ne bougent pas.
greedyCtxt, greedyOff = layout WORDS, 280, { greedyStretchLimit: false, justifyBetweenSyllables: true }
_, greedyOn = layout WORDS, 280, { greedyStretchLimit: true, justifyBetweenSyllables: true }
assert breaks(greedyOff) == breaks(greedyOn), "greedyStretchLimit change les coupures"
assert #greedyOff.lines == #greedyOn.lines
assert greedyOff.lines[1].justify == true, "greedyStretchLimit off : ligne 1 doit être justifiée"
assert greedyOn.lines[1].justify == false,
  "greedyStretchLimit on : ligne trop étirée doit rester non justifiée"

print "justify_distribution_spec : OK"
