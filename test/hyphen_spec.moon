-- Tirets de syllabe : un tiret n'est dessiné que s'il a la place de tenir
-- (seuil calibré sur le GR 1961) ; sinon les paroles se rapprochent et le mot
-- se lit d'un bloc, les notes gardant leur espacement.

E = require "exsurge.init"

source = "name: T;\n%%\n(c4) al(f)le(g)lu(h)ia(i)\n"

layout = (spacing, threshold, src = source) ->
  ctxt = E.ChantContext.new!
  ctxt\setFont "Fake", 14.4, {}, { Regular: E.fakeFont }
  ctxt\setDimensions { intersyllablespacenotes: spacing }
  ctxt.hyphenThreshold = threshold if threshold != nil
  mappings = E.createMappingsFromSource ctxt, src
  score = E.ChantScore.new ctxt, mappings, false
  score\performLayout ctxt
  score\layoutChantLines ctxt, 0
  ctxt, score

lyrics = (score) ->
  out = {}
  for line in *score.lines
    for i = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 1
      n = score.notations[i + 1]
      if n and n.lyrics
        for l in *n.lyrics
          out[#out + 1] = l if l.originalText
  out

-- 1. Écart large : le tiret tient, il est dessiné (sauf après la dernière
-- syllabe du mot, qui n'en porte pas).
ctxt, score = layout 5
ls = lyrics score
assert #ls == 4, "syllabes attendues : 4"
for i = 2, #ls - 1
  assert ls[i - 1].needsConnector, "tiret manquant à l'écart large (syllabe #{i - 1})"
assert not ls[#ls].needsConnector, "tiret après la dernière syllabe"

-- 2. Écart trop faible pour le tiret : pas de tiret, paroles rapprochées sans
-- chevauchement (elles se touchent), notes inchangées.
ctxt, score = layout 0.2
ls = lyrics score
for i = 2, #ls
  assert not ls[i - 1].needsConnector, "tiret dessiné sans place (syllabe #{i - 1})"
  assert ls[i]\getLeft! + 0.01 >= ls[i - 1]\getRight!, "paroles chevauchées (syllabe #{i})"
  assert math.abs(ls[i]\getLeft! - ls[i - 1]\getRight!) < 0.01, "paroles pas rapprochées (syllabe #{i})"

-- 3. Le seuil est paramétrable : plus grand que l'écart, plus de tiret ; le
-- défaut (1 largeur de tiret) le garde.
ctxt, score = layout 5, 100
for l in *lyrics score
  assert not l.needsConnector, "seuil élevé : tiret quand même"
ctxt, score = layout 5, 1
assert lyrics(score)[1].needsConnector, "seuil par défaut : tiret perdu"

-- 4. Un tiret explicite du GABC reste forcé sous le seuil.
forced = "name: T;\n%%\n(c4) al-(f)le(g)\n"
ctxt, score = layout 0.2, nil, forced
ls = lyrics score
assert ls[1].forceConnector and ls[1].needsConnector, "tiret explicite perdu"

-- 5. Deux mots ne se soudent jamais : un groupe de notes sans parole (groupe
-- vide, barre collée) rend la syllabe précédente « milieu de mot » ; le
-- rapprochement ne doit pourtant ni garder un tiret entre les mots ni manger
-- l'espace de mot.
spaceWidth = (ctxt) ->
  E.Drawing.Lyric.new(ctxt, " ", E.Drawing.LyricType.SingleSyllable).bounds.width

lyricNamed = (score, name) ->
  found = nil
  for l in *lyrics score
    found = l if l.originalText == name
  assert found, "syllabe « #{name} » introuvable"
  found

wordSources = {
  "name: T;\n%%\n(c4) di(f)co(g)(h) gau(i)de(j)te(k)\n"
  "name: T;\n%%\n(c4) di(f)co(g)(,) gau(i)de(j)te(k)\n"
}
for src in *wordSources
  ctxt, score = layout 0.2, nil, src
  co = lyricNamed score, "co"
  gau = lyricNamed score, "gau"
  assert not co.needsConnector, "tiret entre deux mots"
  gap = gau\getLeft! - co\getRight!
  assert gap + 0.01 >= spaceWidth(ctxt), "mots soudés : écart #{gap}"
  assert gau\getLeft! + 0.01 >= co\getRight!, "paroles chevauchées"

-- 6. Cas réel (Introït Gaudete, GregoBase 1225) : « co, » est une syllabe
-- finale, donc sans connecteur possible, et une barre sans parole la sépare de
-- « gau ». adjustConnectors sautait cette paire et les mots se touchaient.
-- Police dont le tiret est plus étroit qu'une espace, comme une police de
-- texte réelle : c'est ce rapport qui laissait les mots se coller.
charWidths = { [" "]: 500, ["-"]: 150, [","]: 200, ["."]: 200, [":"]: 200 }
narrowHyphenFont = {
  unitsPerEm: 1000
  layout: (text) ->
    width = 0
    for i = 1, #text
      c = text\sub i, i
      width += charWidths[c] or 450
    { advanceWidth: width, bbox: { minX: 0, maxY: 700, height: 900 } }
}

-- Réglages du rendu manuel : staffsize 0,643, textscale 0,857, police du
-- moteur (18), interligne de portée 12.
layoutWidth = (width, src) ->
  ctxt = E.ChantContext.new!
  ctxt\setFont "Fake", 18 * 0.857, {}, { Regular: narrowHyphenFont }
  ctxt\setGlyphScaling 6 / ctxt.glyphPunctumWidth
  ctxt\setDimensions { staffsize: 0.643 }
  ctxt.minimumDividerSpace = true
  ctxt.keepLyricsWithinStaffRight = true
  ctxt.explicitSpanSpaces = true
  mappings = E.createMappingsFromSource ctxt, src
  score = E.ChantScore.new ctxt, mappings, false
  score\performLayout ctxt
  score\layoutChantLines ctxt, width
  ctxt, score

gaudete = "name: Gaudete;\n%%\nrum(ff) di(f)co,(f.) (,) gau(fgF'Ef)dé(d_[oh:h]e_[oh:h]d_[oh:h])te :(d.) (:)\n"
ctxt, score = layoutWidth 135, gaudete
co = lyricNamed score, "co,"
gau = lyricNamed score, "gau"
barBetween = false
for i = co.notation.notationIndex + 1, gau.notation.notationIndex - 1
  barBetween = true if score.notations[i + 1].isDivider
assert barBetween, "barre attendue entre « co, » et « gau »"
assert not co.needsConnector, "tiret entre deux mots séparés par une barre"
space = spaceWidth ctxt
gap = gau\getLeft! - co\getRight!
assert gap + 0.01 >= space, "mots soudés par la barre : écart #{gap} < espace #{space}"
assert gau\getLeft! + 0.01 >= co\getRight!, "paroles chevauchées"

print "hyphen_spec: ok"
