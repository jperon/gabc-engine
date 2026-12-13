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

print "hyphen_spec: ok"
