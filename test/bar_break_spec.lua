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
return print("bar_break_spec : OK")
