local init = require("exsurge.init")
local D = require("exsurge.drawing")
local Gabc = require("exsurge.gabc")
local Chant = require("exsurge.chant")
local Pitch
Pitch = require("exsurge.core").Pitch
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
local SOURCE = [[name: Custos altération;
%%
(c2) a(f) b(e) c(d) x(fxf) e(e) f(d) g(c)
]]
local _list_0 = {
  60,
  140
}
for _index_0 = 1, #_list_0 do
  local width = _list_0[_index_0]
  local ok, result = pcall(layout, SOURCE, width)
  assert(ok, "plantage à la largeur " .. tostring(width) .. " : " .. tostring(result))
  local score
  score = result.score
  local hasFlatDo = false
  local _list_1 = score.notations
  for _index_1 = 1, #_list_1 do
    local notation = _list_1[_index_1]
    if notation.notes then
      local _list_2 = notation.notes
      for _index_2 = 1, #_list_2 do
        local note = _list_2[_index_2]
        if note.pitch and note.pitch.step == -1 then
          hasFlatDo = true
        end
      end
    end
  end
  assert(hasFlatDo, "le GABC doit produire un Do♭ (step -1)")
  local _list_2 = score.lines
  for _index_1 = 1, #_list_2 do
    local line = _list_2[_index_1]
    if line.custos then
      assert(type(line.custos.staffPosition) == "number", "custos sans hauteur (largeur " .. tostring(width) .. ")")
    end
  end
  local first = score.lines[1]
  assert(first.custos, "custos attendu en fin de premier système (largeur " .. tostring(width) .. ")")
  assert(first.custos.staffPosition == 2, "le custos de Do♭ doit viser Si (poste 2), pas " .. tostring(first.custos.staffPosition) .. " (largeur " .. tostring(width) .. ")")
end
assert(Pitch.stepToStaffOffset(-1) == -1, "stepToStaffOffset(-1)")
assert(Pitch.stepToStaffOffset(12) == 7, "stepToStaffOffset(12)")
return print("custos_step_spec : OK")
