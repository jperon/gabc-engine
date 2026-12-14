-- Justification entre syllabes (justifyBetweenSyllables). Voir
-- docs/agents/linebreaking.md : sur une ligne coupée à la barre, tout l'écart
-- de justification tombait dans l'unique point inter-mots (cas « In medio »,
-- pièce 233 du Graduale, lutrin : écart de 175,2 à 312,7 pt).
--
-- Option : TOUS les écarts entre deux syllabes de mot deviennent des points de
-- justification, y compris à l'intérieur d'un mot et que la césure porte un
-- tiret ou non ; chaque écart est plafonné par staffInterval × maxextraspace et
-- la part est répartie sur le plus grand nombre de points utilisables. Un point
-- intra-mot ne reçoit rien s'il n'a pas la place de loger le tiret (sinon
-- adjustConnectors reprend l'espace). Défaut faux : rendu d'avant l'option à
-- l'identique.
--
-- Contrat : l'option ne déplace aucune coupure (nombre de systèmes et fins de
-- système inchangés) et ne change pas la largeur d'un neume ; elle ne change
-- que la répartition de l'espace dans justifyElements.

E = require "exsurge.init"
D = require "exsurge.drawing"

SOURCE = "name: T;\n%%\n(c4) Ky(f)ri(g)e(h) (:) le(j)i(j)son(k) (:) Chri(l)ste(m) (:) e(n)le(o)i(p)son.(q) (::)\n"
-- Neumes de plusieurs notes : la largeur d'un neume ne doit pas bouger.
NEUMES = "name: W;\n%%\n(c4) Ky(fg)ri(hg)e(gh) (:) le(ff) ho(ghg) (::)\n"

layout = (source, width, opts = {}) ->
  ctxt = D.ChantContext.new!
  ctxt\setFont "Fake", 16, {}, { Regular: E.fakeFont }
  ctxt\setGlyphScaling 12 / ctxt.glyphPunctumWidth
  -- Référence : plafond d'étirement glouton désactivé (extension du port),
  -- pour que ces cas testent uniquement justifyBetweenSyllables.
  ctxt.greedyStretchLimit = false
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

