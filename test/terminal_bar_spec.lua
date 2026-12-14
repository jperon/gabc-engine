local init = require("exsurge.init")
local D = require("exsurge.drawing")
local Gabc = require("exsurge.gabc")
local Chant = require("exsurge.chant")
local layout
layout = function(source, width)
  local ctxt = D.ChantContext.new()
  ctxt:setFont("Fake", 16, { }, {
    Regular = init.fakeFont
  })
  ctxt:setGlyphScaling(12 / ctxt.glyphPunctumWidth)
  ctxt.minimumDividerSpace = true
  ctxt.keepLyricsWithinStaffRight = true
  local mappings = Gabc.createMappingsFromSource(ctxt, source)
  local score = Chant.ChantScore.new(ctxt, mappings, false)
  score:performLayout(ctxt)
  score:layoutChantLines(ctxt, width)
  return {
    score = score,
    ctxt = ctxt
  }
end
local lastNotationOnLine
lastNotationOnLine = function(score, line)
  return score.notations[line.notationsStartIndex + line.numNotationsOnLine]
end
local lastNeumeOnLine
lastNeumeOnLine = function(score, line)
  local last = nil
  for k = line.notationsStartIndex + 1, line.notationsStartIndex + line.numNotationsOnLine do
    local notation = score.notations[k]
    if notation.isNeume and notation.notes and #notation.notes > 0 then
      last = notation
    end
  end
  return last
end
local _list_0 = {
  "(:)",
  "(;)",
  "(,)"
}
for _index_0 = 1, #_list_0 do
  local bar = _list_0[_index_0]
  local source = "name: Barre terminale;\n%%\n(c3) a(g) b(h) " .. tostring(bar) .. " c(k) d(j)\n"
  local score, ctxt
  do
    local _obj_0 = layout(source, 150)
    score, ctxt = _obj_0.score, _obj_0.ctxt
  end
  local line = score.lines[1]
  local barNotation = lastNotationOnLine(score, line)
  assert(barNotation.isDivider, tostring(bar) .. " : le premier système doit finir par la barre")
  local custos = line.custos
  assert(custos, tostring(bar) .. " : custos attendu après une barre simple terminale")
  local lastNeume = lastNeumeOnLine(score, line)
  assert(lastNeume.bounds:right() < barNotation.bounds.x, tostring(bar) .. " : barre (" .. tostring(barNotation.bounds.x) .. ") avant la dernière note (" .. tostring(lastNeume.bounds:right()) .. ")")
  local minSpace = require("exsurge.signs").barSpace(ctxt, barNotation)
  assert(barNotation.bounds:right() <= custos.bounds.x - minSpace + 0.01, tostring(bar) .. " : barre (" .. tostring(barNotation.bounds:right()) .. ") trop proche du custos (" .. tostring(custos.bounds.x) .. ", espace min " .. tostring(minSpace) .. ")")
  assert(custos.bounds:right() <= line.staffRight + 0.0001, tostring(bar) .. " : custos déborde du bord droit")
  local center = (lastNeume.bounds:right() + custos.bounds.x - barNotation.bounds.width) / 2
  assert(math.abs(barNotation.bounds.x - center) > 0.5, tostring(bar) .. " : la barre terminale est restée centrée entre la note et le custos")
end
local FINAL = "name: Double barre terminale;\n%%\n(c4) a(f) b(g) c(h) (::) d(i) e(j)\n"
local score
score = layout(FINAL, 200).score
local line = score.lines[1]
local barNotation = lastNotationOnLine(score, line)
assert(barNotation.className == "DoubleBar", "le système doit finir par la double barre")
assert(line.custos == nil, tostring(line.custos and line.custos.className) .. " : pas de custos après une double barre")
local lastNeume = lastNeumeOnLine(score, line)
assert(barNotation.bounds.x > lastNeume.bounds:right(), "double barre (" .. tostring(barNotation.bounds.x) .. ") avant la dernière note (" .. tostring(lastNeume.bounds:right()) .. ")")
assert(math.abs(barNotation.bounds:right() - line.staffRight) < 0.01, "double barre pas au bord droit du système justifié (" .. tostring(barNotation.bounds:right()) .. " != " .. tostring(line.staffRight) .. ")")
local MID = "name: Double barre intermédiaire;\n%%\n(c4) a(f) b(g) (::) c(h) d(i)\n"
score = layout(MID, 500).score
line = score.lines[1]
assert(#score.lines == 1, "le cas intermédiaire doit tenir sur un seul système")
local barIndex = nil
for k = line.notationsStartIndex + 1, line.notationsStartIndex + line.numNotationsOnLine do
  if score.notations[k].className == "DoubleBar" then
    barIndex = k
  end
end
assert(barIndex, "double barre intermédiaire introuvable")
local bar = score.notations[barIndex]
local prev = score.notations[barIndex - 1]
local nxt = score.notations[barIndex + 1]
local expected = (prev.bounds:right() + nxt.bounds.x - bar.bounds.width) / 2
assert(math.abs(bar.bounds.x - expected) < 0.01, "double barre intermédiaire non centrée (" .. tostring(bar.bounds.x) .. " != " .. tostring(expected) .. ")")
assert(bar.bounds:right() < nxt.bounds.x, "double barre intermédiaire empiète sur la note suivante")
local _list_1 = {
  150,
  800
}
for _index_0 = 1, #_list_1 do
  local width = _list_1[_index_0]
  score = layout(FINAL, width).score
  local lastLine = score.lines[#score.lines]
  assert(lastLine.custos == nil, "aucun custos en fin de pièce (largeur " .. tostring(width) .. ")")
end
return print("terminal_bar_spec : OK")
