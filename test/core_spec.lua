local core = require("exsurge.core")
local approx
approx = function(a, b)
  return math.abs(a - b) < 1e-9
end
local U = core.Units
assert(approx(U.ToDeviceIndependent(2.5, U.Centimeters), 94.48818897637794))
assert(approx(U.ToDeviceIndependent(2.5, U.Millimeters), 9.448818897637794))
assert(U.ToDeviceIndependent(2.5, U.Inches) == 240)
assert(approx(U.FromDeviceIndependent(100, U.Centimeters), 2.6458333333333335))
assert(approx(U.FromDeviceIndependent(100, U.Millimeters), 26.458333333333336))
assert(U.FromDeviceIndependent(96, U.Inches) == 1)
assert(U.StringToUnitsType("CM") == U.Centimeters)
assert(U.StringToUnitsType("nope") == U.DeviceIndepenedent)
assert(U.UnitsTypeToString(U.Millimeters) == "mm")
local P = core.Pitch
assert(P.new(-1):toInt() == -13, "negative pitch wraps like JavaScript %")
assert(P.new(13):toInt() == 13)
assert(P.new(11, 2):toInt() == 35)
assert(P.new(0, 0):transpose(7):toInt() == 7)
local expected = {
  0,
  0,
  1,
  1,
  2,
  3,
  3,
  4,
  4,
  5,
  6,
  6
}
for step = 0, 11 do
  assert(P.stepToStaffOffset(step) == expected[step + 1])
end
for offset, want in pairs({
  [0] = 0,
  [1] = 2,
  [6] = 11,
  [7] = 0,
  [13] = 11,
  [-1] = 11,
  [-8] = 11,
  [-15] = 11
}) do
  assert(P.staffOffsetToStep(offset) == want, "staffOffsetToStep " .. tostring(offset))
end
local R = core.Rect
local r = R.new(1, 2, 3, 4)
r:union(R.new(0, 5, 2, 2))
assert(r.x == 0 and r.y == 2 and r.width == 4 and r.height == 5)
assert(r:right() == 4 and r:bottom() == 7 and not r:isEmpty())
local e = R.new()
assert(e.x == math.huge and e.y == math.huge)
assert(e.width == -math.huge and e.height == -math.huge and e:isEmpty())
local box = R.new(0, 0, 10, 10)
assert(box:contains(core.Point.new(5, 5)))
assert(not box:contains(core.Point.new(11, 5)))
assert(box:contains(R.new(1, 1, 2, 2)))
assert(not R.new():equals(r))
return print("core_spec: ok")
