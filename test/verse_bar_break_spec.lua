local init = require("exsurge.init")
local D = require("exsurge.drawing")
local layout
layout = function(source, width, lineBreaking)
  local ctxt = D.ChantContext.new()
  ctxt:setFont("Fake", 16, { }, {
    Regular = init.fakeFont
  })
  ctxt:setGlyphScaling(12 / ctxt.glyphPunctumWidth)
  ctxt.barBreakPreference = 1
  if lineBreaking then
    ctxt.lineBreaking = lineBreaking
  end
  local mappings = init.createMappingsFromSource(ctxt, source)
  local score = init.Chant.ChantScore.new(ctxt, mappings, false)
  score:performLayout(ctxt)
  score:layoutChantLines(ctxt, width)
  return score
end
local endings
endings = function(score)
  local out = { }
  local _list_0 = score.lines
  for _index_0 = 1, #_list_0 do
    local line = _list_0[_index_0]
    local index = line.notationsStartIndex + line.numNotationsOnLine
    local notation = score.notations[index]
    out[#out + 1] = (notation and notation.className or "-") .. "@" .. index
  end
  return table.concat(out, ",")
end
local sans = [[name: T;
%%
(c4) a(f) b(g) c(h) d(i) (::) e(j) f(k) (::)
]]
local avec = [[name: T;
%%
(c4) a(f) b(g) c(h) d(i) (::) <sp>V/</sp>. e(j) f(k) (::)
]]
assert(endings(layout(sans, 260)) == "DoubleBar@5,DoubleBar@8")
assert(endings(layout(avec, 260)) == "DoubleBar@8")
assert(endings(layout(sans, 260, "optimal")) == "DoubleBar@5,DoubleBar@8")
assert(endings(layout(avec, 260, "optimal")) == "DoubleBar@8")
assert(endings(layout(sans, 260)) == endings(layout(sans, 260, "optimal")))
return print("verse_bar_break_spec : OK")
