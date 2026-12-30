-- Signes de verset (℣., ℟.) : le signe peut reculer sous la barre ou la clé
-- qui le précède (GR 1961 les colle à la barre), borné par la largeur du
-- signe (dimension versesignretreat) et par l'écart avec la parole
-- précédente ; pas de recul en début de ligne ni sans élément structurel.
harnais = require "harnais"
harnais.pure!

layout = (source, width = 1200, dimensions) ->
  ctxt = harnais.context 14.4
  ctxt\setDimensions dimensions if dimensions
  score = harnais.layout ctxt, source, width
  ctxt, score

-- Première parole dont le texte contient `needle`, avec la parole précédente
-- de la même rangée et l'élément structurel (barre ou clé) avant elle.
findSign = (score, needle) ->
  for line in *score.lines
    for i = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 1
      n = score.notations[i + 1]
      continue unless n and n\hasLyrics!
      for j, lyric in ipairs n.lyrics
        if lyric.text and lyric.text\find(needle, 1, true)
          prev = nil
          k = i - 1
          while k >= line.notationsStartIndex
            p = score.notations[k + 1]
            if p\hasLyrics!
              prev = p.lyrics[j]
              break
            k -= 1
          structural = nil
          k = i - 1
          while k >= line.notationsStartIndex
            s = score.notations[k + 1]
            break if s\hasLyrics!
            if s.isDivider or s.isClef
              structural = s
              break
            k -= 1
          return { :line, :lyric, :prev, :structural }
  nil

-- Vérifie le recul : strictement positif, borné par la fraction de la largeur
-- du signe et par l'écart avec la parole précédente, jamais sous la portée.
checkRetreat = (label, source, needle = "V. Ut", dimensions) ->
  ctxt, score = layout source, 1200, dimensions
  found = findSign score, needle
  assert found and found.lyric, "#{label} : signe introuvable"
  assert found.prev, "#{label} : parole précédente introuvable"
  assert found.structural, "#{label} : barre ou clé introuvable"
  lyric = found.lyric
  span = lyric.spans[1]
  assert span and (span.text == "V." or span.text == "R." or span.text\sub(1, 2) == "℣." or span.text\sub(1, 2) == "℟."),
    "#{label} : premier span inattendu (#{span and span.text})"
  offset = span.xOffset or 0
  retreat = -offset
  assert retreat > 0.01, "#{label} : aucun recul (#{retreat})"
  width = lyric\measureSubstring ctxt, 2, false, true
  rate = ctxt.dimensions.versesignretreat
  assert retreat <= width * rate + 0.01,
    string.format "%s : recul %.3f > %.3f (largeur %.3f × %.2f)", label, retreat, width * rate, width, rate
  left = lyric.notation.bounds.x + lyric.bounds.x + offset
  floor = found.prev\getRight! + ctxt.minLyricWordSpacing
  assert left + 0.01 >= floor,
    string.format "%s : recul %.3f recouvre la parole précédente (%.3f < %.3f)", label, retreat, left, floor
  assert left + 0.01 >= found.line.staffLeft,
    string.format "%s : signe hors portée (%.3f < %.3f)", label, left, found.line.staffLeft
  { :ctxt, :score, :found, :retreat, :width, :left }

-- Barre seule puis signe : recul attendu, borné par la largeur du signe.
bar = checkRetreat "barre", "(c4) ve(fhg)nit.(f.) (::) <sp>V/</sp>. Ut(d) te(d) (::)"
assert bar.found.structural.isDivider, "barre : élément structurel attendu = barre"
assert bar.retreat <= bar.width * 0.75 + 0.01, "barre : défaut versesignretreat incorrect"

-- Barre + changement de clé : même règle.
clef = checkRetreat "barre + clé", "(c4) ve(fhg)nit.(f.) (z0::c3) <sp>V/</sp>. Ut(d) te(d) (::)"
assert clef.found.structural.isClef, "barre + clé : clé attendue"

-- Symétrique ℟.
checkRetreat "répons", "(c4) ve(fhg)nit.(f.) (::) <sp>R/</sp>. Ut(d) te(d) (::)", "R. Ut"

-- Ligne recalculée (révision des largeurs, découpe) : le recul ne se cumule
-- pas, y compris quand les métriques de la parole ont été remises à zéro.
again = checkRetreat "recalcul", "(c4) ve(fhg)nit.(f.) (::) <sp>R/</sp>. Ut(d) te(d) (::)", "R. Ut"
line, lyric = again.found.line, again.found.lyric
for reset in *{ false, true }
  for pass = 1, 3
    lyric.spans[1].xOffset = nil if reset
    line\retreatVerseSigns again.ctxt
    now = -(lyric.spans[1].xOffset or 0)
    assert math.abs(now - again.retreat) < 0.01,
      string.format "recalcul %d : recul %.3f au lieu de %.3f", pass, now, again.retreat

-- Option : fraction plus petite, recul proportionnellement réduit.
half = checkRetreat "demi-recul", "(c4) ve(fhg)nit.(f.) (::) <sp>V/</sp>. Ut(d) te(d) (::)", "V. Ut",
  { versesignretreat: 0.25 }
assert half.retreat <= half.width * 0.25 + 0.01, "demi-recul : borne de la fraction"

-- Option à 0 : aucun recul.
ctxt, score = layout "(c4) ve(fhg)nit.(f.) (::) <sp>V/</sp>. Ut(d) te(d) (::)", 1200,
  { versesignretreat: 0 }
found = findSign score, "V. Ut"
assert found and found.lyric, "désactivé : signe introuvable"
assert (found.lyric.spans[1].xOffset or 0) == 0, "désactivé : recul inattendu"

-- Début de ligne : pas de parole précédente, donc pas de recul.
ctxt, score = layout "(c4) <sp>V/</sp>. Ut(d) te(d) (::)", 1200
found = findSign score, "V. Ut"
assert found and found.lyric, "début de ligne : signe introuvable"
assert not found.prev, "début de ligne : parole précédente inattendue"
assert (found.lyric.spans[1].xOffset or 0) == 0, "début de ligne : recul inattendu"

-- Sans barre ni clé avant le signe : pas de recul.
ctxt, score = layout "(c4) ve(fhg)nit.(f.) <sp>V/</sp>. Ut(d) te(d) (::)", 1200
found = findSign score, "V. Ut"
assert found and found.lyric, "sans structurel : signe introuvable"
assert not found.structural, "sans structurel : structurel inattendu"
assert (found.lyric.spans[1].xOffset or 0) == 0, "sans structurel : recul inattendu"

print "verse_sign_spec: ok"
