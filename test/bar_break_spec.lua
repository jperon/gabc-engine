local init = require("exsurge.init")
local D = require("exsurge.drawing")
local LB = require("exsurge.linebreaking")
local divider
divider = function(name)
  return {
    spaceName = name
  }
end
local penalty
penalty = function(preference, name)
  return LB.barBreakPenalty({
    barBreakPreference = preference
  }, divider(name))
end
assert(D.ChantContext.new().barBreakPreference == 1)
for name in pairs(LB.barBreakWeights) do
  assert(penalty(0, name) == LB.penalties.afterBar, name)
end
assert(penalty(1, "bar@virgula") == LB.penalties.afterBar)
assert(penalty(1, "bar@minimis") == penalty(1, "bar@virgula"))
assert(penalty(1, "bar@minima") < penalty(1, "bar@minimis"))
assert(penalty(1, "bar@minor") < penalty(1, "bar@minima"))
assert(penalty(1, "bar@maior") < penalty(1, "bar@minor"))
assert(penalty(1, "bar@finalis") < penalty(1, "bar@maior"))
assert(penalty(2, "bar@finalis") < penalty(1, "bar@finalis"))
assert(penalty(1, nil) == LB.penalties.afterBar)
assert(penalty(-3, "bar@finalis") == LB.penalties.afterBar)
local read
read = function(path)
  local f = assert(io.open(path, "rb"))
  local data = f:read("*a")
  f:close()
  return data
end
local source = read("test/corpus/dividers.gabc")
local render
render = function(opts)
  return select(1, init.render_svg(source, 400, opts))
end
assert(render({
  lineBreaking = "optimal"
}) ~= render({
  lineBreaking = "optimal",
  barBreakPreference = 0
}))
local greedySource = [[name: T;
%%
(c4) a(f) b(g) c(h) d(i) (:) e(j) f(k) g(l) (;) h(m) i(n) (::)
]]
local greedy
greedy = function(preference)
  local ctxt = D.ChantContext.new()
  ctxt:setFont("Fake", 16, { }, {
    Regular = init.fakeFont
  })
  ctxt:setGlyphScaling(12 / ctxt.glyphPunctumWidth)
  ctxt.barBreakPreference = preference
  local mappings = init.createMappingsFromSource(ctxt, greedySource)
  local score = init.Chant.ChantScore.new(ctxt, mappings, false)
  score:performLayout(ctxt)
  score:layoutChantLines(ctxt, 210)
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
assert(endings(greedy(0)) == "Punctum@6,DoubleBar@12")
assert(endings(greedy(1)) == "FullBar@5,DoubleBar@12")
return print("bar_break_spec : OK")
