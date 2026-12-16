local E = require("exsurge.init")
local D = require("exsurge.drawing")
local layout
layout = function(source, width, textSize)
  local ctxt = D.ChantContext.new()
  ctxt:setFont("Fake", textSize, { }, {
    Regular = E.fakeFont
  })
  ctxt:setGlyphScaling(12 / ctxt.glyphPunctumWidth)
  ctxt.unbreakableSyllableNotes = 0
  ctxt.unbreakableInitialNotes = 0
  ctxt.unbreakableFinalNotes = 0
  ctxt.minimumDividerSpace = true
  ctxt.keepLyricsWithinStaffRight = true
  ctxt.justifyBetweenSyllables = true
  ctxt.greedyStretchLimit = false
  ctxt.hyphenate_within_syllables = true
  ctxt.rubric_italics = true
  local mappings = E.createMappingsFromSource(ctxt, source)
  local score = E.ChantScore.new(ctxt, mappings, false)
  score:performLayout(ctxt)
  score:layoutChantLines(ctxt, width)
  return ctxt, score
end
local verse = "<i>Ps.</i> Dó(g)mi(hg)nus(gj) re(j)gná(j)vit,(j) de(j)có(ji)rem(jk) in(k)dú(jk)tus(j) est :(j.) *(:) in(jh~)dú(hj)tus(j) est(j) Dó(j)mi(j)nus(j) for(j)ti(j)tú(j)di(j)nem,(jji) et(gh) prae(ji)cín(h)xit(h) se.(g.) (::) "
local source = "name: Lux fulgebit;\nmode:8;\n%%\n(c4) " .. verse
local WIDTH = 959
local TEXT = 45
local ctxt, score = layout(source, WIDTH, TEXT)
local starOf
starOf = function(score)
  for k, n in ipairs(score.notations) do
    if n.isDivider and n:hasLyrics() then
      local _list_0 = n.lyrics
      for _index_0 = 1, #_list_0 do
        local l = _list_0[_index_0]
        if l.spans and l.spans[1] and l.spans[1].text == "*" then
          return k, n, l
        end
      end
    end
  end
  return nil
end
local index, bar, star = starOf(score)
assert(star, "astérisque de chœur introuvable")
local line = nil
local _list_0 = score.lines
for _index_0 = 1, #_list_0 do
  local l = _list_0[_index_0]
  if index > l.notationsStartIndex and index <= l.notationsStartIndex + l.numNotationsOnLine then
    line = l
  end
end
assert(line, "astérisque hors de toute ligne")
local left, right = star:getLeft(), star:getRight()
assert(right <= line.staffRight + 0.0001, "astérisque hors du système : droite " .. tostring(right) .. " > " .. tostring(line.staffRight))
local colonRight = nil
for k = index - 1, line.notationsStartIndex + 1, -1 do
  local n = score.notations[k]
  if n:hasLyrics() then
    colonRight = n.lyrics[#n.lyrics]:getRight()
    break
  end
end
assert(colonRight, "deux-points introuvable avant l'astérisque")
assert(colonRight <= left + 0.0001, "deux-points recouvert par l'astérisque : deux-points jusqu'à " .. tostring(colonRight) .. ", astérisque à partir de " .. tostring(left))
local interverbal = ctxt.staffInterval * ctxt.dimensions.interwordspacenotes
local isWordBoundary
isWordBoundary = function(p, c)
  if not (p:allowsConnector()) then
    return true
  end
  local lt = c.lyricType
  return not (lt == D.LyricType.MiddleSyllable or lt == D.LyricType.EndingSyllable)
end
local prev = nil
for k = line.notationsStartIndex + 1, line.notationsStartIndex + line.numNotationsOnLine do
  local _continue_0 = false
  repeat
    local n = score.notations[k]
    if not (n:hasLyrics()) then
      _continue_0 = true
      break
    end
    if prev then
      local p = prev.lyrics[#prev.lyrics]
      local c = n.lyrics[1]
      if isWordBoundary(p, c) then
        local gap = c:getLeft() - p:getRight()
        assert(gap >= interverbal - 0.0001, "espace de mot " .. tostring(gap) .. " sous l'espace inter-verbal " .. tostring(interverbal) .. " (" .. tostring(p.originalText) .. " -> " .. tostring(c.originalText) .. ")")
      end
    end
    prev = n
    _continue_0 = true
  until true
  if not _continue_0 then
    break
  end
end
