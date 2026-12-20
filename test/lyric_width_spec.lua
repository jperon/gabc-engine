require("gabc_env").set(require("gabc_pure"))
local E = require("exsurge.init")
local D = require("exsurge.drawing")
local Engine = require("gabc_engine")
local source = "name: T;\n%%\n(c4) Ky(f)ri(g)e(gh) e(hi)lé(h)i(g)son(f) (::)\n"
local context
context = function(opts)
  local ctxt = E.ChantContext.new()
  ctxt:setFont("Fake", 14.4, { }, {
    Regular = E.fakeFont
  })
  if opts then
    if opts.width then
      ctxt:setLyricWidthScale(opts.width)
    end
    if opts.spacing then
      ctxt:setLyricLetterSpacing(opts.spacing)
    end
  end
  return ctxt
end
local layout
layout = function(opts)
  local ctxt = context(opts)
  local mappings = E.createMappingsFromSource(ctxt, source)
  local score = E.ChantScore.new(ctxt, mappings, false)
  score:performLayout(ctxt)
  score:layoutChantLines(ctxt, 1200)
  return ctxt, score
end
local lyrics
lyrics = function(score)
  local out = { }
  local _list_0 = score.lines
  for _index_0 = 1, #_list_0 do
    local line = _list_0[_index_0]
    for i = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 1 do
      local notation = score.notations[i + 1]
      if notation and notation:hasLyrics() then
        local _list_1 = notation.lyrics
        for _index_1 = 1, #_list_1 do
          local lyric = _list_1[_index_1]
          out[#out + 1] = lyric
        end
      end
    end
  end
  return out
end
local lyric = D.Lyric.new(context(), "Kyrie", D.LyricType.SingleSyllable, nil, nil, 0)
local baseCtxt = context()
local condensedCtxt = context({
  width = 0.97
})
local length = #lyric.text
local base = lyric:measureSubstring(baseCtxt, length, false, true)
local condensed = lyric:measureSubstring(condensedCtxt, length, false, true)
assert(math.abs(condensed - 0.97 * base) < 1e-9, "largeur mesurée non condensée : " .. tostring(condensed) .. " ≠ 0,97 × " .. tostring(base))
local baseBox = lyric:measureSubstring(baseCtxt, length, true, true)
local condensedBox = lyric:measureSubstring(condensedCtxt, length, true, true)
assert(math.abs(condensedBox.height - baseBox.height) < 1e-9, "la hauteur des paroles a changé")
assert(math.abs(condensedBox.y - baseBox.y) < 1e-9, "la ligne de base des paroles a changé")
local spacedCtxt = context({
  spacing = 0.01
})
local spaced = lyric:measureSubstring(spacedCtxt, length, false, true)
local perChar = 0.01 * spacedCtxt.textStyles.lyric.size
assert(math.abs((spaced - base) - #lyric.text * perChar) < 1e-9, "interlettrage inattendu : " .. tostring((spaced - base)) .. " pour " .. tostring(#lyric.text) .. " caractères")
for _, scale in ipairs({
  0.9,
  1.1
}) do
  local scaledCtxt = context({
    width = scale
  })
  local scaled = lyric:measureSubstring(scaledCtxt, length, false, true)
  assert(math.abs(scaled - scale * base) < 1e-9, "largeur mesurée à " .. tostring(scale) .. " : " .. tostring(scaled) .. " ≠ " .. tostring(scale) .. " × " .. tostring(base))
end
local words = D.Lyric.new(context(), "in sǽculum", D.LyricType.SingleSyllable, nil, nil, 0)
local wordsLength = #words.text
local wordsBase = words:measureSubstring(baseCtxt, wordsLength, false, true)
local wordsCond = words:measureSubstring(condensedCtxt, wordsLength, false, true)
assert(math.abs(wordsCond - 0.97 * wordsBase) < 1e-9, "les espaces de mots ne suivent pas le facteur : " .. tostring(wordsCond) .. " ≠ 0,97 × " .. tostring(wordsBase))
local baseScore
baseCtxt, baseScore = layout()
local condCtxt, condScore = layout({
  width = 0.97
})
local baseLyrics = lyrics(baseScore)
local condLyrics = lyrics(condScore)
assert(#baseLyrics > 0 and #baseLyrics == #condLyrics, "nombre de paroles incohérent")
local baseTotal, condTotal = 0, 0
for i = 1, #baseLyrics do
  local a, b = baseLyrics[i], condLyrics[i]
  assert(math.abs(b.bounds.width - 0.97 * a.bounds.width) < 1e-9, "parole " .. tostring(i) .. " non condensée")
  assert(math.abs((b.bounds.x + b.origin.x) - (a.bounds.x + a.origin.x)) < 1e-9, "parole " .. tostring(i) .. " : centrage déplacé")
  assert(math.abs((b.bounds.x + b.origin.x) - b.notation.origin.x) < 1e-9, "parole " .. tostring(i) .. " : la voyelle n'est plus centrée sur le neume")
  baseTotal = baseTotal + a.bounds.width
  condTotal = condTotal + b.bounds.width
end
assert(condTotal < baseTotal, "la ligne de paroles condensée n'est pas plus étroite")
local svg
svg = function(opts)
  local rendered, _, err = Engine.render(source, 1200, opts)
  assert(rendered, "rendu impossible : " .. tostring(err))
  return rendered
end
local noteYs
noteYs = function(svg)
  local ys = { }
  for y in svg:gmatch('<use[^>]-y="([^"]+)"') do
    ys[#ys + 1] = y
  end
  return ys
end
local staffYs
staffYs = function(svg)
  local ys = { }
  for y in svg:gmatch('<line[^>]-y1="([^"]+)"') do
    ys[#ys + 1] = y
  end
  return ys
end
local defaultSvg = svg({ })
local condensedSvg = svg({
  lyricWidthScale = 0.97
})
assert(#noteYs(defaultSvg) == #noteYs(condensedSvg), "nombre de notes changé")
for i, y in ipairs(noteYs(defaultSvg)) do
  assert(noteYs(condensedSvg)[i] == y, "note " .. tostring(i) .. " déplacée verticalement")
end
assert(table.concat(staffYs(defaultSvg), ",") == table.concat(staffYs(condensedSvg), ","), "les lignes de portée ont bougé")
assert(defaultSvg == svg({
  lyricWidthScale = 1,
  lyricLetterSpacing = 0
}, "les valeurs par défaut changent le rendu"))
assert(not (defaultSvg:match("letter%-spacing")), "letter-spacing émis à zéro")
local spacedSvg = svg({
  lyricLetterSpacing = 0.01
})
assert((spacedSvg:match('letter%-spacing="%d')), "letter-spacing absent du rendu")
assert((condensedSvg:match('textLength="%d')), "textLength absent du rendu condensé")
local bounded = E.ChantContext.new()
for _, scale in ipairs({
  0.9,
  1.1
}) do
  bounded:setLyricWidthScale(scale)
  assert(bounded.lyricWidthScale == scale, "borne " .. tostring(scale) .. " refusée")
end
bounded:setLyricWidthScale(2)
assert(bounded.lyricWidthScale == 1.1)
bounded:setLyricWidthScale(0.1)
assert(bounded.lyricWidthScale == 0.9)
bounded:setLyricWidthScale(0.85, {
  0.85,
  1.2
})
assert(bounded.lyricWidthScale == 0.85, "bornes explicites non appliquées")
bounded:setLyricLetterSpacing(1)
assert(bounded.lyricLetterSpacing == 0.02)
bounded:setLyricLetterSpacing(-1)
assert(bounded.lyricLetterSpacing == -0.02)
local longSource = "name: T;\n%%\n"
for i = 1, 8 do
  longSource = longSource .. "(c4) misericórdiam(f) tuam(g) Dómine(h) exáudi(i) deprecatiónem(j) meam(k) (::)\n"
end
local renderLong
renderLong = function(scale)
  local rendered, renderedLines = Engine.render(longSource, 400, {
    lyricWidthScale = scale
  })
  assert(rendered, "rendu long impossible à " .. tostring(scale))
  assert(Engine.lyric_width_scale == scale, "échelle rapportée à " .. tostring(scale) .. " : " .. tostring(Engine.lyric_width_scale))
  return #renderedLines
end
assert(renderLong(0.9) < renderLong(1.1), "les coupures ne suivent pas la largeur des paroles")
local plain = "name: T;\n%%\n(c4) (f)(g)(gh) (::)\n"
local renderPlain
renderPlain = function(opts)
  local rendered = Engine.render(plain, 800, opts)
  assert(rendered, "rendu impossible")
  return rendered
end
assert(renderPlain() == renderPlain({
  lyricWidthScale = 0.97,
  lyricLetterSpacing = 0.01
}), "un chant sans paroles a changé")
return print("lyric_width_spec: ok")