-- Largeurs des neumes, dans l'ordre du score.
neumeWidths = (score) ->
  out = {}
  for notation in *score.notations
    out[#out + 1] = notation.bounds.width if notation.isNeume
  out

-- 1. Référence sans option : deux systèmes coupés sur une barre, dont l'unique
-- point de justification est la barre elle-même (39,146 pt absorbés par un seul
-- écart), aucun point intra-mot ; les écarts et le blanc résiduel sont ceux
-- d'avant l'option.
ctxt, off = layout SOURCE, 240
cap = ctxt.staffInterval * ctxt.maxExtraSpaceInStaffIntervals
assert math.abs(cap - 6) < 1e-9, "plafond attendu 6 pt (12 × 0,5), obtenu #{cap}"
assert #off.lines == 3
assert breaks(off) == "FullBar@4,FullBar@8,DoubleBar@14", "coupures de référence : #{breaks off}"
expected = { { 0, 14.4, 21.6 }, { 0, 21.6, 14.4 } }
for lineIndex in *{ 1, 2 }
  line = off.lines[lineIndex]
  assert (line.numIntraWordPoints or 0) == 0, "point intra-mot avec l'option désactivée"
  assert math.abs(line\getWhitespaceOnRight(ctxt) - 19.573137) < 1e-5,
    "blanc résiduel déplacé (ligne #{lineIndex})"
  actual = gaps off, line
  assert #actual == #expected[lineIndex]
  for i = 2, #actual
    assert math.abs(actual[i] - expected[lineIndex][i]) < 1e-6,
      "écart #{i} de la ligne #{lineIndex} : #{actual[i]} au lieu de #{expected[lineIndex][i]}"

-- 2. Option activée, même largeur : le point unique (39,146 pt) se répartit sur
-- les écarts entre syllabes, chacun plafonné. Les deux césures intra-mot du
-- système reçoivent le plafond, et l'écart avec la barre ne bouge que du
-- reliquat : le blanc n'est plus concentré sur un seul écart. Systèmes et
-- coupures ne bougent pas.
_, on = layout SOURCE, 240, { justifyBetweenSyllables: true }
assert #on.lines == #off.lines, "systèmes : #{#off.lines} sans option, #{#on.lines} avec"
assert breaks(on) == breaks(off), "coupures modifiées : #{breaks on} au lieu de #{breaks off}"
for lineIndex in *{ 1, 2 }
  offLine, onLine = off.lines[lineIndex], on.lines[lineIndex]
  assert onLine.numIntraWordPoints == 2, "points intra-mot : #{onLine.numIntraWordPoints} (ligne #{lineIndex})"
  assert #onLine.toJustify == 3, "points : #{#onLine.toJustify} (ligne #{lineIndex})"
  offGaps, onGaps = gaps(off, offLine), gaps(on, onLine)
  assert #offGaps == #onGaps
  for i = 2, #offGaps
    delta = onGaps[i] - offGaps[i]
    assert delta > 0.01, "écart non étiré (ligne #{lineIndex}, écart #{i})"
    assert delta <= cap + 1e-9, "écart étiré de #{delta} pt > plafond #{cap}"
    assert math.abs(delta - cap) < 1e-9,
      "écart #{i} de la ligne #{lineIndex} étiré de #{delta} pt au lieu du plafond"
  -- Le troisième point (barre) ne reçoit que le plafond : l'écart à la barre
  -- ne prend pas tout le blanc.
  offBar = off.notations[offLine.notationsStartIndex + offLine.numNotationsOnLine]
  onBar = on.notations[onLine.notationsStartIndex + onLine.numNotationsOnLine]
  offGap = offBar.bounds.x - (lyrics(off, offLine)[#offGaps])\getRight!
  onGap = onBar.bounds.x - (lyrics(on, onLine)[#onGaps])\getRight!
  assert math.abs((offGap - onGap) - cap) < 1e-6,
    "écart à la barre (ligne #{lineIndex}) : #{offGap} → #{onGap}, attendu -#{cap}"
  assert onLine\getWhitespaceOnRight(ctxt) < offLine\getWhitespaceOnRight(ctxt),
    "le blanc résiduel n'a pas diminué (ligne #{lineIndex})"

-- 3. Plafond par écart et points inutilisables. Un point intra-mot dont le
-- minimum dépasse le plafond (tiret impossible à loger) est écarté : sa part
-- va aux autres points, donc au plus grand nombre de points utilisables.
line = off.lines[1]
points = line.toJustify
assert #points == 1, "référence : un seul point attendu, #{#points}"
riPoint = off.notations[2]
ePoint = off.notations[3]
barPoint = off.notations[4]
increments = line\distributeJustifySpace ctxt, { riPoint, ePoint, barPoint }, 39.146
for i = 1, 3
  assert math.abs(increments[i] - cap) < 1e-9, "point #{i} : #{increments[i]} pt au lieu du plafond"
-- Seuil du tiret porté à 3 (21,6 pt) : « ri » (écart 14,4 pt) ne peut pas
-- loger le tiret, il est écarté ; les autres restent au plafond.
stricter = D.ChantContext.new!
stricter\setFont "Fake", 16, {}, { Regular: E.fakeFont }
stricter\setGlyphScaling 12 / stricter.glyphPunctumWidth
stricter.hyphenThreshold = 3
assert math.abs(line\justifyMinimum(stricter, riPoint) - 7.2) < 1e-6,
  "minimum de « ri » : #{line\justifyMinimum stricter, riPoint} pt"
assert line\justifyMinimum(stricter, ePoint) == 0, "minimum de « e » non nul"
increments = line\distributeJustifySpace stricter, { riPoint, ePoint, barPoint }, 39.146
assert increments[1] == 0, "point sous le seuil du tiret conservé : #{increments[1]} pt"
for i = 2, 3
  assert math.abs(increments[i] - cap) < 1e-9, "point #{i} : #{increments[i]} pt au lieu du plafond"
-- Même écarté quand la part équitable est trop faible pour lui.
increments = line\distributeJustifySpace stricter, { riPoint, ePoint, barPoint }, 6
assert increments[1] == 0, "point écarté non nul : #{increments[1]} pt"
for i = 2, 3
  assert math.abs(increments[i] - 3) < 1e-9, "point #{i} : #{increments[i]} pt au lieu de 3"
-- Sans point, aucun incrément.
assert next(line\distributeJustifySpace ctxt, {}, 9) == nil, "aucun point : aucun incrément"

-- 4. Largeur des neumes inchangée par l'option, et égale à la référence d'avant
-- l'option (neumes de plusieurs notes : podatus, clivis, distropha, torculus).
_, neumesOff = layout NEUMES, 240
_, neumesOn = layout NEUMES, 240, { justifyBetweenSyllables: true }
offWidths, onWidths = neumeWidths(neumesOff), neumeWidths(neumesOn)
assert #offWidths == #onWidths, "nombre de neumes : #{#offWidths} → #{#onWidths}"
reference = { 12, 24, 12, 30, 36 }
assert #offWidths == #reference, "neumes mesurés : #{#offWidths}"
for i = 1, #offWidths
  assert math.abs(offWidths[i] - reference[i]) < 1e-9,
    "largeur du neume #{i} : #{offWidths[i]} au lieu de #{reference[i]}"
  assert math.abs(onWidths[i] - offWidths[i]) < 1e-12,
    "l'option change la largeur du neume #{i} : #{offWidths[i]} → #{onWidths[i]}"

-- 5. Défaut désactivé : le rendu SVG sans option est identique à l'option
-- explicite à false, et différent de l'option activée.
svg = (opts) ->
  copy = {}
  for key, value in pairs (opts or {})
    copy[key] = value
  -- Référence du spec : plafond d'étirement glouton désactivé.
  copy.greedyStretchLimit = false if copy.greedyStretchLimit == nil
  select 1, E.render_svg SOURCE, 240, copy
assert svg! == svg { justifyBetweenSyllables: false }
assert svg! != svg { justifyBetweenSyllables: true }
-- Ancien nom de l'option (paquet SILE non encore mis à jour) : même effet.
assert svg { justify_within_words: true } == svg { justifyBetweenSyllables: true }

-- 6. Aucune coupure déplacée, sur plusieurs largeurs et en découpeur optimal :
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
      _, enabled = layout source, width, { lineBreaking: lineBreaking, justifyBetweenSyllables: true }
      assert #enabled.lines == #without.lines,
        "systèmes modifiés (largeur #{width}, #{lineBreaking}) : #{#without.lines} → #{#enabled.lines}"
      assert breaks(enabled) == breaks(without),
        "coupures modifiées (largeur #{width}, #{lineBreaking})"
      for i = 1, #without.notations
        a, b = without.notations[i], enabled.notations[i]
        if a.isNeume and b.isNeume
          assert math.abs(a.bounds.width - b.bounds.width) < 1e-12,
            "neume #{i} élargi (largeur #{width}, #{lineBreaking})"

-- 7. Ligne courte : le plafond vaut pour tous les points, y compris les
-- écarts inter-mots. Un écart peut couvrir plusieurs notations (barre,
-- astérisque) : deux points qui y retombent ne le percent pas de deux
-- incréments. Le reliquat non plaçable reste au bord droit (ligne moins
-- remplie), il ne se concentre jamais sur un écart.
wideCtxt, wide = layout SOURCE, 100000
assert not wide.lines[1].justify, "la référence large ne doit pas être justifiée"
natural = {}
for i, notation in ipairs wide.notations
  lyric = notation.lyrics and notation.lyrics[1]
  natural[i] = { left: lyric\getLeft!, right: lyric\getRight! } if lyric and lyric.originalText
for width in *{ 400, 600 }
  shortCtxt, short = layout SOURCE, width, { justifyBetweenSyllables: true }
  shortCap = shortCtxt.staffInterval * shortCtxt.maxExtraSpaceInStaffIntervals
  for lineIndex, line in ipairs short.lines
    continue unless line.justify
    indexes = {}
    for i = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 1
      n = short.notations[i + 1]
      lyric = n and n.lyrics and n.lyrics[1]
      indexes[#indexes + 1] = i + 1 if lyric and lyric.originalText
    total = 0
    stretched = 0
    for k = 2, #indexes
      before, after = short.notations[indexes[k - 1]], short.notations[indexes[k]]
      continue unless natural[indexes[k - 1]] and natural[indexes[k]]
      delta = (after.lyrics[1]\getLeft! - before.lyrics[1]\getRight!) -
        (natural[indexes[k]].left - natural[indexes[k - 1]].right)
      total += delta
      stretched += 1 if delta > 1e-9
      assert delta <= shortCap + 1e-9,
        "écart étiré de #{delta} pt > plafond #{shortCap} (largeur #{width}, ligne #{lineIndex})"
    assert total <= #(line.toJustify or {}) * shortCap + 1e-9,
      "plus d'un plafond par point (largeur #{width}, ligne #{lineIndex}) : #{total} pt"
    assert stretched > 0, "aucun écart étiré (largeur #{width}, ligne #{lineIndex})"
    assert line\getWhitespaceOnRight(shortCtxt) > 0.5,
      "le reliquat doit rester au bord droit (largeur #{width}, ligne #{lineIndex})"

print "justify_between_syllables_spec : OK"
