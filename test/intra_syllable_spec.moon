-- Césure à l'intérieur d'une syllabe GABC (hyphenate_within_syllables) :
-- option opt-in, désactivée par défaut ; la partie coupée termine la ligne
-- précédente sans note suivie du tiret, le neume reste avec la partie droite.
latin = require "gabc_latin"
sha1 = require "gabc_sha1"
E = require "exsurge.init"

-- 1. Points de coupure latins sur texte nu (offsets UTF-16).
assert table.concat(latin.hyphenationPoints("convér"), ",") == "3"
assert table.concat(latin.hyphenationPoints("sémitas"), ",") == "2,4"
assert table.concat(latin.hyphenationPoints("nivér"), ",") == "2"
assert #latin.hyphenationPoints("tens") == 0

SOURCE = "name: T;\n%%\n(c4) De(f)us(g) tu(h) convér(i)tens(j) (::)\n"

-- 2. Option désactivée (défaut) : SVG byte-identique à l'état d'avant et à
-- l'option explicite false.
off = E.render_svg SOURCE, 120, { greedyStretchLimit: false }
assert off == select 1, E.render_svg SOURCE, 120, { hyphenate_within_syllables: false, greedyStretchLimit: false }
assert sha1(off) == "081ae5a5b49b07602ed4faf9bd993fb41a8b8337",
  "option off : SVG modifié (#{sha1 off})"
assert sha1(off) != sha1(select 1, E.render_svg SOURCE, 120, { hyphenate_within_syllables: true, greedyStretchLimit: false })

-- 3. Option activée : césure à la frontière latine « con|vér », avant la
-- voyelle centrée de la partie droite ; le neume reste avec « vér ».
on = select 1, E.render_svg SOURCE, 120, { hyphenate_within_syllables: true, greedyStretchLimit: false }
assert string.match(on, '<tspan[^>]*>con</tspan><tspan[^>]*>%-</tspan>'),
  "préfixe « con » suivi du tiret absent du SVG"
assert string.match(on, '<tspan[^>]*>vér</tspan>'), "partie droite « vér » absente"
assert not string.match(on, '<tspan[^>]*>convér</tspan>'), "syllabe entière encore gravée"

layout = (source, opts = {}) ->
  ctxt = E.ChantContext.new!
  ctxt\setFont "Fake", 16, {}, { Regular: E.fakeFont }
  ctxt\setGlyphScaling 12 / ctxt.glyphPunctumWidth
  for key, value in pairs opts
    ctxt[key] = value
  score = E.ChantScore.new ctxt, E.createMappingsFromSource(ctxt, source), false
  score\performLayout ctxt
  score\layoutChantLines ctxt, 180
  ctxt, score

ctxt, score = layout SOURCE, { hyphenateWithinSyllables: true }
split = nil
for line in *score.lines
  split = line.intraSyllableSplit if line.intraSyllableSplit
assert split, "aucune césure intra-syllabe"
assert split.offset == 3, "offset de césure #{split.offset} au lieu de 3"
assert split.lyric.text == "vér", "suffixe dessiné : #{split.lyric.text}"
assert split.lyric.originalText == "convér"
assert split.prefix.text == "con"
assert split.prefix.spans[#split.prefix.spans].text == "-"
assert split.notation.notes and #split.notation.notes == 1
lyricLines = {}
for i, line in ipairs score.lines
  for k = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 1
    lyricLines[score.notations[k + 1]] = i
assert lyricLines[split.notation] == 2, "le neume n'est pas resté sur le système suivant"
-- La frontière est bien avant la voyelle de la partie droite.
assert split.offset == latin.hyphenationPoints("convér")[1]
suffixVowel = split.lyric.vowelSegmentStart
assert suffixVowel != nil and suffixVowel >= 0

-- 4. Aucun point sur une élision, un mélisme, un tiret forcé ou un `|`.
check_no_split = (label, notes) ->
  source = "name: T;\n%%\n(c4) De(f)us(g) tu(h) convér#{notes}tens(j) (::)\n"
  _, sc = layout source, { hyphenateWithinSyllables: true }
  for line in *sc.lines
    assert not line.intraSyllableSplit, "#{label} : césure inattendue"
  svg = select 1, E.render_svg source, 120, { hyphenate_within_syllables: true }
  assert not string.match(svg, '<tspan[^>]*>con</tspan><tspan[^>]*>%-</tspan>'),
    "#{label} : préfixe coupé gravé"
check_no_split "mélisme", "(ij)"
check_no_split "tiret forcé", "-(i)"
elision = "name: T;\n%%\n(c4) De(f)us(g) tu(h) convér<e></e>(i)tens(j) (::)\n"
_, sc = layout elision, { hyphenateWithinSyllables: true }
for line in *sc.lines
  assert not line.intraSyllableSplit, "élision : césure inattendue"
pipe = "name: T;\n%%\n(c4) De(f)us(g) tu(h) con|vér(i)tens(j) (::)\n"
_, sc = layout pipe, { hyphenateWithinSyllables: true }
for line in *sc.lines
  assert not line.intraSyllableSplit, "barre verticale : césure inattendue"

print "intra_syllable_spec: ok"
