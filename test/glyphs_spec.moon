-- The generated glyph table is pure Lua data: check it loads under LuaJIT.

glyphs = require "exsurge.glyphs"

count = 0
for _ in pairs glyphs
    count += 1

assert count == 82, "expected 82 glyphs, got #{count}"
assert glyphs.None.align == "left"
assert glyphs.None.svgSrc == "<g ></g>"
assert glyphs.AcuteAccent.bounds.height == 125.794
assert glyphs.AcuteAccent.origin.x == 0.803
assert glyphs.PunctumCavum.paths[2].type == "negative"

print "glyphs_spec: ok (#{count} glyphs)"
