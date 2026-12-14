local js = require("exsurge.js")
local ex = require("exsurge")
local Drawing = require("exsurge.drawing")
local Gabc = require("exsurge.gabc")
local Chant = require("exsurge.chant")
local Engine = require("gabc_engine")
local fontWithDescenders = {
  unitsPerEm = 1000,
  descender = 0.3,
  layout = function(text)
    return {
      advanceWidth = 500 * js.length16(text),
      bbox = {
        minX = 0,
        maxY = 1000,
        height = 1000
      }
    }
  end
}
local fontWithoutDescenders = {
  unitsPerEm = 1000,
  descender = 0,
  layout = function(text)
    return {
      advanceWidth = 500 * js.length16(text),
      bbox = {
        minX = 0,
        maxY = 1000,
        height = 1000
      }
    }
  end
}
local SOURCE = [[name: Jambages;
%%
(c4) Quí(f) sunt(g) (,) qui(h) géns(i) (,) pu(g)pulus(h) (::)
]]
local layout
layout = function(font, width)
  local ctxt = Drawing.ChantContext.new()
  ctxt:setFont("Fake", 16, { }, {
    Regular = font
  })
  ctxt:setGlyphScaling(12 / ctxt.glyphPunctumWidth)
  local mappings = Gabc.createMappingsFromSource(ctxt, SOURCE)
  local score = Chant.ChantScore.new(ctxt, mappings, false)
  score:performLayout(ctxt)
  score:layoutChantLines(ctxt, width)
  return score
end
local systemBounds
systemBounds = function(score)
  local lines = { }
  local _list_0 = score.lines
  for _index_0 = 1, #_list_0 do
    local line = _list_0[_index_0]
    local top = line.bounds.y + (line.notationBounds and line.notationBounds.y or 0)
    local height = line.notationBounds and line.notationBounds.height or line.bounds.height
    lines[#lines + 1] = {
      top = top,
      bottom = top + height
    }
  end
  table.sort(lines, function(a, b)
    return a.top < b.top
  end)
  local svg_h
  if #lines > 0 then
    svg_h = lines[#lines].bottom
  else
    svg_h = 1
  end
  return Engine.system_bounds(lines, svg_h)
end
local lyrics
lyrics = function(line)
  local out = { }
  for i = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 1 do
    local notation = line.score.notations[i + 1]
    local _list_0 = notation.lyrics
    for _index_0 = 1, #_list_0 do
      local lyric = _list_0[_index_0]
      if lyric and lyric.bounds and lyric.origin then
        out[#out + 1] = lyric
      end
    end
  end
  return out
end
local textBottom
textBottom = function(line, font)
  local deepest = nil
  local _list_0 = lyrics(line)
  for _index_0 = 1, #_list_0 do
    local lyric = _list_0[_index_0]
    local bottom = lyric.bounds.y + font.descender * line.lyricLineHeight / 1.1
    if not deepest or bottom > deepest then
      deepest = bottom
    end
  end
  return deepest
end
local boxBottom
boxBottom = function(line)
  local maxOrigin = 0
  local _list_0 = lyrics(line)
  for _index_0 = 1, #_list_0 do
    local lyric = _list_0[_index_0]
    maxOrigin = math.max(maxOrigin, lyric.origin.y)
  end
  local offset = line.lyricLineBaseline - maxOrigin
  return offset + line.lyricLineHeight * line.numLyricLines + line.extraTextOnlyHeight
end
local score = layout(fontWithDescenders, 150)
assert(#score.lines >= 2, "descender_spec : au moins deux systèmes attendus, vu " .. tostring(#score.lines))
local bounds = systemBounds(score)
assert(#bounds == #score.lines)
for i, line in ipairs(score.lines) do
  local _continue_0 = false
  repeat
    local bottom = textBottom(line, fontWithDescenders)
    if not (bottom) then
      _continue_0 = true
      break
    end
    assert(line.notationBounds:bottom() >= bottom - 1e-6, "descender_spec : système " .. tostring(i) .. ", bas " .. tostring(line.notationBounds:bottom()) .. " au-dessus du texte " .. tostring(bottom))
    assert(bounds[i][2] >= bottom - 1e-6, "descender_spec : système " .. tostring(i) .. ", frontière " .. tostring(bounds[i][2]) .. " au-dessus du texte " .. tostring(bottom))
    _continue_0 = true
  until true
  if not _continue_0 then
    break
  end
end
local extended = false
for i, line in ipairs(score.lines) do
  if textBottom(line, fontWithDescenders) and line.notationBounds:bottom() > boxBottom(line) + 1e-6 then
    extended = true
  end
end
assert(extended, "descender_spec : aucun système étendu sous la boîte de ligne")
local reference = #score.lines
score = layout(fontWithoutDescenders, 150)
assert(#score.lines == reference, "descender_spec : " .. tostring(#score.lines) .. " systèmes sans descendantes, " .. tostring(reference) .. " avec")
bounds = systemBounds(score)
assert(#bounds == #score.lines)
for i, line in ipairs(score.lines) do
  local _continue_0 = false
  repeat
    if not (line.numLyricLines > 0) then
      _continue_0 = true
      break
    end
    assert(math.abs(line.notationBounds:bottom() - boxBottom(line)) < 1e-6, "descender_spec : système " .. tostring(i) .. ", bas " .. tostring(line.notationBounds:bottom()) .. " ≠ boîte " .. tostring(boxBottom(line)))
    _continue_0 = true
  until true
  if not _continue_0 then
    break
  end
end
return print("descender_spec: ok")
