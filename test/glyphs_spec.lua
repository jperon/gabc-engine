local glyphs = require("exsurge.glyphs")
local count = 0
for _ in pairs(glyphs) do
  count = count + 1
end
assert(count == 82, "expected 82 glyphs, got " .. tostring(count))
assert(glyphs.None.align == "left")
assert(glyphs.None.svgSrc == "<g ></g>")
assert(glyphs.AcuteAccent.bounds.height == 125.794)
assert(glyphs.AcuteAccent.origin.x == 0.803)
assert(glyphs.PunctumCavum.paths[2].type == "negative")
return print("glyphs_spec: ok (" .. tostring(count) .. " glyphs)")
