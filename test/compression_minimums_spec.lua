local E = require("exsurge.init")
local D = require("exsurge.drawing")
local S = require("exsurge.signs")
local LyricType = D.LyricType
local read
read = function(name)
  local file = assert(io.open("test/fixtures/compression/" .. name, "rb"))
  local text = file:read("*a")
  file:close()
  return text
end
local layout
layout = function(source, width, scale)
  local ctxt = D.ChantContext.new()
  ctxt:setFont("Fake", 57.348, { }, {
    Regular = E.fakeFont
  })
  ctxt:setGlyphScaling(24.6 / 2 / ctxt.glyphPunctumWidth)
  ctxt.minimumDividerSpace = true
  ctxt.keepLyricsWithinStaffRight = true
  ctxt.lyricWidthScale = scale
  local mappings = E.createMappingsFromSource(ctxt, source)
  local score = E.ChantScore.new(ctxt, mappings, false)
  score:performLayout(ctxt)
  score:layoutChantLines(ctxt, width)
  return ctxt, score
end
local continuesWord
continuesWord = function(p, c)
  return p:allowsConnector() and (c.lyricType == LyricType.MiddleSyllable or c.lyricType == LyricType.EndingSyllable)
end
local isWordLyric
isWordLyric = function(lyric)
  return lyric.originalText and lyric.originalText ~= "" and (lyric.lyricType == LyricType.SingleSyllable or lyric.lyricType == LyricType.BeginningSyllable or lyric.lyricType == LyricType.MiddleSyllable or lyric.lyricType == LyricType.EndingSyllable)
end
local checkMinimums
checkMinimums = function(label, source, width, scale)
  local ctxt, score = layout(source, width, scale)
  local reflows = 0
  for lineIndex, line in ipairs(score.lines) do
    local prev = nil
    local prevLyrics = { }
    for idx = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 1 do
      local _continue_0 = false
      repeat
        local notation = score.notations[idx + 1]
        if not (notation) then
          _continue_0 = true
          break
        end
        if notation.isDivider and prev then
          local minimum = S.barSpace(ctxt, notation)
          local gap = notation.bounds.x - prev.bounds:right()
          assert(gap >= minimum - 1e-6, tostring(label) .. ", système " .. tostring(lineIndex) .. " : barre à " .. tostring(gap) .. " de ce qui précède, minimum " .. tostring(minimum))
        end
        local lyrics = { }
        local _list_0 = notation.lyrics or { }
        for _index_0 = 1, #_list_0 do
          local lyric = _list_0[_index_0]
          if isWordLyric(lyric) then
            lyrics[#lyrics + 1] = lyric
          end
        end
        if #lyrics > 0 and #prevLyrics > 0 then
          local p, c = prevLyrics[#prevLyrics], lyrics[1]
          if not (continuesWord(p, c)) then
            local gap = c:getLeft() - p:getRight()
            assert(gap >= ctxt.minLyricWordSpacing - 1e-6, tostring(label) .. ", système " .. tostring(lineIndex) .. " : « " .. tostring(p.originalText) .. "|" .. tostring(c.originalText) .. " » à " .. tostring(gap) .. ", minimum " .. tostring(ctxt.minLyricWordSpacing))
          end
        end
        if #lyrics > 0 then
          prevLyrics = lyrics
        end
        prev = notation
        _continue_0 = true
      until true
      if not _continue_0 then
        break
      end
    end
    local nxt = score.lines[lineIndex + 1]
    if line.reflowed and nxt then
      assert(line.plannedEnd == nxt.notationsStartIndex, tostring(label) .. " : renvoi à " .. tostring(line.plannedEnd) .. " mais le système suivant commence à " .. tostring(nxt.notationsStartIndex))
      local first = nil
      local idx = nxt.notationsStartIndex
      while not first and idx < nxt.notationsStartIndex + nxt.numNotationsOnLine do
        local notation = score.notations[idx + 1]
        local _list_0 = notation.lyrics or { }
        for _index_0 = 1, #_list_0 do
          local lyric = _list_0[_index_0]
          if isWordLyric(lyric) then
            first = lyric
            break
          end
        end
        idx = idx + 1
      end
      assert(first and (first.lyricType == LyricType.BeginningSyllable or first.lyricType == LyricType.SingleSyllable), tostring(label) .. ", système " .. tostring(lineIndex + 1) .. " : commence au milieu du mot « " .. tostring(first and first.originalText or "?") .. " » après renvoi")
      reflows = reflows + 1
    end
  end
  return reflows
end
local reflows = checkMinimums("115, 959 unités, échelle 0,85", read("115.gabc"), 959.33858267716, 0.85)
assert(reflows > 0, "115 : aucun renvoi de mot, le cas ne couvre plus le défaut")
checkMinimums("476, 800 unités, échelle 0,60", read("476.gabc"), 800, 0.60)
return print("compression_minimums_spec: ok")
