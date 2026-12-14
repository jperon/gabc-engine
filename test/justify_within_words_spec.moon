-- Justification intra-mot bornée (justifyWithinWords). Voir
-- docs/agents/linebreaking.md : sur une ligne coupée à la barre, tout l'écart
-- de justification tombait dans l'unique point (cas « In medio », pièce 233 du
-- Graduale, lutrin : écart de 175,2 à 312,7 pt, +137,6 pour un plafond
-- maxextraspace de 12,3 pt).
--
-- Option : points de justification aux césures intra-mot dont le tiret est
-- tracé (syllabe de début ou de milieu suivie d'une syllabe médiane ou finale)
-- et plafond par écart = staffInterval × maxextraspace. Défaut faux : rendu
-- d'avant l'option à l'identique (valeurs de référence ci-dessous mesurées sur
-- 8bce8d6, submodule d'avant le correctif).
--
-- Contrat : l'option ne déplace aucune coupure (le nombre de systèmes et la
-- liste des fins de système sont inchangés) ; elle ne change que la
-- répartition de l'espace dans justifyElements. Elle est à éviter en mode
-- « optimal », où ces points entreraient dans les démérrites.

E = require "exsurge.init"
D = require "exsurge.drawing"

SOURCE = "name: T;\n%%\n(c4) Ky(f)ri(g)e(h) (:) le(j)i(j)son(k) (:) Chri(l)ste(m) (:) e(n)le(o)i(p)son.(q) (::)\n"

layout = (source, width, opts = {}) ->
  ctxt = D.ChantContext.new!
  ctxt\setFont "Fake", 16, {}, { Regular: E.fakeFont }
  ctxt\setGlyphScaling 12 / ctxt.glyphPunctumWidth
  for key, value in pairs opts
    ctxt[key] = value
  mappings = E.createMappingsFromSource ctxt, source
  score = E.ChantScore.new ctxt, mappings, false
  score\performLayout ctxt
  score\layoutChantLines ctxt, width
  ctxt, score

