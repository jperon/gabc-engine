local E = require("exsurge.init")
local D = require("exsurge.drawing")
local layout
layout = function(content, width, textSize)
  if width == nil then
    width = 400
  end
  if textSize == nil then
    textSize = 16
  end
  local ctxt = D.ChantContext.new()
  ctxt:setFont("Fake", textSize, { }, {
    Regular = E.fakeFont
  })
  ctxt:setGlyphScaling(12 / ctxt.glyphPunctumWidth)
  ctxt.unbreakableSyllableNotes = 0
  ctxt.unbreakableInitialNotes = 0
  ctxt.unbreakableFinalNotes = 0
  local source = "name: T;\n%%\n(c4) " .. tostring(content) .. " (::)\n"
  local mappings = E.createMappingsFromSource(ctxt, source)
  local score = E.ChantScore.new(ctxt, mappings, false)
  score:performLayout(ctxt)
  score:layoutChantLines(ctxt, width)
  return ctxt, score
end
local dotToNextGap
dotToNextGap = function(content)
  local ctxt, score = layout(content)
  local prev = nil
  local _list_0 = score.notations
  for _index_0 = 1, #_list_0 do
    local _continue_0 = false
    repeat
      local notation = _list_0[_index_0]
      if not (notation.isNeume) then
        _continue_0 = true
        break
      end
      if prev then
        local last = prev.notes[#prev.notes]
        if last.morae and #last.morae > 0 then
          return ctxt, notation.bounds.x - prev.bounds:right()
        end
      end
      prev = notation
      _continue_0 = true
    until true
    if not _continue_0 then
      break
    end
  end
  return error("aucune notation pointée suivie d'un neume dans " .. tostring(content))
end
local cases = {
  "f.hvGF'g",
  "f.0hvGF'g",
  "f.1hvGF'g",
  "hF.hvF'Ef",
  "hF.0hvF'Ef",
  "hF.1hvF'Ef"
}
local reference = nil
for _index_0 = 1, #cases do
  local pattern = cases[_index_0]
  local c, gap = dotToNextGap("(" .. tostring(pattern) .. ")")
  if not (reference) then
    reference = gap
  end
  assert(math.abs(gap - reference) <= 0.5, tostring(pattern) .. " : écart point→neume " .. tostring(gap) .. " ≠ " .. tostring(reference) .. " (autre motif)")
  assert(math.abs(gap - c.intraNeumeSpacing) <= 0.5, tostring(pattern) .. " : écart point→neume " .. tostring(gap) .. " au lieu de l'espace interneumatique " .. tostring(c.intraNeumeSpacing))
end
return print("mora_cut_spacing_spec: ok")
