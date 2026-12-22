-- Astérisque de fin de verset contre le deux-points de la parole précédente.
--
-- Introit « Lux fulgebit » (Graduale Romanum 1961, p. 30 ; GABC 917-41),
-- ligne du verset « Ps. Dóminus regnávit, decórem indútus est :✳ » : le
-- deux-points appartient à la parole « est : », l'astérisque de chœur à la
-- barre terminale du système. Aux proportions du livre (largeur 959, paroles
-- à 45, police factice : mêmes proportions que le livre, métriques autres que
-- Linux Libertine, keepLyricsWithinStaffRight), la barre est collée au custos
-- et l'astérisque au bord droit : il ne reste aucun espace pour écarter le
-- deux-points de l'astérisque. Mesuré avant correctif : deux-points jusqu'à
-- 951,75, astérisque à partir de 928,62 (recouvrement de 23,13 ; le PDF du
-- livre le montre aussi). Le correctif comprime très légèrement les espaces
-- entre mots de la ligne, chacun jusqu'à la moitié de sa largeur au plus et
-- jamais sous l'espace inter-verbal du moteur (réserve d'unisson comprise).
-- Depuis les planchers de compression (minLyricWordSpacing,
-- minimumDividerSpace), ce cas ne se résout plus en comprimant les mots :
-- quand l'astérisque ne peut pas être logé sans écraser la parole précédente,
-- le mot précédent ouvre le système suivant (ChantScore.layoutChantLines).

E = require "exsurge.init"
D = require "exsurge.drawing"

-- Options du profil lutrin qui influent sur la fin de système.
layout = (source, width, textSize) ->
  ctxt = D.ChantContext.new!
  ctxt\setFont "Fake", textSize, {}, { Regular: E.fakeFont }
  ctxt\setGlyphScaling 12 / ctxt.glyphPunctumWidth
  ctxt.unbreakableSyllableNotes = 0
  ctxt.unbreakableInitialNotes = 0
  ctxt.unbreakableFinalNotes = 0
  ctxt.minimumDividerSpace = true
  ctxt.keepLyricsWithinStaffRight = true
  ctxt.justifyBetweenSyllables = true
  ctxt.greedyStretchLimit = false
  ctxt.hyphenate_within_syllables = true
  ctxt.rubric_italics = true
  mappings = E.createMappingsFromSource ctxt, source
  score = E.ChantScore.new ctxt, mappings, false
  score\performLayout ctxt
  score\layoutChantLines ctxt, width
  ctxt, score

verse = "<i>Ps.</i> Dó(g)mi(hg)nus(gj) re(j)gná(j)vit,(j) de(j)có(ji)rem(jk) in(k)dú(jk)tus(j) est :(j.) *(:) in(jh~)dú(hj)tus(j) est(j) Dó(j)mi(j)nus(j) for(j)ti(j)tú(j)di(j)nem,(jji) et(gh) prae(ji)cín(h)xit(h) se.(g.) (::) "
source = "name: Lux fulgebit;\nmode:8;\n%%\n(c4) " .. verse

WIDTH = 959
TEXT = 45
ctxt, score = layout source, WIDTH, TEXT

-- L'astérisque de chœur : seule parole portée par la barre terminale.
starOf = (score) ->
  for k, n in ipairs score.notations
    if n.isDivider and n\hasLyrics!
      for l in *n.lyrics
        if l.spans and l.spans[1] and l.spans[1].text == "*"
          return k, n, l
  nil

index, bar, star = starOf score
assert star, "astérisque de chœur introuvable"

line = nil
for l in *score.lines
  if index > l.notationsStartIndex and index <= l.notationsStartIndex + l.numNotationsOnLine
    line = l
assert line, "astérisque hors de toute ligne"

left, right = star\getLeft!, star\getRight!
assert right <= line.staffRight + 0.0001,
  "astérisque hors du système : droite #{right} > #{line.staffRight}"

-- Le deux-points de « est : » : dernière parole avant la barre portant
-- l'astérisque.
colonRight = nil
for k = index - 1, line.notationsStartIndex + 1, -1
  n = score.notations[k]
  if n\hasLyrics!
    colonRight = n.lyrics[#n.lyrics]\getRight!
    break
assert colonRight, "deux-points introuvable avant l'astérisque"
assert colonRight <= left + 0.0001,
  "deux-points recouvert par l'astérisque : deux-points jusqu'à #{colonRight}, astérisque à partir de #{left}"

-- La compression des espaces entre mots ne descend jamais sous l'espace
-- inter-verbal du moteur (réserve d'unisson comprise).
interverbal = ctxt.staffInterval * ctxt.dimensions.interwordspacenotes
isWordBoundary = (p, c) ->
  return true unless p\allowsConnector!
  lt = c.lyricType
  not (lt == D.LyricType.MiddleSyllable or lt == D.LyricType.EndingSyllable)
prev = nil
for k = line.notationsStartIndex + 1, line.notationsStartIndex + line.numNotationsOnLine
  n = score.notations[k]
  continue unless n\hasLyrics!
  if prev
    p = prev.lyrics[#prev.lyrics]
    c = n.lyrics[1]
    if isWordBoundary p, c
      gap = c\getLeft! - p\getRight!
      assert gap >= interverbal - 0.0001,
        "espace de mot #{gap} sous l'espace inter-verbal #{interverbal} (#{p.originalText} -> #{c.originalText})"
  prev = n