-- Paroles d'un système, dans l'ordre.
lyrics = (score, line) ->
  out = {}
  for i = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 1
    notation = score.notations[i + 1]
    continue unless notation and notation.lyrics and notation.lyrics[1] and notation.lyrics[1].originalText
    out[#out + 1] = notation.lyrics[1]
  out

-- Écarts entre paroles consécutives d'un système (0 pour la première).
gaps = (score, line) ->
  ls = lyrics score, line
  out = { 0 }
  for i = 2, #ls
    out[#out + 1] = ls[i]\getLeft! - ls[i - 1]\getRight!
  out

-- Fins de système : classe de la dernière notation et son index.
breaks = (score) ->
  out = {}
  for line in *score.lines
    index = line.notationsStartIndex + line.numNotationsOnLine
    notation = score.notations[index]
    out[#out + 1] = (notation and notation.className or "-") .. "@" .. index
  table.concat out, ","

-- 1. Référence sans option : deux systèmes coupés sur une barre, dont l'unique
-- point de justification est la barre elle-même, aucun point intra-mot ; les
-- écarts et le blanc résiduel sont ceux d'avant l'option (8bce8d6).
ctxt, off = layout SOURCE, 240
cap = ctxt.staffInterval * ctxt.maxExtraSpaceInStaffIntervals
assert math.abs(cap - 6) < 1e-9, "plafond attendu 6 pt (12 × 0,5), obtenu #{cap}"
assert #off.lines == 3
assert breaks(off) == "FullBar@4,FullBar@8,DoubleBar@14", "coupures de référence : #{breaks off}"
expected = { { 0, 14.4, 21.6 }, { 0, 21.6, 14.4 } }
for lineIndex in *{ 1, 2 }
  line = off.lines[lineIndex]
  assert (line.numWithinWordPoints or 0) == 0, "point intra-mot avec l'option désactivée"
  assert math.abs(line\getWhitespaceOnRight(ctxt) - 19.573137) < 1e-6,
    "blanc résiduel déplacé (ligne #{lineIndex})"
  actual = gaps off, line
  assert #actual == #expected[lineIndex]
  for i = 2, #actual
    assert math.abs(actual[i] - expected[lineIndex][i]) < 1e-6,
      "écart #{i} de la ligne #{lineIndex} : #{actual[i]} au lieu de #{expected[lineIndex][i]}"

-- 2. Option activée, même largeur : les deux césures à tiret du système
-- deviennent des points et chaque écart est plafonné. Les écarts visibles
-- croissent tous exactement du plafond (la répartition uniforme d'exsurge les
-- aurait étirés de 19,57 pt) ; le nombre de systèmes et les coupures ne
-- bougent pas.
_, on = layout SOURCE, 240, { justifyWithinWords: true }
assert #on.lines == #off.lines, "systèmes : #{#off.lines} sans option, #{#on.lines} avec"
assert breaks(on) == breaks(off), "coupures modifiées : #{breaks on} au lieu de #{breaks off}"
for lineIndex in *{ 1, 2 }
  offLine, onLine = off.lines[lineIndex], on.lines[lineIndex]
  assert onLine.numWithinWordPoints == 2, "points intra-mot : #{onLine.numWithinWordPoints} (ligne #{lineIndex})"
  offGaps, onGaps = gaps(off, offLine), gaps(on, onLine)
  assert #offGaps == #onGaps
  for i = 2, #offGaps
    delta = onGaps[i] - offGaps[i]
    assert delta > 0.01, "écart non étiré (ligne #{lineIndex}, écart #{i})"
    assert delta <= cap + 1e-9, "écart étiré de #{delta} pt > plafond #{cap}"
    assert math.abs(delta - cap) < 1e-9,
      "écart #{i} de la ligne #{lineIndex} étiré de #{delta} pt au lieu du plafond"
  -- Le tiret est bien tracé aux points ajoutés (sinon l'écart n'est pas une
  -- césure de mot) : toutes les paroles sauf la dernière du système.
  ls = lyrics on, onLine
  for i = 1, #ls - 1
    assert ls[i].needsConnector, "tiret absent au point intra-mot (#{ls[i].originalText})"
  assert onLine\getWhitespaceOnRight(ctxt) < offLine\getWhitespaceOnRight(ctxt),
    "le blanc résiduel n'a pas diminué (ligne #{lineIndex})"

-- 3. Le plafond s'applique par écart, même quand un seul point doit absorber
-- l'écart mesuré sur la pièce 233 (137,6 pt). Sans point, la répartition reste
-- celle d'exsurge (uniforme), y compris sous le plafond.
line = off.lines[1]
point = {}
increments = line\distributeJustifySpace ctxt, { point }, 137.6
assert math.abs(increments[1] - cap) < 1e-9, "un seul point : #{increments[1]} pt"
increments = line\distributeJustifySpace ctxt, { point, point }, 137.6
for i = 1, 2
  assert math.abs(increments[i] - cap) < 1e-9, "point #{i} : #{increments[i]} pt"
increments = line\distributeJustifySpace ctxt, { point, point }, 9
for i = 1, 2
  assert math.abs(increments[i] - 4.5) < 1e-9, "sous le plafond, point #{i} : #{increments[i]} pt"
assert next(line\distributeJustifySpace ctxt, {}, 9) == nil, "aucun point : aucun incrément"

-- 4. Défaut désactivé : le rendu SVG sans option est identique à l'option
-- explicite à false, et différent de l'option activée.
svg = (opts) -> select 1, E.render_svg SOURCE, 240, opts
assert svg! == svg { justifyWithinWords: false }
assert svg! != svg { justifyWithinWords: true }

-- 5. Aucune coupure déplacée, sur plusieurs largeurs et en découpeur optimal :
-- seuls les écarts changent.
sources = {
  SOURCE
  "name: T;\n%%\n(c4) al(f)le(g)lu(h)ia(i) (:) Ky(j)ri(k)e(l) (::)\n"
  "name: T;\n%%\n(c4) In(f) me(g)di(h)o(i) Ec(k)cle(j)si(h)ae(g) (,) A(f)lle(g)lu(h)ia,(i) al(j)le(k)lu(l)ia.(m) (::)\n"
}
for source in *sources
  for width in *{ 120, 160, 200, 240, 300 }
    for lineBreaking in *{ "greedy", "optimal" }
      _, without = layout source, width, { lineBreaking: lineBreaking }
      _, enabled = layout source, width, { lineBreaking: lineBreaking, justifyWithinWords: true }
      assert #enabled.lines == #without.lines,
        "systèmes modifiés (largeur #{width}, #{lineBreaking}) : #{#without.lines} → #{#enabled.lines}"
      assert breaks(enabled) == breaks(without),
        "coupures modifiées (largeur #{width}, #{lineBreaking})"

print "justify_within_words_spec : OK"
