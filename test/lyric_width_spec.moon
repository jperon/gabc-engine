-- Paroles : condensation horizontale (lyricWidthScale) et interlettrage
-- (lyricLetterSpacing) ne touchent que le texte des paroles, jamais les
-- notes, et les valeurs par défaut laissent le SVG identique octet pour octet.
require("gabc_env").set require "gabc_pure"
E = require "exsurge.init"
D = require "exsurge.drawing"
Engine = require "gabc_engine"

source = "name: T;\n%%\n(c4) Ky(f)ri(g)e(gh) e(hi)lé(h)i(g)son(f) (::)\n"

context = (opts) ->
  ctxt = E.ChantContext.new!
  ctxt\setFont "Fake", 14.4, {}, { Regular: E.fakeFont }
  if opts
    ctxt\setLyricWidthScale opts.width if opts.width
    ctxt\setLyricLetterSpacing opts.spacing if opts.spacing
  ctxt

layout = (opts) ->
  ctxt = context opts
  mappings = E.createMappingsFromSource ctxt, source
  score = E.ChantScore.new ctxt, mappings, false
  score\performLayout ctxt
  score\layoutChantLines ctxt, 1200
  ctxt, score

lyrics = (score) ->
  out = {}
  for line in *score.lines
    for i = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 1
      notation = score.notations[i + 1]
      if notation and notation\hasLyrics!
        for lyric in *notation.lyrics
          out[#out + 1] = lyric
  out

-- 1. Une syllabe mesurée : la largeur est exactement multipliée par le
-- facteur, la hauteur ne bouge pas (la condensation est horizontale).
lyric = D.Lyric.new context!, "Kyrie", D.LyricType.SingleSyllable, nil, nil, 0
baseCtxt = context!
condensedCtxt = context { width: 0.97 }
length = #lyric.text
base = lyric\measureSubstring baseCtxt, length, false, true
condensed = lyric\measureSubstring condensedCtxt, length, false, true
assert math.abs(condensed - 0.97 * base) < 1e-9,
  "largeur mesurée non condensée : #{condensed} ≠ 0,97 × #{base}"
baseBox = lyric\measureSubstring baseCtxt, length, true, true
condensedBox = lyric\measureSubstring condensedCtxt, length, true, true
assert math.abs(condensedBox.height - baseBox.height) < 1e-9, "la hauteur des paroles a changé"
assert math.abs(condensedBox.y - baseBox.y) < 1e-9, "la ligne de base des paroles a changé"

-- 2. Interlettrage : chaque caractère ajoute une fraction du corps.
spacedCtxt = context { spacing: 0.01 }
spaced = lyric\measureSubstring spacedCtxt, length, false, true
perChar = 0.01 * spacedCtxt.textStyles.lyric.size
assert math.abs((spaced - base) - #lyric.text * perChar) < 1e-9,
  "interlettrage inattendu : #{(spaced - base)} pour #{#lyric.text} caractères"

-- 2 bis. Les deux sens et les espaces de mots : la largeur mesurée suit
-- exactement le facteur, espaces compris (ils viennent des métriques du span).
for _, scale in ipairs { 0.9, 1.1 }
  scaledCtxt = context { width: scale }
  scaled = lyric\measureSubstring scaledCtxt, length, false, true
  assert math.abs(scaled - scale * base) < 1e-9,
    "largeur mesurée à #{scale} : #{scaled} ≠ #{scale} × #{base}"
words = D.Lyric.new context!, "in sǽculum", D.LyricType.SingleSyllable, nil, nil, 0
wordsLength = #words.text
wordsBase = words\measureSubstring baseCtxt, wordsLength, false, true
wordsCond = words\measureSubstring(condensedCtxt, wordsLength, false, true)
assert math.abs(wordsCond - 0.97 * wordsBase) < 1e-9,
  "les espaces de mots ne suivent pas le facteur : #{wordsCond} ≠ 0,97 × #{wordsBase}"

-- 3. Mise en page complète : la voyelle centrée reste sur l'origine du neume
-- et chaque parole est plus étroite à 0,97.
baseCtxt, baseScore = layout!
condCtxt, condScore = layout { width: 0.97 }
baseLyrics = lyrics baseScore
condLyrics = lyrics condScore
assert #baseLyrics > 0 and #baseLyrics == #condLyrics, "nombre de paroles incohérent"
baseTotal, condTotal = 0, 0
for i = 1, #baseLyrics
  a, b = baseLyrics[i], condLyrics[i]
  assert math.abs(b.bounds.width - 0.97 * a.bounds.width) < 1e-9, "parole #{i} non condensée"
  assert math.abs((b.bounds.x + b.origin.x) - (a.bounds.x + a.origin.x)) < 1e-9,
    "parole #{i} : centrage déplacé"
  assert math.abs((b.bounds.x + b.origin.x) - b.notation.origin.x) < 1e-9,
    "parole #{i} : la voyelle n'est plus centrée sur le neume"
  baseTotal += a.bounds.width
  condTotal += b.bounds.width
assert condTotal < baseTotal, "la ligne de paroles condensée n'est pas plus étroite"

-- 4. Notes et éléments non lyriques : identiques (mêmes y, mêmes hauteurs).
svg = (opts) ->
  rendered, _, err = Engine.render source, 1200, opts
  assert rendered, "rendu impossible : #{err}"
  rendered
noteYs = (svg) ->
  ys = {}
  for y in svg\gmatch '<use[^>]-y="([^"]+)"'
    ys[#ys + 1] = y
  ys
staffYs = (svg) ->
  ys = {}
  for y in svg\gmatch '<line[^>]-y1="([^"]+)"'
    ys[#ys + 1] = y
  ys
defaultSvg = svg {}
condensedSvg = svg { lyricWidthScale: 0.97 }
assert #noteYs(defaultSvg) == #noteYs(condensedSvg), "nombre de notes changé"
for i, y in ipairs noteYs defaultSvg
  assert noteYs(condensedSvg)[i] == y, "note #{i} déplacée verticalement"
assert table.concat(staffYs(defaultSvg), ",") == table.concat(staffYs(condensedSvg), ","),
  "les lignes de portée ont bougé"

-- 5. Défauts : options absentes, 1 et 0 donnent le même SVG, sans attribut
-- textLength ni letter-spacing ajouté.
assert defaultSvg == svg { lyricWidthScale: 1, lyricLetterSpacing: 0 },
  "les valeurs par défaut changent le rendu"
assert not (defaultSvg\match "letter%-spacing"), "letter-spacing émis à zéro"
spacedSvg = svg { lyricLetterSpacing: 0.01 }
assert (spacedSvg\match 'letter%-spacing="%d'), "letter-spacing absent du rendu"
assert (condensedSvg\match 'textLength="%d'), "textLength absent du rendu condensé"

-- 6. Plages : les valeurs hors bornes sont ramenées dans la plage sûre,
-- 0,9–1,1 (la borne haute dépasse 1 : la dilatation est permise).
bounded = E.ChantContext.new!
for _, scale in ipairs { 0.9, 1.1 }
  bounded\setLyricWidthScale scale
  assert bounded.lyricWidthScale == scale, "borne #{scale} refusée"
bounded\setLyricWidthScale 2
assert bounded.lyricWidthScale == 1.1
bounded\setLyricWidthScale 0.1
assert bounded.lyricWidthScale == 0.9
bounded\setLyricWidthScale 0.85, { 0.85, 1.2 }
assert bounded.lyricWidthScale == 0.85, "bornes explicites non appliquées"
bounded\setLyricLetterSpacing 1
assert bounded.lyricLetterSpacing == 0.02
bounded\setLyricLetterSpacing -1
assert bounded.lyricLetterSpacing == -0.02

-- 6 bis. Coupures : une pièce large dont les paroles sont longues change de
-- nombre de systèmes entre 0,9 et 1,1 (la mesure des paroles entre dans le
-- découpage), et l'échelle rapportée est celle appliquée.
longSource = "name: T;\n%%\n"
for i = 1, 8
  longSource = longSource ..
    "(c4) misericórdiam(f) tuam(g) Dómine(h) exáudi(i) deprecatiónem(j) meam(k) (::)\n"
renderLong = (scale) ->
  rendered, renderedLines = Engine.render longSource, 400, { lyricWidthScale: scale }
  assert rendered, "rendu long impossible à #{scale}"
  assert Engine.lyric_width_scale == scale, "échelle rapportée à #{scale} : #{Engine.lyric_width_scale}"
  #renderedLines
assert renderLong(0.9) < renderLong(1.1),
  "les coupures ne suivent pas la largeur des paroles"

-- 7. Aucune parole : la condensation ne change rien au SVG.
plain = "name: T;\n%%\n(c4) (f)(g)(gh) (::)\n"
renderPlain = (opts) ->
  rendered = Engine.render plain, 800, opts
  assert rendered, "rendu impossible"
  rendered
assert renderPlain! == renderPlain({ lyricWidthScale: 0.97, lyricLetterSpacing: 0.01 }),
  "un chant sans paroles a changé"

print "lyric_width_spec: ok"
