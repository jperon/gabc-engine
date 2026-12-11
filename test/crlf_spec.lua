package.path = "./?.lua;./?/init.lua;" .. package.path
local Engine = require("gabc_engine")
require("gabc_env").set(require("gabc_pure"))
local source = table.concat({
  "name: Crlf;",
  "mode: 8;",
  "annotation: 8;",
  "nabc-lines: 1;",
  "%%",
  "(c4) Al(f)le(g|vi)lu(h)ia(i) (::)"
}, "\n")
source = source .. "\n"
local render
render = function(text)
  local svg, err = Engine.render(text, 400, { })
  assert(svg, "rendu impossible: " .. tostring(err))
  return svg
end
local lf = render(source)
assert(render(source:gsub("\n", "\r\n")) == lf, "CRLF : SVG différent du LF")
assert(render(source:gsub("\n", "\r")) == lf, "CR isolé : SVG différent du LF")
return print("crlf_spec: ok")
