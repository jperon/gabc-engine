-- Astérisque de fin de verset poussé sur la dernière note.
--
-- Introit « Lux fulgebit » (Graduale Romanum 1961, p. 30 ; GABC 917-41) :
-- sur la ligne du verset « Ps. Dóminus regnávit, decórem indútus est✳ »,
-- l'astérisque de chœur est la parole de la barre terminale. Quand la place
-- manque, la barre et l'astérisque sont repoussés vers la droite : mesuré
-- avant correctif, à la largeur 565 et pour un texte de 24, l'astérisque
-- occupe 548,8..565, la parole de la dernière note s'arrête à 561 et le
-- custos est à 559,4 (recouvrement de 12,2 avec la parole, 5,6 avec le
-- custos). Le correctif reprend l'espace au début de la ligne (la parole
-- « Ps. » peut passer sous la clé) au lieu de pousser l'astérisque à droite.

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

WIDTH = 565
TEXT = 24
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

-- Aucun recouvrement avec les neumes de la ligne, ni avec la parole qui les
-- précède (c'est elle que l'astérisque recouvrait : « est : » jusqu'à 561).
prevRight = 0
for k = index - 1, line.notationsStartIndex + 1, -1
  n = score.notations[k]
  if n\hasLyrics!
    prevRight = n.lyrics[#n.lyrics]\getRight!
    break
assert prevRight <= left + 0.0001,
  "parole précédente recouverte par l'astérisque : parole jusqu'à #{prevRight}, étoile à partir de #{left}"

for k = line.notationsStartIndex + 1, line.notationsStartIndex + line.numNotationsOnLine
  n = score.notations[k]
  continue unless n.isNeume
  overlap = math.min(right, n.bounds\right!) - math.max(left, n.bounds.x)
  assert overlap <= 0.0001,
    "#{n.className} recouvert par l'astérisque de #{overlap} : étoile #{left}..#{right}, note #{n.bounds.x}..#{n.bounds\right!}"

-- Même texte, largeur 300 : quand l'astérisque manque de place, la récupération
-- d'espace ne doit pas faire reculer la première notation sous la clé de début
-- de ligne (la clé occupe [startingClef.bounds.x, startingClef.bounds\right!]).
ctxtNarrow, scoreNarrow = layout source, 300, TEXT
checked = 0
for l in *scoreNarrow.lines
  continue unless l.hasNotes
  first = scoreNarrow.notations[l.notationsStartIndex + 1]
  assert first, "ligne avec notes sans première notation"
  assert first.bounds.x >= l.startingClef.bounds\right! - 0.0001,
    "première notation sous la clé : x=#{first.bounds.x} < fin de clé #{l.startingClef.bounds\right!}"
  checked += 1
assert checked > 0, "aucune ligne avec notes à la largeur 300"
