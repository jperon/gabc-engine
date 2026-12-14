local latin = require("gabc_latin")
local sha1 = require("gabc_sha1")
local E = require("exsurge.init")
assert(table.concat(latin.hyphenationPoints("convér"), ",") == "3")
assert(table.concat(latin.hyphenationPoints("sémitas"), ",") == "2,4")
assert(table.concat(latin.hyphenationPoints("nivér"), ",") == "2")
assert(#latin.hyphenationPoints("tens") == 0)
local SOURCE = "name: T;\n%%\n(c4) De(f)us(g) tu(h) convér(i)tens(j) (::)\n"
local off = E.render_svg(SOURCE, 120, {
  greedyStretchLimit = false
})
assert(off == select(1, E.render_svg(SOURCE, 120, {
  hyphenate_within_syllables = false,
  greedyStretchLimit = false
})))
assert(sha1(off) == "df055b0e751bdb036d90b9d114ec71b69ba3508b", "option off : SVG modifié (" .. tostring(sha1(off)) .. ")")
assert(sha1(off) ~= sha1(select(1, E.render_svg(SOURCE, 120, {
  hyphenate_within_syllables = true,
  greedyStretchLimit = false
}))))
local on = select(1, E.render_svg(SOURCE, 120, {
  hyphenate_within_syllables = true,
  greedyStretchLimit = false
}))
assert(string.match(on, '<tspan[^>]*>con</tspan><tspan[^>]*>%-</tspan>'), "préfixe « con » suivi du tiret absent du SVG")
assert(string.match(on, '<tspan[^>]*>vér</tspan>'), "partie droite « vér » absente")
assert(not string.match(on, '<tspan[^>]*>convér</tspan>'), "syllabe entière encore gravée")
local layout
layout = function(source, opts)
  if opts == nil then
    opts = { }
  end
  local ctxt = E.ChantContext.new()
  ctxt:setFont("Fake", 16, { }, {
    Regular = E.fakeFont
  })
  ctxt:setGlyphScaling(12 / ctxt.glyphPunctumWidth)
  for key, value in pairs(opts) do
    ctxt[key] = value
  end
  local score = E.ChantScore.new(ctxt, E.createMappingsFromSource(ctxt, source), false)
  score:performLayout(ctxt)
  score:layoutChantLines(ctxt, 180)
  return ctxt, score
end
local ctxt, score = layout(SOURCE, {
  hyphenateWithinSyllables = true
})
local split = nil
local _list_0 = score.lines
for _index_0 = 1, #_list_0 do
  local line = _list_0[_index_0]
  if line.intraSyllableSplit then
    split = line.intraSyllableSplit
  end
end
assert(split, "aucune césure intra-syllabe")
assert(split.offset == 3, "offset de césure " .. tostring(split.offset) .. " au lieu de 3")
assert(split.lyric.text == "vér", "suffixe dessiné : " .. tostring(split.lyric.text))
assert(split.lyric.originalText == "convér")
assert(split.prefix.text == "con")
assert(split.prefix.spans[#split.prefix.spans].text == "-")
assert(split.notation.notes and #split.notation.notes == 1)
local lyricLines = { }
for i, line in ipairs(score.lines) do
  for k = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 1 do
    lyricLines[score.notations[k + 1]] = i
  end
end
assert(lyricLines[split.notation] == 2, "le neume n'est pas resté sur le système suivant")
assert(split.offset == latin.hyphenationPoints("convér")[1])
local suffixVowel = split.lyric.vowelSegmentStart
assert(suffixVowel ~= nil and suffixVowel >= 0)
local check_no_split
check_no_split = function(label, notes)
  local source = "name: T;\n%%\n(c4) De(f)us(g) tu(h) convér" .. tostring(notes) .. "tens(j) (::)\n"
  local _, sc = layout(source, {
    hyphenateWithinSyllables = true
  })
  local _list_1 = sc.lines
  for _index_0 = 1, #_list_1 do
    local line = _list_1[_index_0]
    assert(not line.intraSyllableSplit, tostring(label) .. " : césure inattendue")
  end
  local svg = select(1, E.render_svg(source, 120, {
    hyphenate_within_syllables = true
  }))
  return assert(not string.match(svg, '<tspan[^>]*>con</tspan><tspan[^>]*>%-</tspan>'), tostring(label) .. " : préfixe coupé gravé")
end
check_no_split("mélisme", "(ij)")
check_no_split("tiret forcé", "-(i)")
local elision = "name: T;\n%%\n(c4) De(f)us(g) tu(h) convér<e></e>(i)tens(j) (::)\n"
local _, sc = layout(elision, {
  hyphenateWithinSyllables = true
})
local _list_1 = sc.lines
for _index_0 = 1, #_list_1 do
  local line = _list_1[_index_0]
  assert(not line.intraSyllableSplit, "élision : césure inattendue")
end
local pipe = "name: T;\n%%\n(c4) De(f)us(g) tu(h) con|vér(i)tens(j) (::)\n"
_, sc = layout(pipe, {
  hyphenateWithinSyllables = true
})
local _list_2 = sc.lines
for _index_0 = 1, #_list_2 do
  local line = _list_2[_index_0]
  assert(not line.intraSyllableSplit, "barre verticale : césure inattendue")
end
return print("intra_syllable_spec: ok")
