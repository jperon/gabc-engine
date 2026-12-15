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
  assert math.abs(line\getWhitespaceOnRight(ctxt) + 39.235008607265) < 1e-5,
    "blanc résiduel déplacé (ligne #{lineIndex})"
  actual = gaps off, line
  assert #actual == #expected[lineIndex]
  for i = 2, #actual
    assert math.abs(actual[i] - expected[lineIndex][i]) < 1e-6,
      "écart #{i} de la ligne #{lineIndex} : #{actual[i]} au lieu de #{expected[lineIndex][i]}"

-- 2. Option activée, même largeur : tout l'espace (39,146 pt) se répartit à
-- parts égales sur les trois points (deux césures intra-mot et la barre), sans
-- plafond qui laisserait un reliquat. Systèmes et coupures ne bougent pas.
_, on = layout SOURCE, 240, { justifyBetweenSyllables: true }
assert #on.lines == #off.lines, "systèmes : #{#off.lines} sans option, #{#on.lines} avec"
assert breaks(on) == breaks(off), "coupures modifiées : #{breaks on} au lieu de #{breaks off}"
for lineIndex in *{ 1, 2 }
  offLine, onLine = off.lines[lineIndex], on.lines[lineIndex]
  assert onLine.numIntraWordPoints == 2, "points intra-mot : #{onLine.numIntraWordPoints} (ligne #{lineIndex})"
  assert #onLine.toJustify == 3, "points : #{#onLine.toJustify} (ligne #{lineIndex})"
  offGaps, onGaps = gaps(off, offLine), gaps(on, onLine)
  assert #offGaps == #onGaps
  firstDelta = nil
  for i = 2, #offGaps
    delta = onGaps[i] - offGaps[i]
    assert delta > cap + 1e-9, "écart #{i} de la ligne #{lineIndex} non étiré au-delà de l'ancien plafond : #{delta}"
    assert delta < 20, "écart #{i} de la ligne #{lineIndex} concentré : #{delta}"
    firstDelta = delta if firstDelta == nil
    assert math.abs(delta - firstDelta) < 1e-6,
      "écart #{i} de la ligne #{lineIndex} non égalisé : #{delta} au lieu de #{firstDelta}"
  assert onLine\getWhitespaceOnRight(ctxt) <= offLine\getWhitespaceOnRight(ctxt) + 1e-9,
    "le blanc résiduel a augmenté (ligne #{lineIndex})"

-- 3. Répartition intégrale et minimums des points intra-mot. Un point dont
-- le minimum dépasse la part égale fixe son minimum, le reste est égalisé ;
-- si le total ne suffit pas, les minima les plus élevés sont écartés.
line = off.lines[1]
points = line.toJustify
assert #points == 1, "référence : un seul point attendu, #{#points}"
riPoint = off.notations[2]
ePoint = off.notations[3]
barPoint = off.notations[4]
increments = line\distributeJustifySpace ctxt, { riPoint, ePoint, barPoint }, 39.146
for i = 1, 3
  assert math.abs(increments[i] - 39.146 / 3) < 1e-9,
    "point #{i} : #{increments[i]} pt au lieu de 39.146 / 3"
-- Seuil du tiret porté à 3 (21,6 pt) : « ri » demande 7,2 pt de minimum ; la
-- part égale (13,05 pt) le couvre, tous les points participent.
stricter = D.ChantContext.new!
stricter\setFont "Fake", 16, {}, { Regular: E.fakeFont }
stricter\setGlyphScaling 12 / stricter.glyphPunctumWidth
stricter.hyphenThreshold = 3
assert math.abs(line\justifyMinimum(stricter, riPoint) - 7.2) < 1e-6,
  "minimum de « ri » : #{line\justifyMinimum stricter, riPoint} pt"
assert line\justifyMinimum(stricter, ePoint) == 0, "minimum de « e » non nul"
increments = line\distributeJustifySpace stricter, { riPoint, ePoint, barPoint }, 39.146
for i = 1, 3
  assert math.abs(increments[i] - 39.146 / 3) < 1e-9,
    "point #{i} : #{increments[i]} pt au lieu de 39.146 / 3"
-- Total 14,4 pt : le minimum de « ri » (7,2) tient, les autres reçoivent
-- (14,4-7,2)/2 = 3,6.
increments = line\distributeJustifySpace stricter, { riPoint, ePoint, barPoint }, 14.4
assert math.abs(increments[1] - 7.2) < 1e-9, "minimum de « ri » non respecté : #{increments[1]}"
for i = 2, 3
  assert math.abs(increments[i] - 3.6) < 1e-9, "point #{i} : #{increments[i]} pt au lieu de 3,6"
-- Total 6 pt < minimum : « ri » est écarté, les deux autres se partagent 6.
increments = line\distributeJustifySpace stricter, { riPoint, ePoint, barPoint }, 6
assert increments[1] == 0, "point écarté non nul : #{increments[1]} pt"
for i = 2, 3
  assert math.abs(increments[i] - 3) < 1e-9, "point #{i} : #{increments[i]} pt au lieu de 3"
-- Sentinelle nulle (custos absent) : ignorée, jamais créditée.
increments = line\distributeJustifySpace ctxt, { false, riPoint, barPoint }, 10
assert increments[1] == 0, "sentinelle créditée : #{increments[1]} pt"
for i = 2, 3
  assert math.abs(increments[i] - 5) < 1e-9, "point #{i} : #{increments[i]} pt au lieu de 5"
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

-- 7. Ligne courte : l'espace est intégralement réparti sur tous les points
-- (y compris les écarts inter-mots et intra-mot), sans plafond qui laisserait
-- la ligne non remplie ; aucun écart ne prend la majorité du total.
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
    maxDelta = 0
    for k = 2, #indexes
      before, after = short.notations[indexes[k - 1]], short.notations[indexes[k]]
      continue unless natural[indexes[k - 1]] and natural[indexes[k]]
      delta = (after.lyrics[1]\getLeft! - before.lyrics[1]\getRight!) -
        (natural[indexes[k]].left - natural[indexes[k - 1]].right)
      total += delta
      maxDelta = math.max maxDelta, delta
      stretched += 1 if delta > 1e-9
    assert stretched > 1, "aucun écart étiré (largeur #{width}, ligne #{lineIndex})"
    assert maxDelta > shortCap + 1e-9,
      "plafond encore appliqué (largeur #{width}, ligne #{lineIndex}) : #{maxDelta} pt"
    assert maxDelta <= total / 2 + 1e-9,
      "écart concentré (largeur #{width}, ligne #{lineIndex}) : #{maxDelta} / #{total} pt"
    assert line\getWhitespaceOnRight(shortCtxt) <= 0.5,
      "ligne non remplie (largeur #{width}, ligne #{lineIndex}) : #{line\getWhitespaceOnRight shortCtxt} pt"

print "justify_between_syllables_spec : OK"
