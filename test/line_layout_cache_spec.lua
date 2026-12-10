local Exsurge = require("exsurge")
local CL = require("exsurge.chantline")
local witness = setmetatable({ }, {
  __mode = "k"
})
local original_new = CL.ChantLine.new
CL.ChantLine.new = function(...)
  local line = original_new(...)
  witness[line] = true
  return line
end
local sources = {
  "(c4) a(g) b(f) (::)",
  "(c4) Al(gh)le(g)lu(f)ia.(g) (::)",
  "(c3) Ky(g)ri(h)e(j) e(j)le(j)i(j)son.(k) (::)",
  "(c4) Do(g)mi(h)nus(j) vo(h)biscum.(g) (::)"
}
for _index_0 = 1, #sources do
  local source = sources[_index_0]
  assert(Exsurge.render_svg(source, 120))
end
CL.ChantLine.new = original_new
collectgarbage("collect")
collectgarbage("collect")
local left = 0
for _ in pairs(witness) do
  left = left + 1
end
assert(left == 0, tostring(left) .. " ChantLine encore retenues après le rendu")
return print("line_layout_cache_spec: OK")
