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
  local mappings = Gabc.createMappingsFromSource(ctxt, source)
  local score = Chant.ChantScore.new(ctxt, mappings, false)
  score:performLayout(ctxt)
  score:layoutChantLines(ctxt, width)
  return {
    score = score,
    ctxt = ctxt
  }
end
local firstNeumeAfter
firstNeumeAfter = function(score, index)
  local k = index + 1
  while k <= #score.notations do
    local notation = score.notations[k]
    if notation.isNeume and notation.notes and #notation.notes > 0 then
      return notation
    end
    k = k + 1
  end
  return nil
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
local lastNotationOnLine
lastNotationOnLine = function(score, line)
  return score.notations[line.notationsStartIndex + line.numNotationsOnLine]
end
local NOTES = [[name: Custos hauteur;
%%
(c3) a(g) b(h) c(i) d(j) e(k) f(l) g(m) h(n)
]]
local score, ctxt
do
  local _obj_0 = layout(NOTES, 150)
  score, ctxt = _obj_0.score, _obj_0.ctxt
end
assert(#score.lines >= 2, "il faut au moins deux systèmes")
local line = score.lines[1]
local nextLine = score.lines[2]
local custos = line.custos
assert(custos, "custos attendu en fin de premier système")
local lastNeume = lastNeumeOnLine(score, line)
local nextNeume = firstNeumeAfter(score, line.notationsStartIndex + line.numNotationsOnLine)
assert(lastNeume and nextNeume, "neumes encadrant la coupure introuvables")
local lastPos = line.startingClef:pitchToStaffPosition(lastNeume.notes[#lastNeume.notes].pitch)
local nextPos = nextLine.startingClef:pitchToStaffPosition(nextNeume.notes[1].pitch)
assert(lastPos ~= nextPos, "le test doit distinguer dernière note et note suivante")
assert(custos.staffPosition == nextPos, "hauteur du custos " .. tostring(custos.staffPosition) .. " != note suivante " .. tostring(nextPos) .. " (dernière note " .. tostring(lastPos) .. ")")
local BAR = [[name: Custos x;
%%
(c3) a(g) b(h) (:) c(k) d(j)
]]
do
  local _obj_0 = layout(BAR, 200)
  score, ctxt = _obj_0.score, _obj_0.ctxt
end
line = score.lines[1]
assert(#score.lines == 2, "la barre doit finir le premier système")
custos = line.custos
assert(custos, "custos attendu après la barre, la pièce continuant")
local last = lastNotationOnLine(score, line)
assert(last.isDivider, "le système doit finir par une barre")
assert(math.abs(custos.bounds:right() - line.staffRight) < 0.0001, "custos pas au bord droit (" .. tostring(custos.bounds:right()) .. " != " .. tostring(line.staffRight) .. ")")
assert(custos.bounds.x > last.bounds:right() + ctxt.intraNeumeSpacing, "custos collé à la dernière notation (" .. tostring(custos.bounds.x) .. " <= " .. tostring(last.bounds:right()) .. " + marge)")
local _list_0 = {
  150,
  800
}
for _index_0 = 1, #_list_0 do
  local width = _list_0[_index_0]
  score = layout(NOTES, width).score
  local lastLine = score.lines[#score.lines]
  assert(lastLine.custos == nil, "aucun custos en fin de pièce (largeur " .. tostring(width) .. ")")
end
local FINAL = [[name: Custos barre finale;
%%
(c3) a(g) b(h) c(i) d(j) (::) e(k) f(l) g(m)
]]
score = layout(FINAL, 150).score
local barLine = nil
local _list_1 = score.lines
for _index_0 = 1, #_list_1 do
  local candidate = _list_1[_index_0]
  if lastNotationOnLine(score, candidate).className == "DoubleBar" then
    barLine = candidate
  end
end
assert(barLine, "un système doit finir par la double barre")
assert(firstNeumeAfter(score, barLine.notationsStartIndex + barLine.numNotationsOnLine), "le test doit avoir des notes après la double barre")
assert(barLine.custos == nil, "pas de custos après une barre finale")
return print("custos_spec : OK")
